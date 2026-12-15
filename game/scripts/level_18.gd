extends LevelBase
## Level 18 - Pipe and Blocks. The new pipe with a known piece. Pip high on the right,
## facing left; his ball rolls into the pipe at his shelf's end, rumbles round and pops
## out going right onto the middle shelf, boops the first of a row of blocks (one gap
## to fill), and tok, tok, tok, the last block shoves the pot off the end to Moss.
## No pipe: the ball drops to the grass. No block: the row stops at the gap.

const HINT_SPARKLE_AFTER := 20.0

const PIP_SHELF := [Vector2(1060, 300), Vector2(1660, 300)]
const BALL_START := Vector2(1360, 256)
const PIP_AT := Vector2(1500, 308)
const PIP_SHOT := Vector2(-330, -10)
const MID_SHELF := [Vector2(1080, 560), Vector2(1750, 560)]   # a step below the pipe's mouth
const ROW_Y := 560.0
const SLOTS := [1250, 1335, 1420, 1505, 1590]
const GAP := 2
const POT_START := Vector2(1700, 504)
const POT_KNOCK := Vector2(220, -140)
const MOSS_AT := Vector2(1800, GROUND_Y + 6)

const PIPE_GOAL := Vector2(919, 362)
const PIPE_TRAY := Vector2(280, 1120)
const BLOCK_TRAY := Vector2(500, 1122)
const SNAP_DISTANCE := 180.0

var pipe: DraggablePart
var block: DraggablePart
var row: DominoRow
var hint_sparkle: Sprite2D
var _since_progress := 0.0
var _sparkle_tween: Tween
var _chain_started := false
## For the checks.
var piped := false
var stopped_at := -1

func _init() -> void:
	level_number = 18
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
	var first := StaticBody2D.new()   # the ball bounces back off the first block
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(DominoRow.WIDTH, DominoRow.HEIGHT)
	cs.shape = rect
	first.add_child(cs)
	first.position = row.centre(0)
	add_child(first)

	pipe = add_piece(preload("res://parts/pipe.tscn"), PIPE_TRAY, PIPE_GOAL, SNAP_DISTANCE, false)
	pipe.swallowed.connect(func(): pip.look_at_global(pipe.top_mouth()))
	pipe.popped.connect(_on_popped)
	block = add_piece(preload("res://parts/block.tscn"), BLOCK_TRAY, row.centre(GAP), SNAP_DISTANCE, false)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	# see level 17: continuous collision once shoved a retried ball through Pip's shelf
	ball.continuous_cd = RigidBody2D.CCD_MODE_DISABLED
	add_pot(POT_START)
	add_child(pipe)
	add_child(block)
	add_catch_area(Vector2(1810, GROUND_Y - 240), Vector2(300, 480))
	pipe.add_sparkles_to(self)
	block.add_sparkles_to(self)

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	_stop_sparkle()
	piped = false
	_chain_started = false
	stopped_at = -1
	if pipe.placed:
		pipe.arm(ball)

func _on_reset() -> void:
	pipe.disarm()
	_since_progress = 0.0

func _on_piece_placed(piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()
	if piece == block:
		row.set_piece(GAP, block)

func pick_up(piece: DraggablePart, p: Vector2) -> void:
	if piece == block:
		row.set_piece(GAP, null)
	super(piece, p)

## POP: out it comes going the other way. Pip jumps (eep!).
func _on_popped() -> void:
	piped = true
	pip.clear_look()
	pip.do_boing()
	squash_ball(Vector2(1.2, 0.8))

## The last block shoves the pot: CLONK, and it flies off the end to Moss.
func _on_row_end(_last: Node2D) -> void:
	Audio.play("block_clonk")
	pot.linear_velocity = LevelBase.fast(POT_KNOCK)
	pot.angular_velocity = 3.0
	moss.clear_look()

func _is_miss() -> bool:
	return stopped_at >= 0 or super()

# ---------- quiet sparkle hint ----------

func _level_process(delta: float) -> void:
	if state == State.RUNNING and not _chain_started and not ball.freeze \
			and absf(ball.position.y - (ROW_Y - 44.0)) < 70.0 and ball.position.x + 44.0 >= row.first_face_x() - 8.0:
		_chain_started = true
		ball.linear_velocity = LevelBase.fast(Vector2(-140, -40))
		moss.look_at_global(row.centre(SLOTS.size() - 1))
		row.topple()
	if HINT_SPARKLE_AFTER <= 0.0 or state != State.EDIT or held != null or all_placed():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

func _blink_sparkle() -> void:
	var missing: DraggablePart = pipe if not pipe.placed else block
	_stop_sparkle()
	hint_sparkle.position = missing.goal_pos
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
	return [[pipe, PIPE_GOAL], [block, row.centre(GAP)]]

func _reset_props() -> void:
	moss.clear_look()
	await row.stand_up()
	await super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve18   (wrong spots slide back, sloppy drops snap; expects a win)
# godot --headless --path game -- --autotest=fail18a   (no pipe: the ball drops to the grass; reset; then add it and win)
# godot --headless --path game -- --autotest=fail18b   (no block: the row stops at the gap; reset; then add it and win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint at the start", hint_sparkle.modulate.a == 0.0])
	var missing: DraggablePart = null
	if mode == "solve18":
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the pipe's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == PIPE_GOAL])
		test_drop(block, PIPE_GOAL)
		await wait(0.7)
		checks.append(["a block on the pipe's spot slides back", not block.placed])
		test_drop(pipe, row.centre(GAP))
		await wait(0.7)
		checks.append(["the pipe in the block gap slides back", not pipe.placed])
		test_drop(pipe, PIPE_GOAL + Vector2(-70, 60))
		test_drop(block, row.centre(GAP) + Vector2(40, 60))
		await wait(0.6)
		checks.append(["sloppy drops of both snap in", pipe.placed and block.placed])
		press_go()
	else:
		missing = {"fail18a": pipe, "fail18b": block}[mode]
		for p: Array in soak_pieces():
			if p[0] != missing:
				test_drop(p[0], p[1])
		await wait(0.6)
		start_run()
	var waited := await wait_for_run(16.0)
	var won := state == State.WON
	if mode == "solve18":
		checks.append(["through the pipe, the whole row fell", piped and _chain_started and stopped_at < 0])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["the big button shows (arrow on, or play again on the last level)", again_button.visible and again_button.icon == expected_again_icon()])
		check_sounds(checks, ["hint_twinkle", "piece_back", "piece_snap", "ui_go", "pip_strike", "pipe_rumble", "pipe_pop",
			"block_tok_0", "block_tok_3", "block_clonk", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["not won", not won])
		if mode == "fail18b":
			checks.append(["through the pipe, the row stopped at the gap", piped and stopped_at == GAP])
		else:
			checks.append(["no pipe: the ball never reached the blocks", not piped and not _chain_started])
		await wait(4.0)
		checks.append(["ball and pot back, blocks upright", state == State.EDIT and ball.position.distance_to(BALL_START) < 2.0
			and pot.position.distance_to(pot_start) < 2.0 and row.blocks.all(func(b): return b == null or absf(b.rotation) < 0.001)])
		test_drop(missing, missing.goal_pos)
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["then adding the missing piece wins", state == State.WON])
		await wait(2.2)
		check_sounds(checks, ["jingle_fail", "moss_hmm", "block_clonk", "moss_gulp"])
