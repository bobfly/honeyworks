extends MediumLevel
## Level 25 - Turn the Springboard. Pip's tail springboard throws the ball the way the
## tail points. It comes out of the toolbox pointing back toward Pip: on its spot the
## ball boings up and back onto Pip's shelf (Pip ducks, hat pops) and rolls down to
## nowhere. Tap it round and it boings the ball over to the honey shelf instead.

const BALL_START := Vector2(440, 383)
const POT_START := Vector2(1580, 300)
const PIP_AT := Vector2(270, 423)
const HIGH_SHELF := [Vector2(1330, 326), Vector2(1620, 362)]
const SPRING_GOAL := Vector2(760, GROUND_Y - 85)
const SPRING_TRAY := Vector2(250, 1124)
## Pointing right: over to the honey. Pointing left: back up onto Pip's shelf.
const RIGHT_APEX := Vector2(1240, 140)
const LEFT_APEX := Vector2(560, 150)

var spring: DraggablePart
## For the checks.
var boinged_right := false
var boinged_left := false
var _boing_t := 0.0

func _init() -> void:
	level_number = 25
	tray_rect = Rect2(40, 1060, 420, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(1460, 370, 26, GROUND_Y - 370))
	shelf(Vector2(60, 400), Vector2(580, 440))
	shelf(HIGH_SHELF[0], HIGH_SHELF[1])
	spring = piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL)
	spring.turnable = true
	spring.facing = -1
	spring.boinged.connect(_on_boing)
	add_pip(PIP_AT)
	add_moss(Vector2(1665, GROUND_Y + 6))
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	add_catch_area(Vector2(1680, GROUND_Y - 260), Vector2(440, 520))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.8, 1.15))
	return Vector2(420, -40)

func _on_run_started() -> void:
	super()
	boinged_right = false
	boinged_left = false
	if spring.placed:
		spring.arm(ball, RIGHT_APEX if spring.facing > 0 else LEFT_APEX)

func _on_reset() -> void:
	super()
	spring.disarm()

func _on_boing() -> void:
	_boing_t = _run_time
	if spring.facing > 0:
		boinged_right = true
	else:
		boinged_left = true
	squash_ball(Vector2(1.25, 0.72))
	pip.do_boing()

func _is_miss() -> bool:
	if boinged_left:
		return _run_time - _boing_t > 2.8
	return super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve25   (springboard dropped pointing left, tapped round, wins)
# godot --headless --path game -- --autotest=fail25    (left as it comes: boing back to Pip; reset; turn it and win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["the springboard comes out pointing left", spring.facing == -1])
	if mode == "solve25":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["dropped and tapped round", spring.placed and spring.facing == 1 and go_button.enabled])
		press_go()
		await wait_for_run(15.0)
		checks.append(["boing over to the honey: level won", boinged_right and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "piece_turn", "ui_go", "tail_boing", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(spring, SPRING_GOAL + Vector2(40, -30))
		await wait(0.5)
		var won := await run_it(15.0)
		checks.append(["boing back toward Pip: not won", boinged_left and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the turn badge", hint_sparkle.modulate.a > 0.2
			and hint_sparkle.position.distance_to(spring.global_position + spring.turn_badge_at()) < 1.0])
		test_tap(spring)
		await wait(0.6)
		press_go()
		await wait_for_run(15.0)
		checks.append(["turned round, it wins", boinged_right and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["tail_boing", "jingle_fail", "piece_turn", "moss_gulp"])
