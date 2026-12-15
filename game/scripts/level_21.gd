extends MediumLevel
## Level 21 - Pick One. The first medium level: level 1's gap again, but the tray holds
## two pieces and only one is needed. The plank bridges the gap and the ball rolls on
## to the pot. The springboard fits in the gap too (on the grass under it): the ball
## drops onto it, BOING, straight up past everyone's noses (Moss watches it go up
## and come back down), and the try resets itself: a springboard sends things UP. Either piece lights up Go: the child has to think
## which one the ball needs.

const PLANK_GOAL := Vector2(740, 463)
const PLANK_TRAY := Vector2(250, 1122)
const SPRING_GOAL := Vector2(740, GROUND_Y - 85)
const SPRING_TRAY := Vector2(530, 1124)
const BALL_START := Vector2(440, 383)
const POT_START := Vector2(1284, 470)
const PIP_AT := Vector2(270, 423)
const MOSS_AT := Vector2(1560, GROUND_Y + 6)
## The springboard throws the ball straight up, high, and it falls back down.
const UP_APEX := Vector2(746, 60)

var plank: DraggablePart
var spring: DraggablePart
## For the checks.
var boinged := false
var _boing_t := 0.0

func _init() -> void:
	level_number = 21
	tray_rect = Rect2(40, 1060, 600, 126)

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(940, 528, 26, GROUND_Y - 528))
	shelf(Vector2(60, 400), Vector2(580, 440))
	shelf(Vector2(900, 500), Vector2(1330, 520))
	plank = piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_GOAL)
	spring = piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL, false)
	spring.boinged.connect(_on_boing)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	add_catch_area(Vector2(1540, GROUND_Y - 200), Vector2(480, 420))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.8, 1.15))
	return Vector2(780, -40)

func _on_run_started() -> void:
	super()
	boinged = false
	if spring.placed:
		spring.arm(ball, UP_APEX)

func _on_reset() -> void:
	super()
	spring.disarm()
	moss.clear_look()

## BOING: straight up. Pip jumps; Moss watches it go up and come back down.
func _on_boing() -> void:
	boinged = true
	_boing_t = _run_time
	pip.do_boing()
	squash_ball(Vector2(1.25, 0.72))

func _medium_process(_delta: float) -> void:
	if state == State.RUNNING and boinged:
		moss.look_at_global(ball.global_position)

func _is_miss() -> bool:
	if boinged:
		return _run_time - _boing_t > 2.4
	return super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve21   (sparkle at the plank's spot; a wrong drop slides back; the plank wins)
# godot --headless --path game -- --autotest=fail21    (springboard only: boing over Moss, reset; then the plank wins)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve21":
		await check_quiet_sparkle(checks)
		test_drop(plank, Vector2(1500, 300))
		await wait(0.7)
		checks.append(["a far drop slides back", not plank.placed])
		checks.append(["Go stays off with nothing in", not go_button.enabled])
		await place_all_right()
		checks.append(["the plank snaps in and Go lights up, the springboard stays in the tray", plank.placed and not spring.placed and go_button.enabled])
		press_go()
		await wait_for_run(15.0)
		checks.append(["level won", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["hint_twinkle", "piece_back", "piece_snap", "ui_go", "pip_strike", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(spring, SPRING_GOAL + Vector2(30, -40))
		await wait(0.5)
		checks.append(["the springboard fits the gap's floor too, and lights up Go", spring.placed and go_button.enabled])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the plank's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == PLANK_GOAL])
		var won := await run_it(15.0)
		checks.append(["boing, straight up and down: not won", boinged and not won])
		await check_reset(checks)
		test_drop(spring, Vector2(400, 1120))
		test_drop(plank, PLANK_GOAL)
		await wait(0.5)
		press_go()
		await wait_for_run(15.0)
		checks.append(["then the plank wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["tail_boing", "jingle_fail", "moss_hmm", "moss_gulp"])
