extends HardLevel
## Level 52 - Colour Blocks. A row of red, yellow and green blocks with three gaps,
## each gap tinted the colour of the block that goes there. A red, a yellow and a green
## block in the toolbox: each one only stands in its own colour (dropped in another
## gap, it slides back). Tok, tok, tok all along, and the pot flies to Moss.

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
const BLOCK_TRAYS := [Vector2(200, 1122), Vector2(330, 1122), Vector2(460, 1122)]
const COLOURS := ["red", "yellow", "green"]
const TINTS := [Color("e63946"), Color("ffd23f"), Color("6cc04a")]
const MOSS_AT := Vector2(1780, GROUND_Y + 6)

var row: DominoRow
var blocks: Array[DraggablePart] = []
var _chain_started := false
## For the checks.
var stopped_at := -1

func _init() -> void:
	level_number = 52
	tray_rect = Rect2(40, 1060, 560, 126)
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
	# the toolbox order (red, yellow, green) differs from the gaps' (yellow, red, green)
	for i in 3:
		var g: int = GAPS.filter(func(gg: int): return gg % 3 == i)[0]
		var b := piece(preload("res://parts/block.tscn"), BLOCK_TRAYS[i], row.centre(g))
		b.art = "res://art/block/%s.svg" % COLOURS[i]
		blocks.append(b)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	for i in 3:
		blocks[i].target.tint = TINTS[i]
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 240), Vector2(300, 480))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

# ---------- each block in its own colour ----------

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
	return blocks.map(func(b: DraggablePart): return [b, b.goal_pos])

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
# godot --headless --path game -- --autotest=solve52    (wrong colour slides back; each in its own colour: win)
# godot --headless --path game -- --autotest=fail52     (green left out: Go waits; hint at the green gap; add it; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["three tinted gaps, three coloured blocks", blocks.all(func(b: DraggablePart): return b.target.tint.a > 0.0)
		and row.centre(GAPS[1]) == blocks[0].goal_pos])
	if mode == "solve52":
		await check_quiet_sparkle(checks)
		test_drop(blocks[0], row.centre(GAPS[0]))
		await wait(0.7)
		checks.append(["red in the yellow gap slides back", not blocks[0].placed])
		for b in blocks:
			test_drop(b, b.goal_pos + Vector2(10, 30))
		await wait(0.6)
		checks.append(["each in its own colour", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(14.0)
		checks.append(["tok, tok, tok, the pot to Moss: won", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_back", "piece_snap", "ui_go", "block_tok_0", "block_clonk", "moss_gulp", "jingle_win"])
	else:
		test_drop(blocks[0], blocks[0].goal_pos)
		test_drop(blocks[1], blocks[1].goal_pos)
		await wait(0.6)
		press_go()
		await wait(0.3)
		checks.append(["two in: Go waits", state == State.EDIT])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the green gap", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == blocks[2].goal_pos])
		test_drop(blocks[2], blocks[2].goal_pos)
		await wait(0.6)
		press_go()
		await wait_for_run(14.0)
		checks.append(["all three: it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["ui_denied", "block_clonk", "moss_gulp"])
