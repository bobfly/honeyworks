extends HardLevel
## Level 54 - Bridge or Seesaw. One plank, two faint spots: across the gap after Pip's
## shelf (a bridge), or down on the rock below it (a seesaw). As a seesaw it does
## nothing useful: the ball drops into the gap, thumps the plank and rolls away. As a
## bridge, the ball crosses, drops off the next shelf onto the springboard, BOING, up
## onto the high shelf and into the honey pot, which tips down to Moss.

const PIP_SHELF := [Vector2(60, 400), Vector2(560, 430)]
const MID_SHELF := [Vector2(950, 440), Vector2(1240, 470)]
const HIGH_SHELF := [Vector2(1460, 320), Vector2(1800, 345)]
const BALL_START := Vector2(440, 383)
const PIP_AT := Vector2(270, 423)
const PIP_SHOT := Vector2(700, -30)
const PLANK_GOAL := Vector2(755, 453)
const PLANK_ROT := 0.026
const ROCK_X := 760.0
const ROCK_SPOT := Vector2(ROCK_X, GROUND_Y - 78)
const ROCK_ROT := 0.3
const PLANK_TRAY := Vector2(250, 1122)
const SPRING_GOAL := Vector2(1340, GROUND_Y - 85)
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
	level_number = 54
	tray_rect = Rect2(40, 1060, 680, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(520, 455, 26, GROUND_Y - 455))
	post(Rect2(990, 465, 26, GROUND_Y - 465))
	post(Rect2(1200, 495, 26, GROUND_Y - 495))
	post(Rect2(1760, 370, 26, GROUND_Y - 370))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(MID_SHELF[0], MID_SHELF[1])
	shelf(HIGH_SHELF[0], HIGH_SHELF[1])
	rock(ROCK_X, 70.0, 60.0)
	plank = piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_GOAL)
	plank.goal_rot = PLANK_ROT
	spring = piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL)
	spring.boinged.connect(_on_boing)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	plank.target.rotation = PLANK_ROT
	plank.add_spot(self, ROCK_SPOT, ROCK_ROT)
	faint_all()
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
# godot --headless --path game -- --autotest=solve54    (plank as a bridge, springboard: win)
# godot --headless --path game -- --autotest=fail54     (plank on the rock: the ball drops in the gap; move it up; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["two faint spots for the plank", plank.alt_targets.size() == 1 and plank.alt_targets[0].faint])
	if mode == "solve54":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["plank across the gap, springboard in", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(14.0)
		checks.append(["across, BOING, into the pot: won", boinged and knocked and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "tail_boing", "pot_clink", "moss_gulp", "jingle_win"])
	else:
		test_drop(plank, ROCK_SPOT + Vector2(20, -30))
		test_drop(spring, SPRING_GOAL)
		await wait(0.6)
		checks.append(["the plank tips over the rock like a seesaw", plank.placed and plank.spot == ROCK_SPOT and is_equal_approx(plank.rotation, ROCK_ROT)])
		var won := await run_it(14.0)
		checks.append(["the ball drops into the gap: not won", not boinged and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the bridge spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == PLANK_GOAL])
		test_drop(plank, PLANK_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(14.0)
		checks.append(["as a bridge it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "tail_boing", "moss_gulp"])
