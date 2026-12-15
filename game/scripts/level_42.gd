extends HardLevel
## Level 42 - Belt Ride. The new piece: a conveyor belt. Pip's ball rolls off his shelf
## and drops into the low dip; nothing there but grass. Put the belt in, slanting up
## out of the dip, and it carries the ball UP (something no plank can do) onto Moss's
## shelf, where it rolls into the honey pot and tips it down to Moss.

const PIP_SHELF := [Vector2(60, 420), Vector2(520, 440)]
const POT_SHELF := [Vector2(905, 655), Vector2(1400, 675)]
const BALL_START := Vector2(400, 404)
const PIP_AT := Vector2(230, 412)
const PIP_SHOT := Vector2(430, -10)
const BELT_GOAL := Vector2(730, 720)
const BELT_ROT := -0.38
const BELT_TRAY := Vector2(300, 1122)
const POT_START := Vector2(1330, 617)
const POT_KNOCK := Vector2(300, -220)
const MOSS_AT := Vector2(1700, GROUND_Y + 6)

var belt: DraggablePart
## For the checks.
var carried := false
var knocked := false

func _init() -> void:
	level_number = 42
	tray_rect = Rect2(40, 1060, 520, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 450, 26, GROUND_Y - 450))
	post(Rect2(480, 470, 26, GROUND_Y - 470))
	post(Rect2(717, 760, 26, GROUND_Y - 760))
	post(Rect2(980, 680, 26, GROUND_Y - 680))
	post(Rect2(1360, 700, 26, GROUND_Y - 700))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(POT_SHELF[0], POT_SHELF[1])
	belt = piece(preload("res://parts/belt.tscn"), BELT_TRAY, BELT_GOAL)
	belt.goal_rot = BELT_ROT
	belt.target.rotation = BELT_ROT
	belt.carried.connect(func(): carried = true; pip.look_at_global(POT_START))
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
	carried = false
	knocked = false
	if belt.placed:
		belt.arm(ball)

func _on_reset() -> void:
	super()
	belt.disarm()
	pip.clear_look()

func _medium_process(_delta: float) -> void:
	if state == State.RUNNING and not knocked and not ball.freeze \
			and ball.position.distance_to(pot.position) < 100.0:
		knocked = true
		Audio.play("pot_clink")
		pot.linear_velocity = LevelBase.fast(POT_KNOCK)
		pot.angular_velocity = 3.0
		ball.linear_velocity = LevelBase.fast(Vector2(-100, -40))

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve42    (belt in: up out of the dip, into the pot, win)
# godot --headless --path game -- --autotest=fail42     (no belt: Go waits; hint at the belt's spot; add it, win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve42":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["the belt snaps in, slanting up", all_right() and is_equal_approx(belt.rotation, BELT_ROT) and go_button.enabled])
		press_go()
		await wait_for_run(14.0)
		checks.append(["the belt carries the ball up into the pot: level won", carried and knocked and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "belt_whirr", "pot_clink", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		press_go()
		await wait(0.3)
		checks.append(["no belt: Go waits", state == State.EDIT])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the belt's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == BELT_GOAL])
		test_drop(belt, BELT_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(14.0)
		checks.append(["with the belt it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["ui_denied", "belt_whirr", "moss_gulp"])
