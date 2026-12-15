extends MediumLevel
## Level 38 - Count the Blocks. A row of blocks with three gaps, and four blocks in
## the toolbox: any block fits any gap, and one is left over. Pip boops the ball into
## the first block; tok, tok, tok all the way along, and the last one knocks the pot
## off the end to Moss. A gap left empty stops the row there.

const PIP_SHELF := [Vector2(60, 420), Vector2(760, 500)]
const ROW_SHELF := [Vector2(760, 500), Vector2(1660, 500)]
const ROW_Y := 500.0
const SLOTS := [840, 930, 1020, 1110, 1200, 1290, 1380]
const GAPS := [1, 3, 5]
const BALL_START := Vector2(440, 418)
const PIP_AT := Vector2(270, 451)
const PIP_SHOT := Vector2(780, -40)
const POT_START := Vector2(1570, 444)
const POT_KNOCK := Vector2(240, -160)
const BLOCK_TRAYS := [Vector2(200, 1122), Vector2(330, 1122), Vector2(460, 1122), Vector2(590, 1122)]
const MOSS_AT := Vector2(1780, GROUND_Y + 6)

var row: DominoRow
var blocks: Array[DraggablePart] = []
var _chain_started := false
## For the checks.
var stopped_at := -1

func _init() -> void:
	level_number = 38
	tray_rect = Rect2(40, 1060, 700, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 450, 26, GROUND_Y - 450))
	post(Rect2(800, 525, 26, GROUND_Y - 525))
	post(Rect2(1600, 525, 26, GROUND_Y - 525))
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
	for i in 4:
		blocks.append(piece(preload("res://parts/block.tscn"), BLOCK_TRAYS[i], row.centre(GAPS[i % 3]), i < 3))
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	for i in 4:
		for g in GAPS:
			if row.centre(g) != blocks[i].goal_pos:
				blocks[i].add_spot(self, row.centre(g))
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 240), Vector2(300, 480))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

# ---------- any block, any gap ----------

func _sync_row() -> void:
	for g in GAPS:
		row.set_piece(g, null)
	for b in blocks:
		if b.placed:
			for g in GAPS:
				if b.spot == row.centre(g):
					row.set_piece(g, b)

func _on_piece_placed(p: DraggablePart) -> void:
	super(p)
	_sync_row()

func _on_piece_removed(_p: DraggablePart) -> void:
	_sync_row()

func pick_up(p: DraggablePart, at: Vector2) -> void:
	super(p, at)
	_sync_row()

func _covered(g: int) -> bool:
	return blocks.any(func(b: DraggablePart): return b.placed and b.spot == row.centre(g))

func all_right() -> bool:
	return GAPS.all(func(g: int): return _covered(g))

func hint_spot() -> Vector2:
	for g in GAPS:
		if not _covered(g):
			return row.centre(g)
	return Vector2.INF

func soak_pieces() -> Array:
	return [[blocks[0], row.centre(GAPS[0])], [blocks[1], row.centre(GAPS[1])], [blocks[2], row.centre(GAPS[2])]]

# ---------- the run ----------

func _on_run_started() -> void:
	super()
	_chain_started = false
	stopped_at = -1
	_sync_row()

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
	pip.react("boing")

func _is_miss() -> bool:
	if stopped_at >= 0:
		return true
	return super()

func _reset_props() -> void:
	moss.clear_look()
	await row.stand_up()
	await super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve38    (three blocks in three gaps, the fourth stays: win)
# godot --headless --path game -- --autotest=fail38     (two gaps filled: Go waits, the hint shows the third gap; fill it, win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve38":
		await check_quiet_sparkle(checks)
		test_drop(blocks[3], row.centre(GAPS[2]) + Vector2(20, 30))
		test_drop(blocks[1], row.centre(GAPS[0]) + Vector2(-20, -30))
		test_drop(blocks[0], row.centre(GAPS[1]))
		await wait(0.7)
		checks.append(["any three blocks fill the three gaps; one is left over", all_right() and not blocks[2].placed and go_button.enabled])
		test_drop(blocks[2], row.centre(GAPS[1]))
		await wait(0.7)
		checks.append(["a fourth on a full gap sends the one there back", blocks[2].placed and not blocks[0].placed and all_right()])
		press_go()
		await wait_for_run(15.0)
		checks.append(["tok tok tok, the pot to Moss: level won", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "piece_back", "ui_go", "block_tok_0", "block_clonk", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(blocks[0], row.centre(GAPS[0]))
		test_drop(blocks[1], row.centre(GAPS[1]))
		await wait(0.6)
		press_go()
		await wait(0.3)
		checks.append(["two blocks in: Go waits", state == State.EDIT])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the empty gap", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == row.centre(GAPS[2])])
		test_drop(blocks[2], row.centre(GAPS[2]))
		await wait(0.6)
		press_go()
		await wait_for_run(15.0)
		checks.append(["three in, it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["ui_denied", "hint_twinkle", "block_tok_0", "moss_gulp"])
