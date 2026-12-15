extends HardLevel
## Level 45 - Three Spots. Two pieces, three faint spots. Level 18's pipe and blocks:
## Pip high on the right sends the ball into the pipe; it pops out onto the middle
## shelf and boops a row of blocks with one gap. The block fits the gap, but it also
## fits a faint spot on the grass, where it just stands there: the row stops at the gap.

const PIP_SHELF := [Vector2(1060, 300), Vector2(1660, 300)]
const BALL_START := Vector2(1360, 256)
const PIP_AT := Vector2(1500, 308)
const PIP_SHOT := Vector2(-330, -10)
const MID_SHELF := [Vector2(1080, 560), Vector2(1750, 560)]
const ROW_Y := 560.0
const SLOTS := [1250, 1335, 1420, 1505, 1590]
const GAP := 2
const POT_START := Vector2(1700, 504)
const POT_KNOCK := Vector2(220, -140)
const MOSS_AT := Vector2(1800, GROUND_Y + 6)
const PIPE_GOAL := Vector2(919, 362)
const GRASS_SPOT := Vector2(1400, GROUND_Y - DominoRow.HEIGHT / 2.0)
const PIPE_TRAY := Vector2(280, 1120)
const BLOCK_TRAY := Vector2(500, 1122)

var pipe: DraggablePart
var block: DraggablePart
var row: DominoRow
var _chain_started := false
## For the checks.
var piped := false
var stopped_at := -1

func _init() -> void:
	level_number = 45
	tray_rect = Rect2(40, 1060, 560, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(1100, 325, 26, GROUND_Y - 325))
	post(Rect2(1610, 325, 26, GROUND_Y - 325))
	post(Rect2(1710, 585, 26, GROUND_Y - 585))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(MID_SHELF[0], MID_SHELF[1])
	row = DominoRow.new(self, ROW_Y, SLOTS, [GAP])
	row.push_x = POT_START.x - 50.0
	row.reached_end.connect(_on_row_end)
	row.stopped.connect(func(at: int): stopped_at = at; moss.react("glance"))
	var first := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(DominoRow.WIDTH, DominoRow.HEIGHT)
	cs.shape = rect
	first.add_child(cs)
	first.position = row.centre(0)
	add_child(first)
	pipe = piece(preload("res://parts/pipe.tscn"), PIPE_TRAY, PIPE_GOAL)
	pipe.swallowed.connect(func(): pip.look_at_global(pipe.top_mouth()))
	pipe.popped.connect(_on_popped)
	block = piece(preload("res://parts/block.tscn"), BLOCK_TRAY, row.centre(GAP))
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	block.add_spot(self, GRASS_SPOT)
	faint_all()
	add_catch_area(Vector2(1810, GROUND_Y - 240), Vector2(300, 480))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _sync_row() -> void:
	row.set_piece(GAP, block if block.placed and block.spot == row.centre(GAP) else null)

func _on_piece_placed(p: DraggablePart) -> void:
	super(p)
	_sync_row()

func pick_up(p: DraggablePart, at: Vector2) -> void:
	super(p, at)
	_sync_row()

func _on_run_started() -> void:
	super()
	piped = false
	_chain_started = false
	stopped_at = -1
	_sync_row()
	if pipe.placed:
		pipe.arm(ball)

func _on_reset() -> void:
	super()
	pipe.disarm()

func _on_popped() -> void:
	piped = true
	pip.clear_look()
	pip.do_boing()
	squash_ball(Vector2(1.2, 0.8))

func _on_row_end(_last: Node2D) -> void:
	Audio.play("block_clonk")
	pot.linear_velocity = LevelBase.fast(POT_KNOCK)
	pot.angular_velocity = 3.0
	moss.clear_look()

func _is_miss() -> bool:
	return stopped_at >= 0 or super()

func _medium_process(_delta: float) -> void:
	if state == State.RUNNING and not _chain_started and not ball.freeze \
			and absf(ball.position.y - (ROW_Y - 44.0)) < 70.0 and ball.position.x + 44.0 >= row.first_face_x() - 8.0:
		_chain_started = true
		ball.linear_velocity = LevelBase.fast(Vector2(-140, -40))
		moss.look_at_global(row.centre(SLOTS.size() - 1))
		row.topple()

func _reset_props() -> void:
	moss.clear_look()
	await row.stand_up()
	await super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve45    (three faint spots; pipe and block in place: win)
# godot --headless --path game -- --autotest=fail45     (block on the grass spot: the row stops at the gap; move it; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["three faint spots", block.alt_targets.size() == 1 and block.alt_targets[0].faint and pipe.target.faint])
	if mode == "solve45":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["pipe and block in", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(14.0)
		checks.append(["pipe, tok tok tok, honey to Moss: won", piped and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "pipe_pop", "block_tok_0", "block_clonk", "moss_gulp", "jingle_win"])
	else:
		test_drop(pipe, PIPE_GOAL)
		test_drop(block, GRASS_SPOT + Vector2(20, -20))
		await wait(0.6)
		checks.append(["the block snaps onto the grass spot", block.placed and block.spot == GRASS_SPOT and go_button.enabled])
		var won := await run_it(14.0)
		checks.append(["the row stops at the empty gap: not won", piped and stopped_at == GAP and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the gap", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == row.centre(GAP)])
		test_drop(block, row.centre(GAP))
		await wait(0.6)
		press_go()
		await wait_for_run(14.0)
		checks.append(["block in the gap: it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "block_clonk", "moss_gulp"])
