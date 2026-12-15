extends MediumLevel
## Level 23 - Spare Spring. Level 2's bounce, with a spare in the tray. The ball rolls
## down a long shelf and drops to the grass; Pip's tail springboard there boings it up
## onto the honey shelf. The honey bumper fits its own peg up in the sky, but nothing
## ever goes near it: on its own the ball just rolls away on the grass. The child has
## to see that the ball needs to go UP.

const START_SHELF := [Vector2(60, 380), Vector2(1060, 470)]
const HIGH_SHELF := [Vector2(1330, 326), Vector2(1620, 362)]
const BALL_START := Vector2(440, 366)
const POT_START := Vector2(1580, 300)
const PUSHER_AT := Vector2(310, 398)
const PUSH := Vector2(560, -40)
const PIP_AT := Vector2(160, 393)
const PEG_POST_X := 700.0

const SPRING_GOAL := Vector2(1200, GROUND_Y - 85)
const SPRING_TRAY := Vector2(250, 1124)
const BUMPER_GOAL := Vector2(860, 220)
const BUMPER_TRAY := Vector2(560, 1120)
const LAUNCH_APEX := Vector2(1372, 120)

var spring: DraggablePart
var bumper: DraggablePart
var pusher: Node2D
## For the checks.
var bounced := false

func _init() -> void:
	level_number = 23
	tray_rect = Rect2(40, 1060, 720, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 410, 26, GROUND_Y - 410))
	post(Rect2(PEG_POST_X, BUMPER_GOAL.y - 24, 26, 440 - BUMPER_GOAL.y + 24))
	post(Rect2(1010, 465, 26, GROUND_Y - 465))
	post(Rect2(1460, 370, 26, GROUND_Y - 370))
	peg(PEG_POST_X + 13, BUMPER_GOAL.y, BUMPER_GOAL.x)
	shelf(START_SHELF[0], START_SHELF[1])
	shelf(HIGH_SHELF[0], HIGH_SHELF[1])
	pusher = Node2D.new()
	pusher.set_script(preload("res://scripts/pusher.gd"))
	pusher.position = PUSHER_AT
	pusher.rotation = (START_SHELF[1] - START_SHELF[0]).angle()
	add_child(pusher)
	spring = piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL)
	bumper = piece(preload("res://parts/honey-bumper.tscn"), BUMPER_TRAY, BUMPER_GOAL, false)
	spring.boinged.connect(_on_boing)
	add_pip(PIP_AT)
	add_moss(Vector2(1665, GROUND_Y + 6))
	add_ball(BALL_START)
	# continuous collision pushed the ball through the long sloping shelf on a run after
	# a reset; at these speeds it isn't needed
	ball.continuous_cd = RigidBody2D.CCD_MODE_DISABLED
	add_pot(POT_START)
	add_pieces()
	add_catch_area(Vector2(1680, GROUND_Y - 260), Vector2(440, 520))

func _pip_shot_target() -> Vector2:
	return pusher.to_global(Vector2(-50, -34))

func _on_pip_hit() -> Vector2:
	await pusher.push()
	return PUSH

func _on_run_started() -> void:
	super()
	bounced = false
	if spring.placed:
		spring.arm(ball, LAUNCH_APEX)

func _on_reset() -> void:
	super()
	spring.disarm()

func _on_boing() -> void:
	bounced = true
	squash_ball(Vector2(1.25, 0.72))
	pip.do_boing()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve23   (sparkle at the springboard's spot; springboard wins, spare stays)
# godot --headless --path game -- --autotest=fail23    (bumper only: rolls away, reset; then the springboard wins with the bumper still up)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve23":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["the springboard snaps in, Go lights up, the bumper stays in the tray", spring.placed and not bumper.placed and go_button.enabled])
		press_go()
		await wait_for_run(15.0)
		checks.append(["boing up to the honey: level won", bounced and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "box_whack", "tail_boing", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(bumper, BUMPER_GOAL + Vector2(40, 30))
		await wait(0.5)
		checks.append(["the bumper hangs on its peg and lights up Go", bumper.placed and go_button.enabled])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the springboard's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == SPRING_GOAL])
		var won := await run_it(15.0)
		checks.append(["the ball rolls away: not won", not won and not bounced])
		await check_reset(checks)
		test_drop(spring, SPRING_GOAL + Vector2(-50, -40))
		await wait(0.5)
		checks.append(["the springboard snaps in", spring.placed and go_button.enabled])
		press_go()
		await wait_for_run(15.0)
		checks.append(["with the springboard in (bumper still up) it wins", bumper.placed and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "tail_boing", "moss_gulp"])
