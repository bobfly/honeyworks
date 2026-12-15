extends HardLevel
## Level 50 - Big Belt Machine. The halfway celebration: four pieces across the whole
## screen. Pip, facing left, sends the ball into the pipe; it pops out going right and
## lands on the belt, which zooms it off its far end onto the long low shelf: boop, tok,
## tok, tok, the row of blocks (two gaps, either block fits either) falls, and the last
## one shoves the pot off the end to Moss. Big star and confetti.

const PIP_SHELF := [Vector2(420, 420), Vector2(700, 420)]
const BALL_START := Vector2(520, 376)
const PIP_AT := Vector2(620, 428)     # facing left
const PIP_SHOT := Vector2(-330, -10)
const ROW_SHELF := [Vector2(960, 860), Vector2(1660, 860)]
const ROW_Y := 860.0
const SLOTS := [1100, 1185, 1270, 1355, 1440, 1525]
const GAPS := [2, 4]
const POT_START := Vector2(1610, 804)
const POT_KNOCK := Vector2(200, -260)
const MOSS_AT := Vector2(1800, GROUND_Y + 6)
const PIPE_GOAL := Vector2(279, 482)
const PIPE_EXIT := 594.0
const BELT_GOAL := Vector2(700, 820)
const PIPE_TRAY := Vector2(140, 1120)
const BELT_TRAY := Vector2(390, 1122)
const BLOCK_TRAYS := [Vector2(600, 1122), Vector2(700, 1122)]

var pipe: DraggablePart
var belt: DraggablePart
var blocks: Array[DraggablePart] = []
var row: DominoRow
var _chain_started := false
## For the checks.
var piped := false
var carried := false
var stopped_at := -1

func _init() -> void:
	level_number = 50
	tray_rect = Rect2(40, 1060, 760, 126)
	run_limit = 15.0

func _build_level() -> void:
	post(Rect2(450, 445, 26, GROUND_Y - 445))
	post(Rect2(670, 445, 26, GROUND_Y - 445))
	post(Rect2(687, 860, 26, GROUND_Y - 860))
	post(Rect2(1000, 885, 26, GROUND_Y - 885))
	post(Rect2(1620, 885, 26, GROUND_Y - 885))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(ROW_SHELF[0], ROW_SHELF[1])
	row = DominoRow.new(self, ROW_Y, SLOTS, GAPS)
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
	pipe.exit_speed = PIPE_EXIT
	pipe.swallowed.connect(func(): pip.look_at_global(pipe.top_mouth()))
	pipe.popped.connect(_on_popped)
	belt = piece(preload("res://parts/belt.tscn"), BELT_TRAY, BELT_GOAL)
	belt.carried.connect(func(): carried = true)
	for i in 2:
		blocks.append(piece(preload("res://parts/block.tscn"), BLOCK_TRAYS[i], row.centre(GAPS[i])))
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	for i in 2:
		blocks[i].add_spot(self, row.centre(GAPS[1 - i]))
	faint_all()
	add_catch_area(Vector2(MOSS_AT.x + 30, GROUND_Y - 240), Vector2(260, 480))
	big_star()

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

# ---------- two blocks, two gaps ----------

func _sync_row() -> void:
	for g in GAPS:
		row.set_piece(g, null)
	for b in blocks:
		if b.placed:
			row.set_piece(GAPS[0] if b.spot == row.centre(GAPS[0]) else GAPS[1], b)

func _on_piece_placed(p: DraggablePart) -> void:
	super(p)
	_sync_row()

func _on_piece_removed(_p: DraggablePart) -> void:
	_sync_row()

func pick_up(p: DraggablePart, at: Vector2) -> void:
	super(p, at)
	_sync_row()

func _covered(gap: int) -> bool:
	return blocks.any(func(b: DraggablePart): return b.placed and b.spot == row.centre(gap))

func all_right() -> bool:
	return pipe.placed_right() and belt.placed_right() and _covered(GAPS[0]) and _covered(GAPS[1])

func hint_spot() -> Vector2:
	if not pipe.placed_right():
		return PIPE_GOAL
	if not belt.placed_right():
		return BELT_GOAL
	for g in GAPS:
		if not _covered(g):
			return row.centre(g)
	return Vector2.INF

func soak_pieces() -> Array:
	return [[pipe, PIPE_GOAL], [belt, BELT_GOAL], [blocks[0], row.centre(GAPS[0])], [blocks[1], row.centre(GAPS[1])]]

# ---------- the run ----------

func _on_run_started() -> void:
	super()
	piped = false
	carried = false
	stopped_at = -1
	_chain_started = false
	_sync_row()
	if pipe.placed:
		pipe.arm(ball)
	if belt.placed:
		belt.arm(ball)

func _on_reset() -> void:
	super()
	pipe.disarm()
	belt.disarm()

func _on_popped() -> void:
	piped = true
	pip.clear_look()
	pip.do_boing()
	squash_ball(Vector2(1.2, 0.8))

func _medium_process(_delta: float) -> void:
	if state == State.RUNNING and not _chain_started and not ball.freeze \
			and absf(ball.position.y - (ROW_Y - 44.0)) < 70.0 and ball.position.x + 44.0 >= row.first_face_x() - 8.0:
		_chain_started = true
		ball.linear_velocity = LevelBase.fast(Vector2(-140, -40))
		moss.look_at_global(row.centre(SLOTS.size() - 1))
		row.topple()

func _on_row_end(_last: Node2D) -> void:
	Audio.play("block_clonk")
	pot.linear_velocity = LevelBase.fast(POT_KNOCK)
	pot.angular_velocity = 3.0
	moss.clear_look()

func _is_miss() -> bool:
	return stopped_at >= 0 or super()

func _reset_props() -> void:
	moss.clear_look()
	await row.stand_up()
	await super()

func _on_won() -> void:
	confetti_win()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve50    (all four in: pipe, belt, tok tok tok, big star and confetti)
# godot --headless --path game -- --autotest=fail50     (no belt: Go waits; hint at the belt's spot; add it; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve50":
		await check_quiet_sparkle(checks)
		test_drop(pipe, PIPE_GOAL + Vector2(30, 30))
		test_drop(belt, BELT_GOAL + Vector2(-30, 30))
		test_drop(blocks[1], row.centre(GAPS[0]))
		test_drop(blocks[0], row.centre(GAPS[1]))
		await wait(0.6)
		checks.append(["four pieces in, blocks either way round", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(17.0)
		checks.append(["pipe, belt, tok tok tok: the big win", piped and carried and state == State.WON])
		await wait(4.5)
		checks.append(["big star and confetti", star.size == 1.5 and confetti_shown == 1])
		check_sounds(checks, ["piece_snap", "ui_go", "pipe_pop", "belt_whirr", "block_tok_0", "block_clonk", "moss_gulp", "jingle_win"])
	else:
		for p: Array in [[pipe, PIPE_GOAL], [blocks[0], row.centre(GAPS[0])], [blocks[1], row.centre(GAPS[1])]]:
			test_drop(p[0], p[1])
		await wait(0.6)
		press_go()
		await wait(0.3)
		checks.append(["no belt: Go waits", state == State.EDIT])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the belt's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == BELT_GOAL])
		test_drop(belt, BELT_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(17.0)
		checks.append(["with the belt it wins", state == State.WON])
		await wait(4.5)
		check_sounds(checks, ["ui_denied", "belt_whirr", "moss_gulp"])
