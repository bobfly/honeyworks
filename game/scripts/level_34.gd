extends MediumLevel
## Level 34 - Pipe or Plank. Level 17's shelves, with a gap at the end of Pip's shelf
## that both a plank and the pipe fit. The plank makes a bridge: the ball rolls on
## across it, along the far shelf and off the end, SPLASH, into the muddy puddle. The
## pipe swallows the ball and turns it back: out it pops along the low shelf into the
## honey pot, which tips down to Moss. The plank is the spare.

const PIP_SHELF := [Vector2(1060, 440), Vector2(1850, 440)]
const BALL_START := Vector2(1560, 396)
const PIP_AT := Vector2(1700, 448)
const PIP_SHOT := Vector2(-470, -10)
const LOW_SHELF := [Vector2(1080, 650), Vector2(1440, 672)]
const FAR_SHELF := [Vector2(330, 600), Vector2(716, 540)]
const POT_START := Vector2(1394, 622)
const MOSS_AT := Vector2(1690, GROUND_Y + 6)
const POT_KNOCK := Vector2(380, -180)
const GAP_SPOT := Vector2(919, 502)
const PIPE_TRAY := Vector2(1050, 1120)
const PLANK_TRAY := Vector2(1360, 1122)
const PUDDLE_AT := Vector2(170, GROUND_Y + 4)

var pipe: DraggablePart
var plank: DraggablePart
var puddle: Puddle
## For the checks.
var piped := false
var knocked := false
var splashed := false
var _splash_t := 0.0

func _init() -> void:
	level_number = 34
	tray_rect = Rect2(840, 1060, 720, 126)   # on the right: the puddle is on the left
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(1100, 465, 26, GROUND_Y - 465))
	post(Rect2(1800, 465, 26, GROUND_Y - 465))
	post(Rect2(1400, 690, 26, GROUND_Y - 690))
	post(Rect2(360, 620, 26, GROUND_Y - 620))
	post(Rect2(680, 560, 26, GROUND_Y - 560))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(LOW_SHELF[0], LOW_SHELF[1])
	shelf(FAR_SHELF[0], FAR_SHELF[1])
	puddle = Puddle.new()
	puddle.width = 300.0
	puddle.position = PUDDLE_AT
	add_child(puddle)
	pipe = piece(preload("res://parts/pipe.tscn"), PIPE_TRAY, GAP_SPOT)
	pipe.swallowed.connect(_on_swallowed)
	pipe.popped.connect(_on_popped)
	plank = piece(preload("res://parts/plank.tscn"), PLANK_TRAY, GAP_SPOT, false)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	ball.continuous_cd = RigidBody2D.CCD_MODE_DISABLED
	add_pot(POT_START)
	add_pieces()
	add_catch_area(MOSS_AT + Vector2(20, -206), Vector2(360, 420))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	piped = false
	knocked = false
	splashed = false
	if pipe.placed:
		pipe.arm(ball)

func _on_reset() -> void:
	super()
	pipe.disarm()
	ball.linear_damp = 0.0

func _on_swallowed() -> void:
	pip.look_at_global(pipe.top_mouth())

func _on_popped() -> void:
	piped = true
	pip.clear_look()
	pip.do_boing()
	squash_ball(Vector2(1.2, 0.8))

func _medium_process(_delta: float) -> void:
	if state != State.RUNNING or ball.freeze:
		return
	if piped and not knocked and ball.position.distance_to(pot.position) < 96.0:
		knocked = true
		Audio.play("pot_clink")
		pot.linear_velocity = LevelBase.fast(POT_KNOCK)
		pot.angular_velocity = 3.0
		ball.linear_velocity = LevelBase.fast(Vector2(-140, -40))
	if not splashed and puddle.has_point(ball.position):
		splashed = true
		_splash_t = _run_time
		puddle.splash(ball.position.x)
		ball.linear_velocity = Vector2(ball.linear_velocity.x * 0.15, 0)
		ball.angular_velocity = 0.0
		ball.linear_damp = 8.0
		squash_ball(Vector2(1.3, 0.7))
		pip.do_boing()

func _is_miss() -> bool:
	if splashed:
		return _run_time - _splash_t > 0.8
	return super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve34   (the pipe in the gap: through it to the honey)
# godot --headless --path game -- --autotest=fail34    (the plank in the gap: across, off the end, splash; swap in the pipe, win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve34":
		await check_quiet_sparkle(checks)
		test_drop(pipe, GAP_SPOT + Vector2(30, 40))
		await wait(0.6)
		checks.append(["the pipe snaps into the gap, Go lights up", pipe.placed and go_button.enabled])
		press_go()
		await wait_for_run(12.0)
		checks.append(["through the pipe to the honey: level won", piped and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "pipe_rumble", "pipe_pop", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(plank, GAP_SPOT + Vector2(-30, 20))
		await wait(0.6)
		checks.append(["the plank fits the gap too, Go lights up", plank.placed and go_button.enabled])
		var won := await run_it(12.0)
		checks.append(["across the bridge, off the end, splash: not won", splashed and not piped and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the gap", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == GAP_SPOT])
		test_drop(pipe, GAP_SPOT)
		await wait(0.7)
		checks.append(["the pipe goes in, the plank goes back to the tray", pipe.placed and not plank.placed and plank.position.distance_to(PLANK_TRAY) < 4.0])
		press_go()
		await wait_for_run(12.0)
		checks.append(["with the pipe it wins", piped and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["puddle_splash", "jingle_fail", "piece_back", "pipe_pop", "moss_gulp"])
