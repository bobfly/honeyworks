extends MediumLevel
## Level 37 - Long Way Round. The ball goes left, comes back right through the pipe,
## drops off the low shelf and the honey bumper boings it up onto the honey shelf.
## Two pieces, three spots: the pipe's gap, the bumper's peg down by the grass (right),
## and a second peg over the low shelf (wrong: the bumper there boings the ball
## straight up and it plops back down and rolls away).

const PIP_SHELF := [Vector2(1060, 440), Vector2(1500, 440)]
const BALL_START := Vector2(1290, 396)
const PIP_AT := Vector2(1420, 448)
const PIP_SHOT := Vector2(-330, -10)
const LOW_SHELF := [Vector2(1080, 650), Vector2(1380, 672)]
const POT_SHELF := [Vector2(1600, 600), Vector2(1830, 620)]
const POT_START := Vector2(1740, 557)
const POT_KNOCK := Vector2(120, -160)
const MOSS_AT := Vector2(1790, GROUND_Y + 6)
const PIPE_GOAL := Vector2(919, 502)
const PIPE_TRAY := Vector2(250, 1120)
const BUMPER_TRAY := Vector2(560, 1120)
const BUMPER_GOAL := Vector2(1470, 860)
const WRONG_PEG := Vector2(1230, 560)
const RIGHT_APEX := Vector2(1600, 420)
const WRONG_APEX := Vector2(1232, 200)

var pipe: DraggablePart
var bumper: DraggablePart
## For the checks.
var piped := false
var pinged := false
var knocked := false

func _init() -> void:
	level_number = 37
	tray_rect = Rect2(40, 1060, 680, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(1100, 465, 26, GROUND_Y - 465))
	post(Rect2(1460, 465, 26, 600 - 465 - 40))
	post(Rect2(1340, 690, 26, GROUND_Y - 690))
	post(Rect2(1760, 640, 26, GROUND_Y - 640))
	post(Rect2(1580, BUMPER_GOAL.y - 24, 26, GROUND_Y - BUMPER_GOAL.y + 24))
	peg(1593, BUMPER_GOAL.y, BUMPER_GOAL.x)
	peg(1113, WRONG_PEG.y, WRONG_PEG.x)
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(LOW_SHELF[0], LOW_SHELF[1])
	shelf(POT_SHELF[0], POT_SHELF[1])
	pipe = piece(preload("res://parts/pipe.tscn"), PIPE_TRAY, PIPE_GOAL)
	pipe.swallowed.connect(func(): pip.look_at_global(pipe.top_mouth()))
	pipe.popped.connect(_on_popped)
	bumper = piece(preload("res://parts/honey-bumper.tscn"), BUMPER_TRAY, BUMPER_GOAL)
	bumper.pinged.connect(_on_pinged)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	ball.continuous_cd = RigidBody2D.CCD_MODE_DISABLED
	add_pot(POT_START)
	add_pieces()
	bumper.add_spot(self, WRONG_PEG)
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 220), Vector2(300, 400))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	piped = false
	pinged = false
	knocked = false
	if pipe.placed:
		pipe.arm(ball)
	if bumper.placed:
		bumper.arm(ball, RIGHT_APEX if bumper.spot == BUMPER_GOAL else WRONG_APEX)

func _on_reset() -> void:
	super()
	pipe.disarm()
	bumper.disarm()

func _on_popped() -> void:
	piped = true
	pip.clear_look()
	pip.do_boing()
	squash_ball(Vector2(1.2, 0.8))

func _on_pinged() -> void:
	pinged = true
	squash_ball(Vector2(0.8, 1.2))

func _medium_process(_delta: float) -> void:
	if state == State.RUNNING and pinged and not knocked and not ball.freeze \
			and ball.position.distance_to(pot.position) < 100.0:
		knocked = true
		Audio.play("pot_clink")
		pot.linear_velocity = LevelBase.fast(POT_KNOCK)
		pot.angular_velocity = 3.0
		ball.linear_velocity = LevelBase.fast(Vector2(-140, -40))

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve37    (pipe in the gap, bumper on the low peg: the long way round to the honey)
# godot --headless --path game -- --autotest=fail37     (bumper on the high peg: boing straight up, plop; moved down, it wins)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve37":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["pipe and bumper in", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(14.0)
		checks.append(["left, back through the pipe, ding, into the pot: level won", piped and pinged and knocked and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "pipe_pop", "bumper_ding", "pot_clink", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(pipe, PIPE_GOAL)
		test_drop(bumper, WRONG_PEG + Vector2(30, -20))
		await wait(0.6)
		checks.append(["the bumper hangs on the high peg too", bumper.placed and bumper.spot == WRONG_PEG and go_button.enabled])
		var won := await run_it(14.0)
		checks.append(["ding straight up, plop: not won", pinged and not knocked and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the low peg", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == BUMPER_GOAL])
		test_drop(bumper, BUMPER_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(14.0)
		checks.append(["on the low peg it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "bumper_ding", "moss_gulp"])
