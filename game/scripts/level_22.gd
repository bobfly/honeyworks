extends MediumLevel
## Level 22 - Which Way Down. One plank, two spots that both glow: high across the gap
## to the honey (the way to Moss), or low under it. On the low spot the ball drops onto
## the plank, rolls off the end and SPLASH, into the muddy puddle on the grass. Pip
## jumps, Moss shrugs, and the try resets itself; the child picks the plank up and
## tries the other spot.

const HIGH_GOAL := Vector2(740, 463)
const LOW_SPOT := Vector2(880, 720)
const PLANK_TRAY := Vector2(250, 1122)
const BALL_START := Vector2(440, 383)
const POT_START := Vector2(1284, 470)
const PIP_AT := Vector2(270, 423)
const MOSS_AT := Vector2(1730, GROUND_Y + 6)
const PUDDLE_AT := Vector2(1340, GROUND_Y + 4)

var plank: DraggablePart
var puddle: Puddle
## For the checks.
var splashed := false
var _splash_t := 0.0

func _init() -> void:
	level_number = 22
	tray_rect = Rect2(40, 1060, 420, 126)

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(1300, 520, 26, GROUND_Y - 520))
	shelf(Vector2(60, 400), Vector2(580, 440))
	shelf(Vector2(900, 500), Vector2(1340, 520))
	puddle = Puddle.new()
	puddle.width = 440.0
	puddle.position = PUDDLE_AT
	add_child(puddle)
	plank = piece(preload("res://parts/plank.tscn"), PLANK_TRAY, HIGH_GOAL)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	plank.add_spot(self, LOW_SPOT)
	add_catch_area(Vector2(1700, GROUND_Y - 200), Vector2(480, 420))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.8, 1.15))
	return Vector2(780, -40)

func _on_run_started() -> void:
	super()
	splashed = false

func _medium_process(_delta: float) -> void:
	if state != State.RUNNING or splashed:
		return
	if puddle.has_point(ball.position):
		splashed = true
		_splash_t = _run_time
		puddle.splash(ball.position.x)
		ball.linear_velocity = Vector2(ball.linear_velocity.x * 0.15, 0)
		ball.angular_velocity = 0.0
		ball.linear_damp = 8.0
		squash_ball(Vector2(1.3, 0.7))
		pip.do_boing()

func _on_reset() -> void:
	super()
	ball.linear_damp = 0.0

func _is_miss() -> bool:
	if splashed:
		return _run_time - _splash_t > 0.8
	return super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve22   (sparkle at the high spot; the plank there wins)
# godot --headless --path game -- --autotest=fail22    (plank on the low spot: splash, reset; moved up, it wins)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve22":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["the plank snaps onto the high spot", plank.placed and plank.spot == HIGH_GOAL and go_button.enabled])
		press_go()
		await wait_for_run(15.0)
		checks.append(["level won", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "pip_strike", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(plank, LOW_SPOT + Vector2(30, 40))
		await wait(0.5)
		checks.append(["the plank snaps onto the low spot too, and Go lights up", plank.placed and plank.spot == LOW_SPOT and go_button.enabled])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the high spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == HIGH_GOAL])
		var won := await run_it(15.0)
		checks.append(["splash in the puddle: not won", splashed and not won])
		await check_reset(checks)
		test_drop(plank, HIGH_GOAL + Vector2(-20, 30))
		await wait(0.5)
		checks.append(["moved up to the high spot", plank.placed and plank.spot == HIGH_GOAL])
		press_go()
		await wait_for_run(15.0)
		checks.append(["then it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["puddle_splash", "jingle_fail", "moss_gulp"])
