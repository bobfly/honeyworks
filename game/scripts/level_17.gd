extends LevelBase
## Level 17 - Pipe Pop. A new piece, the pipe: things can go THROUGH. Pip on a high
## shelf on the right, facing left; his ball rolls left to the shelf's end. Hang the
## pipe there: the ball vanishes into its top mouth, rumbles round the bend and POPS
## out of the bottom mouth rolling the other way, along a lower shelf into the pot,
## which tips off the end into Moss's paws. No pipe: the ball drops off the high shelf
## past the lower one onto the grass. Pip peeks after the ball and jumps at the pop.

const HINT_SPARKLE_AFTER := 20.0

const PIP_SHELF := [Vector2(1060, 440), Vector2(1850, 440)]
const BALL_START := Vector2(1560, 396)
const PIP_AT := Vector2(1700, 448)
const PIP_SHOT := Vector2(-330, -10)
const LOW_SHELF := [Vector2(1080, 650), Vector2(1440, 672)]
const POT_START := Vector2(1394, 622)
const MOSS_AT := Vector2(1690, GROUND_Y + 6)
## The ball bonks the pot: it hops off the end of the shelf into Moss's paws.
const POT_KNOCK := Vector2(380, -180)

const PIPE_GOAL := Vector2(919, 502)
const PIPE_TRAY := Vector2(300, 1120)
const SNAP_DISTANCE := 220.0

var pipe: DraggablePart
var hint_sparkle: Sprite2D
var _since_progress := 0.0
var _sparkle_tween: Tween
## For the checks.
var piped := false
var knocked := false

func _init() -> void:
	level_number = 17
	tray_rect = Rect2(40, 1060, 560, 126)
	run_limit = 10.0

func _build_level() -> void:
	post(Rect2(1100, 465, 26, GROUND_Y - 465))
	post(Rect2(1800, 465, 26, GROUND_Y - 465))
	post(Rect2(1400, 690, 26, GROUND_Y - 690))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(LOW_SHELF[0], LOW_SHELF[1])
	pipe = add_piece(preload("res://parts/pipe.tscn"), PIPE_TRAY, PIPE_GOAL, SNAP_DISTANCE, false)
	pipe.swallowed.connect(_on_swallowed)
	pipe.popped.connect(_on_popped)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	# no continuous collision for this ball: on a retry it switched on mid-roll and shoved
	# the ball down through Pip's shelf (a physics engine quirk). Nothing here is fast or
	# thin enough to need it.
	ball.continuous_cd = RigidBody2D.CCD_MODE_DISABLED
	add_pot(POT_START)
	add_child(pipe)
	add_catch_area(MOSS_AT + Vector2(20, -206), Vector2(360, 420))   # clear of the pot's start
	pipe.add_sparkles_to(self)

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
	knocked = false
	if pipe.placed:
		pipe.arm(ball)

func _on_reset() -> void:
	pipe.disarm()
	_since_progress = 0.0

func _on_piece_placed(_piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()

## Gone! Pip leans to look after it.
func _on_swallowed() -> void:
	pip.look_at_global(pipe.top_mouth())

## POP: out it comes behind him, going the other way. Pip jumps (eep!).
func _on_popped() -> void:
	piped = true
	pip.clear_look()
	pip.do_boing()
	squash_ball(Vector2(1.2, 0.8))

func _physics_process(delta: float) -> void:
	super(delta)
	if state == State.RUNNING and piped and not knocked and not ball.freeze \
			and ball.position.distance_to(pot.position) < 96.0:
		_knock()

## Boop: the ball bumps the pot off the shelf's end, and bounces back a little.
func _knock() -> void:
	knocked = true
	Audio.play("pot_clink")
	pot.linear_velocity = LevelBase.fast(POT_KNOCK)
	pot.angular_velocity = 3.0
	ball.linear_velocity = LevelBase.fast(Vector2(-140, -40))

# ---------- quiet sparkle hint ----------

func _level_process(delta: float) -> void:
	if HINT_SPARKLE_AFTER <= 0.0 or state != State.EDIT or held != null or all_placed():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

func _blink_sparkle() -> void:
	_stop_sparkle()
	hint_sparkle.position = PIPE_GOAL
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
	return [[pipe, PIPE_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve17   (far drop slides back, sloppy drop snaps; through the pipe and a win)
# godot --headless --path game -- --autotest=fail17    (no pipe: the ball drops to the grass; reset; then add it and win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint at the start", hint_sparkle.modulate.a == 0.0])
	if mode == "solve17":
		press_go()
		checks.append(["Go does nothing with no pipe", state == State.EDIT])
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the pipe's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == PIPE_GOAL])
		test_drop(pipe, Vector2(1500, 900))
		await wait(0.7)
		checks.append(["far drop slides back to the tray", not pipe.placed and pipe.position.distance_to(PIPE_TRAY) < 2.0])
		test_drop(pipe, PIPE_GOAL + Vector2(100, 90))
		await wait(0.6)
		checks.append(["sloppy drop snaps in", pipe.placed and pipe.position.distance_to(PIPE_GOAL) < 1.0])
		press_go()
	else:
		start_run()
	var waited := await wait_for_run(14.0)
	var won := state == State.WON
	if mode == "solve17":
		checks.append(["the ball went through the pipe and bumped the pot", piped and knocked])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["the big button shows (arrow on, or play again on the last level)", again_button.visible and again_button.icon == expected_again_icon()])
		check_sounds(checks, ["ui_denied", "hint_twinkle", "piece_back", "piece_snap", "ui_go", "pip_strike",
			"pipe_rumble", "pipe_pop", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["not won: the ball dropped to the grass", not won and not piped])
		await wait(4.0)
		checks.append(["ball and pot back", state == State.EDIT and ball.position.distance_to(BALL_START) < 2.0
			and pot.position.distance_to(pot_start) < 2.0])
		test_drop(pipe, PIPE_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(14.0)
		checks.append(["then adding the pipe wins", state == State.WON])
		await wait(2.2)
		check_sounds(checks, ["jingle_fail", "moss_hmm", "pipe_pop", "moss_gulp"])
