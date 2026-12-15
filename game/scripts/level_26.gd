extends MediumLevel
## Level 26 - Pipe the Right Way. Level 17's pipe, but it comes out of the toolbox
## turned round, its mouths facing away from Pip. Hung at the shelf's end like that,
## the ball rolls into the pipe's round back: BONK, a hollow knock, and the ball
## bounces back to Pip. Tap the pipe round: its mouth swallows the ball, and out it
## pops along the low shelf into the honey pot.

const PIP_SHELF := [Vector2(1060, 440), Vector2(1850, 440)]
const BALL_START := Vector2(1560, 396)
const PIP_AT := Vector2(1700, 448)
const PIP_SHOT := Vector2(-330, -10)
const LOW_SHELF := [Vector2(1080, 650), Vector2(1440, 672)]
const POT_START := Vector2(1394, 622)
const MOSS_AT := Vector2(1690, GROUND_Y + 6)
const POT_KNOCK := Vector2(380, -180)
const PIPE_GOAL := Vector2(919, 502)
const PIPE_TRAY := Vector2(300, 1120)
## The pipe's round back, turned the wrong way: a ball this close to it bonks off.
const BACK_HIT := 70.0

var pipe: DraggablePart
## For the checks.
var piped := false
var knocked := false
var bonked := false
var _bonk_t := 0.0

func _init() -> void:
	level_number = 26
	tray_rect = Rect2(40, 1060, 560, 126)
	run_limit = 10.0

func _build_level() -> void:
	post(Rect2(1100, 465, 26, GROUND_Y - 465))
	post(Rect2(1800, 465, 26, GROUND_Y - 465))
	post(Rect2(1400, 690, 26, GROUND_Y - 690))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(LOW_SHELF[0], LOW_SHELF[1])
	pipe = piece(preload("res://parts/pipe.tscn"), PIPE_TRAY, PIPE_GOAL)
	pipe.turnable = true
	pipe.facing = -1
	pipe.swallowed.connect(_on_swallowed)
	pipe.popped.connect(_on_popped)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	ball.continuous_cd = RigidBody2D.CCD_MODE_DISABLED   # as in level 17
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
	bonked = false
	if pipe.placed and pipe.facing > 0:
		pipe.arm(ball)

func _on_reset() -> void:
	super()
	pipe.disarm()

## Where the ball meets the pipe's round back when it is turned the wrong way.
func _back_point() -> Vector2:
	return PIPE_GOAL + Vector2(118, -60)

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
	if pipe.placed and pipe.facing < 0 and not bonked and ball.position.distance_to(_back_point()) < BACK_HIT:
		_bonk()

## BONK: the ball knocks on the pipe's back and bounces home; the pipe shivers.
func _bonk() -> void:
	bonked = true
	_bonk_t = _run_time
	Audio.play("pipe_bonk")
	squash_ball(Vector2(0.75, 1.2))
	ball.linear_velocity = LevelBase.fast(Vector2(220, -260))
	ball.angular_velocity = 6.0
	var t := create_tween()
	t.tween_property(pipe.look, "position:x", -10.0, 0.06)
	t.tween_property(pipe.look, "position:x", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	pip.do_boing()

func _is_miss() -> bool:
	if bonked:
		return _run_time - _bonk_t > 2.4
	return super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve26   (pipe dropped turned round, tapped right, wins)
# godot --headless --path game -- --autotest=fail26    (left as it comes: bonk off its back; reset; turn it and win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["the pipe comes out turned round", pipe.facing == -1])
	if mode == "solve26":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["dropped and tapped round", pipe.placed and pipe.facing == 1 and go_button.enabled])
		press_go()
		await wait_for_run(12.0)
		checks.append(["through the pipe to the honey: level won", piped and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "piece_turn", "ui_go", "pipe_rumble", "pipe_pop", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(pipe, PIPE_GOAL + Vector2(40, -30))
		await wait(0.5)
		var won := await run_it(12.0)
		checks.append(["bonk off the pipe's back: not won", bonked and not piped and not won])
		await check_reset(checks)
		test_tap(pipe)
		await wait(0.6)
		press_go()
		await wait_for_run(12.0)
		checks.append(["turned round, it wins", piped and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["pipe_bonk", "jingle_fail", "piece_turn", "moss_gulp"])
