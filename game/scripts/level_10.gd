extends LevelBase
## Level 10 - Bridge and Blocks. Three pieces, two kinds: a plank bridges the gap
## after Pip's shelf, and two blocks fill the gaps in a row of blocks. The ball rolls
## over the bridge, boops the first block, and tok, tok, tok, the last block knocks
## the pot off to Moss. Each kind goes only on its own spots. No hint hand.

const HINT_SPARKLE_AFTER := 20.0

const PIP_SHELF := [Vector2(60, 400), Vector2(580, 440)]
const ROW_SHELF := [Vector2(900, 500), Vector2(1700, 500)]
const ROW_Y := 500.0
const SLOTS := [1000, 1090, 1180, 1270, 1360, 1450]
const GAPS := [1, 4]
const BALL_START := Vector2(440, 383)
const PIP_AT := Vector2(270, 423)
const PIP_SHOT := Vector2(780, -40)
const POT_START := Vector2(1640, 444)
const POT_KNOCK := Vector2(240, -160)
const PLANK_GOAL := Vector2(740, 463)
const PLANK_TRAY := Vector2(250, 1122)
const BLOCK_TRAYS := [Vector2(540, 1122), Vector2(660, 1122)]
const SNAP_DISTANCE := 160.0

var row: DominoRow
var plank: DraggablePart
var blocks: Array[DraggablePart] = []
var ghosts: Array[Node2D] = []
var spot_piece: Array = [null, null]     # GAPS[i] -> the block standing there
var hint_sparkle: Sprite2D
var _since_progress := 0.0
var _sparkle_tween: Tween
var _chain_started := false
## For the checks: the row stopped at a gap (no pot).
var stopped_at := -1

func _init() -> void:
	level_number = 10
	tray_rect = Rect2(40, 1060, 700, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(940, 525, 26, GROUND_Y - 525))
	post(Rect2(1580, 525, 26, GROUND_Y - 525))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(ROW_SHELF[0], ROW_SHELF[1])

	row = DominoRow.new(self, ROW_Y, SLOTS, GAPS)
	row.push_x = POT_START.x - 50.0
	row.reached_end.connect(_on_row_end)
	row.stopped.connect(func(at: int): stopped_at = at; moss.react("glance"))
	# the first block is solid: the ball bumps into it
	var first := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(DominoRow.WIDTH, DominoRow.HEIGHT)
	cs.shape = rect
	first.add_child(cs)
	first.position = row.centre(0)
	add_child(first)

	plank = add_piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_GOAL, 200.0, false)
	for i in 2:
		var b := add_piece(preload("res://parts/block.tscn"), BLOCK_TRAYS[i], row.centre(GAPS[i]), SNAP_DISTANCE, false)
		blocks.append(b)
		ghosts.append(b.target)
	add_pip(PIP_AT)
	add_moss(Vector2(1780, GROUND_Y + 6))
	add_ball(BALL_START)
	add_pot(POT_START)
	add_child(plank)
	for b in blocks:
		add_child(b)
	add_catch_area(Vector2(1800, GROUND_Y - 240), Vector2(300, 480))
	plank.add_sparkles_to(self)
	for b in blocks:
		b.add_sparkles_to(self)

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

# ---------- two identical blocks, two gaps ----------

func _assign_spot(piece: DraggablePart, at: Vector2) -> void:
	if piece == plank:
		return
	var best := -1
	for i in 2:
		if spot_piece[i] != null and spot_piece[i] != piece:
			continue
		if best < 0 or at.distance_to(row.centre(GAPS[i])) < at.distance_to(row.centre(GAPS[best])):
			best = i
	if best < 0:
		return
	piece.goal_pos = row.centre(GAPS[best])
	if piece.target != ghosts[best]:
		piece.target.glow = 0.0
		piece.target = ghosts[best]

func pick_up(piece: DraggablePart, p: Vector2) -> void:
	var i := spot_piece.find(piece)
	if i >= 0:
		spot_piece[i] = null
		row.set_piece(GAPS[i], null)
	super(piece, p)

func drop(at: Vector2) -> void:
	if held:
		_assign_spot(held, at)
	super(at)

func _on_piece_placed(piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()
	if piece == plank:
		return
	var i := 0 if piece.goal_pos == row.centre(GAPS[0]) else 1
	spot_piece[i] = piece
	row.set_piece(GAPS[i], piece)

# ---------- the run ----------

func _on_run_started() -> void:
	_stop_sparkle()
	_chain_started = false
	stopped_at = -1

func _level_process(delta: float) -> void:
	if state == State.RUNNING and not _chain_started and not ball.freeze \
			and absf(ball.position.y - (ROW_Y - 44.0)) < 70.0 and ball.position.x + 44.0 >= row.first_face_x() - 8.0:
		_chain_started = true
		ball.linear_velocity = LevelBase.fast(Vector2(-140, -40))
		moss.look_at_global(row.centre(SLOTS.size() - 1))
		row.topple()
	_sparkle_process(delta)

## The last block falls on the pot: CLONK, and the pot flies off the end to Moss.
func _on_row_end(_last: Node2D) -> void:
	Audio.play("block_clonk")
	pot.linear_velocity = LevelBase.fast(POT_KNOCK)
	pot.angular_velocity = 3.0
	moss.clear_look()
	pip.react("boing")   # Pip jumps at the loud clonk

func _is_miss() -> bool:
	if stopped_at >= 0:
		return true
	return super()

func _reset_props() -> void:
	moss.clear_look()
	await row.stand_up()
	await super()

func _on_reset() -> void:
	_since_progress = 0.0

# ---------- quiet sparkle hint ----------

func _sparkle_process(delta: float) -> void:
	if HINT_SPARKLE_AFTER <= 0.0 or state != State.EDIT or held != null or all_placed():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

func _first_open_gap() -> Vector2:
	if not plank.placed:
		return PLANK_GOAL
	for i in 2:
		if spot_piece[i] == null:
			return row.centre(GAPS[i])
	return row.centre(GAPS[0])

func _blink_sparkle() -> void:
	_stop_sparkle()
	hint_sparkle.position = _first_open_gap()
	hint_sparkle.scale = Vector2.ONE * 0.5
	hint_sparkle.rotation = 0.0
	Audio.play("hint_twinkle")
	var t := create_tween().set_parallel()
	_sparkle_tween = t
	t.tween_property(hint_sparkle, "modulate:a", 0.7, 0.5).set_trans(Tween.TRANS_SINE)
	t.tween_property(hint_sparkle, "scale", Vector2.ONE * 0.8, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(hint_sparkle, "rotation", 0.6, 1.4)
	t.chain().tween_property(hint_sparkle, "modulate:a", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(hint_sparkle, "scale", Vector2.ONE * 0.6, 0.9)

func _stop_sparkle() -> void:
	if _sparkle_tween:
		_sparkle_tween.kill()
		_sparkle_tween = null
	hint_sparkle.modulate.a = 0.0

func soak_pieces() -> Array:
	return [[plank, PLANK_GOAL], [blocks[0], row.centre(GAPS[0])], [blocks[1], row.centre(GAPS[1])]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve10   (a block on the plank's spot slides back, sloppy drops snap; expects a win)
# godot --headless --path game -- --autotest=fail10a   (no plank: the ball drops through the gap; reset; then add it and win)
# godot --headless --path game -- --autotest=fail10b   (one block gap empty: the row stops there; then fill it and win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint hand at the start", hint_sparkle.modulate.a == 0.0])
	if mode == "solve10":
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the plank's spot first", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == PLANK_GOAL])
		test_drop(blocks[0], PLANK_GOAL)
		await wait(0.7)
		checks.append(["a block dropped on the plank's spot slides back", not blocks[0].placed])
		test_drop(plank, row.centre(GAPS[0]))
		await wait(0.7)
		checks.append(["the plank dropped in a block gap slides back", not plank.placed])
		test_drop(plank, PLANK_GOAL + Vector2(-90, 70))
		await wait(0.6)
		checks.append(["sloppy plank drop snaps in", plank.placed and plank.position.distance_to(PLANK_GOAL) < 1.0])
		test_drop(blocks[1], row.centre(GAPS[0]) + Vector2(40, 50))
		test_drop(blocks[0], row.centre(GAPS[1]) + Vector2(-50, -40))
		await wait(0.6)
		checks.append(["both blocks snap into the gaps", blocks[0].placed and blocks[1].placed])
		press_go()
	elif mode == "fail10a":
		test_drop(blocks[0], row.centre(GAPS[0]))
		test_drop(blocks[1], row.centre(GAPS[1]))
		await wait(0.6)
		start_run()
	else:
		test_drop(plank, PLANK_GOAL)
		test_drop(blocks[0], row.centre(GAPS[0]))
		await wait(0.6)
		start_run()
	var waited := await wait_for_run(16.0)
	var won := state == State.WON
	if mode == "solve10":
		checks.append(["the whole row fell", stopped_at < 0 and _chain_started])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["the big button shows (arrow on, or play again on the last level)", again_button.visible and again_button.icon == expected_again_icon()])
		check_sounds(checks, ["hint_twinkle", "piece_pick", "piece_back", "piece_snap", "ui_go", "pip_strike",
			"block_tok_0", "block_tok_4", "block_clonk", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		if mode == "fail10a":
			checks.append(["not won; the ball fell through the gap before the row", not won and not _chain_started])
		else:
			checks.append(["not won; the row stopped at the empty gap (slot %d)" % stopped_at, not won and stopped_at == GAPS[1]])
		await wait(4.0)
		var upright := true
		for b in row.blocks:
			if b != null and absf(b.rotation) > 0.001:
				upright = false
		checks.append(["blocks upright again, ball and pot back", state == State.EDIT and upright
			and ball.position.distance_to(BALL_START) < 2.0 and pot.position.distance_to(pot_start) < 2.0])
		if mode == "fail10a":
			test_drop(plank, PLANK_GOAL + Vector2(60, -50))
		else:
			test_drop(blocks[1], row.centre(GAPS[1]))
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["then adding the missing piece wins", state == State.WON])
		await wait(2.2)
		check_sounds(checks, ["jingle_fail", "moss_hmm", "block_clonk", "moss_gulp"])
