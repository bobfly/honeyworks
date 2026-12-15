extends HardLevel
## Level 47 - Faint Lever. Level 30's gate and blocks with the help taken away: the
## lever's spot is only a faint outline, like the block's gap. The ball boops the row,
## tok, tok, tok, the last block lands on the lever's knob: CLICK, the gate swings up
## and the pot slides out to Moss. One block, one gap, the lever at the row's end.

const PIP_SHELF := [Vector2(60, 420), Vector2(760, 500)]
const ROW_SHELF := [Vector2(760, 500), Vector2(1500, 500)]
const ROW_Y := 500.0
const SLOTS := [840, 930, 1020, 1110, 1200]
const GAPS := [2]
const BALL_START := Vector2(440, 418)
const PIP_AT := Vector2(270, 451)
const PIP_SHOT := Vector2(780, -40)
const LEVER_GOAL := Vector2(1416, 471)
const LEVER_TRAY := Vector2(250, 1122)
const BLOCK_TRAYS := [Vector2(520, 1122)]
const POT_SHELF := [Vector2(1500, 380), Vector2(1760, 410)]
const POT_START := Vector2(1662, 343)
const GATE_HINGE := Vector2(1750, 246)
const MOSS_AT := Vector2(1780, GROUND_Y + 6)
const POT_OUT := Vector2(150, -360)

var row: DominoRow
var lever: DraggablePart
var blocks: Array[DraggablePart] = []
var gate: Gate
var _chain_started := false
## For the checks.
var stopped_at := -1
var gate_opened := false

func _init() -> void:
	level_number = 47
	tray_rect = Rect2(40, 1060, 680, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 450, 26, GROUND_Y - 450))
	post(Rect2(800, 525, 26, GROUND_Y - 525))
	post(Rect2(1460, 525, 26, GROUND_Y - 525))
	post(Rect2(1530, 405, 26, 500 - 405))
	post(Rect2(1806, 226, 26, GROUND_Y - 226))
	peg(1819, 236, GATE_HINGE.x - 6)
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(ROW_SHELF[0], ROW_SHELF[1])
	shelf(POT_SHELF[0], POT_SHELF[1])
	row = DominoRow.new(self, ROW_Y, SLOTS, GAPS)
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
	gate = Gate.new()
	gate.position = GATE_HINGE
	add_child(gate)
	gate.add_rope(self, LEVER_GOAL + Vector2(30, 22))
	lever = piece(preload("res://parts/lever.tscn"), LEVER_TRAY, LEVER_GOAL)
	lever.facing = -1
	lever.right_facing = -1
	blocks.append(piece(preload("res://parts/block.tscn"), BLOCK_TRAYS[0], row.centre(GAPS[0])))
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 260), Vector2(320, 520))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

# ---------- one block, one gap ----------

func _sync_row() -> void:
	row.set_piece(GAPS[0], blocks[0] if blocks[0].placed else null)
	gate.show_rope(lever.placed)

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
	return lever.placed and _covered(GAPS[0])

func hint_spot() -> Vector2:
	for g in GAPS:
		if not _covered(g):
			return row.centre(g)
	if not lever.placed:
		return LEVER_GOAL
	return Vector2.INF

func soak_pieces() -> Array:
	return [[blocks[0], row.centre(GAPS[0])], [lever, LEVER_GOAL, -1]]

# ---------- the run ----------

func _on_run_started() -> void:
	super()
	_chain_started = false
	stopped_at = -1
	gate_opened = false
	# the last block's top lands on the lever's knob (or, with no lever, falls flat)
	row.push_x = lever.knob().x if lever.placed else NAN

func _medium_process(_delta: float) -> void:
	if state == State.RUNNING and not _chain_started and not ball.freeze \
			and absf(ball.position.y - (ROW_Y - 44.0)) < 70.0 and ball.position.x + 44.0 >= row.first_face_x() - 8.0:
		_chain_started = true
		ball.linear_velocity = LevelBase.fast(Vector2(-140, -40))
		moss.look_at_global(row.centre(SLOTS.size() - 1))
		row.topple()

## The last block comes down on the knob: CLICK, creak, the pot slides out to Moss.
func _on_row_end(_last: Node2D) -> void:
	moss.clear_look()
	if not lever.placed or state != State.RUNNING:
		Audio.play("block_clonk", -4.0)
		return
	lever.press()
	gate_opened = true
	gate.open()
	await Delay.on(self, 0.25)
	if state != State.RUNNING:
		return
	pot.linear_velocity = LevelBase.fast(POT_OUT)
	pot.angular_velocity = 2.0
	pip.do_cheer()

func _is_miss() -> bool:
	if stopped_at >= 0:
		return true
	if _chain_started and not gate_opened and not row.running:
		return true
	return super()

func _reset_props() -> void:
	moss.clear_look()
	gate.close()
	await row.stand_up()
	await super()

func _on_reset() -> void:
	super()
	lever.disarm()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve47    (faint spots; block and lever in: win)
# godot --headless --path game -- --autotest=fail47     (block in, no lever: Go waits; hint at the faint lever spot; add it; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["the lever's spot is faint", lever.target.faint and lever.target.visible])
	if mode == "solve47":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["block in the gap, lever at the end", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(15.0)
		checks.append(["tok, tok, click, creak: level won", lever.is_down and gate_opened and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "block_tok_0", "lever_click", "gate_creak", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(blocks[0], row.centre(GAPS[0]))
		await wait(0.6)
		press_go()
		await wait(0.3)
		checks.append(["no lever: Go waits", state == State.EDIT])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the lever's faint spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == LEVER_GOAL])
		test_drop(lever, LEVER_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(15.0)
		checks.append(["with the lever it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["ui_denied", "lever_click", "moss_gulp"])
