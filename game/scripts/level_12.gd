extends LevelBase
## Level 12 - Bumper Blocks. Three different pieces in a chain that goes DOWN, UP, then
## SIDEWAYS: the ball drops onto Pip's tail springboard, BOINGs straight up, the bumper
## DINGs it onto a high shelf, it boops the first of a row of blocks, and tok, tok, tok,
## the last block knocks the pot off to Moss. No hint hand; a quiet sparkle after a while.

const HINT_SPARKLE_AFTER := 20.0

const START_SHELF := [Vector2(60, 400), Vector2(560, 436)]
const HIGH_SHELF := [Vector2(980, 330), Vector2(1730, 330)]
const ROW_Y := 330.0
const SLOTS := [1150, 1235, 1320, 1405, 1490]
const GAP := 2
const BLOCK_TRAY := Vector2(450, 1122)
const POT_KNOCK := Vector2(220, -140)
const BALL_START := Vector2(440, 383)
const POT_START := Vector2(1680, 274)
const PIP_AT := Vector2(270, 423)       # on the start shelf, cue lined up behind the ball
const PIP_SHOT := Vector2(430, -20)     # a gentle tap: the ball just rolls off the shelf's end
const PEG_POST_X := 500.0

const SPRING_GOAL := Vector2(720, GROUND_Y - 85)
const SPRING_TRAY := Vector2(200, 1124)
const BUMPER_GOAL := Vector2(690, 200)
const BUMPER_TRAY := Vector2(680, 1118)
const SNAP_DISTANCE := 150.0
## The springboard throws the ball almost straight up (into the bumper, if it's there).
const BOUNCE_APEX := Vector2(705, 60)
## The bumper's ping: top of the arc that drops the ball onto the honey shelf.
const KICK_APEX := Vector2(900, 150)
## Without the bumper the ball comes back down on the tail and boings again, lower each
## time: the tops of those smaller bounces.
const FALLBACK_BOUNCES := [Vector2(718, 420), Vector2(720, 640)]

var spring: DraggablePart
var bumper: DraggablePart
var block: DraggablePart
var row: DominoRow
var _chain_started := false
var stopped_at := -1
var hint_sparkle: Sprite2D

var _since_progress := 0.0
var _sparkle_tween: Tween
## For the checks.
var bounces := 0
var pinged := false
var pip_at_bounce := Vector2.ZERO

func _init() -> void:
	level_number = 12
	tray_rect = Rect2(40, 1060, 790, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(PEG_POST_X, BUMPER_GOAL.y - 24, 26, GROUND_Y - BUMPER_GOAL.y + 24))
	post(Rect2(1030, 355, 26, GROUND_Y - 355))
	post(Rect2(1620, 355, 26, GROUND_Y - 355))
	peg(PEG_POST_X + 13, BUMPER_GOAL.y, BUMPER_GOAL.x)
	shelf(START_SHELF[0], START_SHELF[1])
	shelf(HIGH_SHELF[0], HIGH_SHELF[1])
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

	spring = add_piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL, SNAP_DISTANCE, false)
	bumper = add_piece(preload("res://parts/honey-bumper.tscn"), BUMPER_TRAY, BUMPER_GOAL, SNAP_DISTANCE, false)
	block = add_piece(preload("res://parts/block.tscn"), BLOCK_TRAY, row.centre(GAP), SNAP_DISTANCE, false)
	spring.boinged.connect(_on_boing)
	bumper.pinged.connect(_on_ping)
	add_pip(PIP_AT)
	add_moss(Vector2(1800, GROUND_Y + 6))
	add_ball(BALL_START)
	add_pot(POT_START)
	add_child(spring)
	add_child(bumper)
	add_child(block)
	add_catch_area(Vector2(1810, GROUND_Y - 240), Vector2(300, 480))
	block.add_sparkles_to(self)
	spring.add_sparkles_to(self)
	bumper.add_sparkles_to(self)

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

## Pip's cue tip meets the ball's left side.
func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	_stop_sparkle()
	bounces = 0
	pinged = false
	_chain_started = false
	stopped_at = -1
	if spring.placed:
		spring.arm(ball, BOUNCE_APEX)
	if bumper.placed:
		bumper.arm(ball, KICK_APEX)

func _on_reset() -> void:
	spring.disarm()
	bumper.disarm()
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

## The last block falls on the pot: CLONK, and the pot flies off the end to Moss.
func _on_row_end(_last: Node2D) -> void:
	Audio.play("block_clonk")
	pot.linear_velocity = LevelBase.fast(POT_KNOCK)
	pot.angular_velocity = 3.0
	moss.clear_look()

## BOING: up on his shelf Pip feels it (it's his tail) - eep, hat pops, cheer.
func _on_boing() -> void:
	bounces += 1
	if bounces == 1:
		pip_at_bounce = pip.position
		pip.do_boing()
	squash_ball(Vector2(1.25, 0.72))
	if pinged or bounces > FALLBACK_BOUNCES.size():
		return
	# no bumper caught it: once the ball is on its way back down, the tail is ready
	# again for a smaller boing (boing... boing.. boing.)
	await Delay.on(self, 0.3)
	while state == State.RUNNING and not pinged and ball.linear_velocity.y < 0.0:
		await get_tree().physics_frame
	if state == State.RUNNING and not pinged:
		spring.arm(ball, FALLBACK_BOUNCES[bounces - 1])

## DING: the bumper pings the ball sideways toward the honey shelf.
func _on_ping() -> void:
	pinged = true
	spring.disarm()
	squash_ball(Vector2(0.78, 1.2))

## A miss: the ball is down by the grass, or it has bounced itself out on the tail.
func _is_miss() -> bool:
	if stopped_at >= 0 or super():
		return true
	# slow at the top of a bounce doesn't count: it must be lying on something
	var resting := not ball.freeze and ball.get_contact_count() > 0 and ball.linear_velocity.length() < 40.0
	return bounces > 0 and not pinged and resting and _run_time > 2.0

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

## One soft blink where the first missing piece belongs (springboard first), then quiet again.
func _blink_sparkle() -> void:
	var missing: DraggablePart = spring if not spring.placed else (bumper if not bumper.placed else block)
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
	return [[spring, SPRING_GOAL], [bumper, BUMPER_GOAL], [block, row.centre(GAP)]]

func _reset_props() -> void:
	moss.clear_look()
	await row.stand_up()
	await super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve12   (wrong spots slide back, sloppy drops snap; expects a win)
# godot --headless --path game -- --autotest=fail12a   (no bumper: boing.. boing.. out; reset; then add it and win)
# godot --headless --path game -- --autotest=fail12b   (no block: the row stops at the gap; reset; then add it and win)
# godot --headless --path game -- --autotest=fail12c   (no springboard: the ball rolls away on the grass)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint hand at the start", hint_sparkle.modulate.a == 0.0])
	var missing: DraggablePart = null
	if mode == "solve12":
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the springboard's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == SPRING_GOAL])
		test_drop(block, BUMPER_GOAL)
		await wait(0.7)
		checks.append(["a block on the bumper's peg slides back", not block.placed])
		test_drop(bumper, row.centre(GAP))
		await wait(0.7)
		checks.append(["the bumper in the block gap slides back", not bumper.placed])
		test_drop(spring, SPRING_GOAL + Vector2(-80, -60))
		test_drop(bumper, BUMPER_GOAL + Vector2(70, 60))
		test_drop(block, row.centre(GAP) + Vector2(40, 60))
		await wait(0.6)
		checks.append(["sloppy drops of all three snap in", spring.placed and bumper.placed and block.placed])
		press_go()
	else:
		missing = {"fail12a": bumper, "fail12b": block, "fail12c": spring}[mode]
		for p: Array in soak_pieces():
			if p[0] != missing:
				test_drop(p[0], p[1])
		await wait(0.6)
		start_run()
	var waited := await wait_for_run(16.0)
	var won := state == State.WON
	if mode == "solve12":
		checks.append(["boing, ding, the whole row fell", bounces >= 1 and pinged and _chain_started and stopped_at < 0])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["the big button shows (arrow on, or play again on the last level)", again_button.visible and again_button.icon == expected_again_icon()])
		check_sounds(checks, ["hint_twinkle", "piece_back", "piece_snap", "ui_go", "pip_strike", "tail_boing", "bumper_ding",
			"block_tok_0", "block_tok_3", "block_clonk", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["not won", not won])
		if mode == "fail12b":
			checks.append(["the row stopped at the gap", stopped_at == GAP])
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
