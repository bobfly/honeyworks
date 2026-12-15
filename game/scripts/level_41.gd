extends HardLevel
## Level 41 - Faint Spots. The first hard level: the spots show only as faint outlines,
## lighting up as their piece comes near. The plank bridges the gap after Pip's shelf;
## the ball rolls off the middle shelf onto the springboard, BOING, up onto the high
## shelf and into the honey pot, which tips down to Moss.

const PIP_SHELF := [Vector2(60, 400), Vector2(580, 440)]
const MID_SHELF := [Vector2(900, 500), Vector2(1240, 530)]
const HIGH_SHELF := [Vector2(1460, 320), Vector2(1800, 345)]
const BALL_START := Vector2(440, 383)
const PIP_AT := Vector2(270, 423)
const PIP_SHOT := Vector2(780, -40)
const PLANK_GOAL := Vector2(740, 463)
const PLANK_TRAY := Vector2(250, 1122)
const SPRING_GOAL := Vector2(1330, GROUND_Y - 85)
const SPRING_TRAY := Vector2(560, 1124)
const BALL_APEX := Vector2(1470, 180)
const POT_START := Vector2(1730, 286)
const POT_KNOCK := Vector2(160, -160)
const MOSS_AT := Vector2(1770, GROUND_Y + 6)

var plank: DraggablePart
var spring: DraggablePart
## For the checks.
var boinged := false
var knocked := false

func _init() -> void:
	level_number = 41
	tray_rect = Rect2(40, 1060, 680, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(930, 525, 26, GROUND_Y - 525))
	post(Rect2(1200, 555, 26, GROUND_Y - 555))
	post(Rect2(1760, 370, 26, GROUND_Y - 370))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(MID_SHELF[0], MID_SHELF[1])
	shelf(HIGH_SHELF[0], HIGH_SHELF[1])
	plank = piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_GOAL)
	spring = piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL)
	spring.boinged.connect(_on_boing)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 220), Vector2(300, 400))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	boinged = false
	knocked = false
	if spring.placed:
		spring.arm(ball, BALL_APEX)

func _on_reset() -> void:
	super()
	spring.disarm()

func _on_boing() -> void:
	boinged = true
	squash_ball(Vector2(1.25, 0.72))
	pip.do_boing()

func _medium_process(_delta: float) -> void:
	if state == State.RUNNING and boinged and not knocked and not ball.freeze \
			and ball.position.distance_to(pot.position) < 100.0:
		knocked = true
		Audio.play("pot_clink")
		pot.linear_velocity = LevelBase.fast(POT_KNOCK)
		pot.angular_velocity = 3.0
		ball.linear_velocity = LevelBase.fast(Vector2(-120, -40))

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve41    (faint spots at the start, light up near: both pieces in, win)
# godot --headless --path game -- --autotest=fail41     (no springboard: off the shelf onto the grass; add it, win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["both spots show faintly from the start", plank.target.faint and spring.target.faint and plank.target.visible])
	if mode == "solve41":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["plank and springboard in", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(14.0)
		checks.append(["bridge, boing, into the pot: level won", boinged and knocked and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "tail_boing", "pot_clink", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(plank, PLANK_GOAL)
		await wait(0.6)
		press_go()
		await wait(0.3)
		checks.append(["one piece in: Go waits", state == State.EDIT])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the springboard's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == SPRING_GOAL])
		test_drop(spring, SPRING_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(14.0)
		checks.append(["with both it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["ui_denied", "tail_boing", "moss_gulp"])
