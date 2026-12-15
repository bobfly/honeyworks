extends HardLevel
## Level 43 - Belt Backwards. The belt comes out of the tray with its arrow pointing
## back at Pip. Put in like that, it carries the ball the wrong way and drops it on the
## grass. Tap it so the big arrow points at Moss: the ball lands on the belt, zooms off
## its far end, flies the gap and rolls into the honey pot, which tips down to Moss.

const PIP_SHELF := [Vector2(60, 360), Vector2(460, 380)]
const POT_SHELF := [Vector2(1040, 770), Vector2(1440, 790)]
const BALL_START := Vector2(360, 345)
const PIP_AT := Vector2(190, 354)
const PIP_SHOT := Vector2(300, -10)
const BELT_GOAL := Vector2(700, 640)
const BELT_TRAY := Vector2(300, 1122)
const POT_START := Vector2(1370, 731)
const POT_KNOCK := Vector2(260, -200)
const MOSS_AT := Vector2(1720, GROUND_Y + 6)

var belt: DraggablePart
## For the checks.
var carried := false
var knocked := false

func _init() -> void:
	level_number = 43
	tray_rect = Rect2(40, 1060, 520, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 390, 26, GROUND_Y - 390))
	post(Rect2(420, 410, 26, GROUND_Y - 410))
	post(Rect2(687, 680, 26, GROUND_Y - 680))
	post(Rect2(1080, 795, 26, GROUND_Y - 795))
	post(Rect2(1400, 815, 26, GROUND_Y - 815))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(POT_SHELF[0], POT_SHELF[1])
	belt = piece(preload("res://parts/belt.tscn"), BELT_TRAY, BELT_GOAL)
	belt.turnable = true
	belt.facing = -1
	belt.right_facing = 1
	belt.carried.connect(func(): carried = true)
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

func _medium_process(_delta: float) -> void:
	if state == State.RUNNING and not knocked and not ball.freeze \
			and ball.position.distance_to(pot.position) < 100.0:
		knocked = true
		Audio.play("pot_clink")
		pot.linear_velocity = LevelBase.fast(POT_KNOCK)
		pot.angular_velocity = 3.0
		ball.linear_velocity = LevelBase.fast(Vector2(-100, -40))

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve43    (belt dropped arrow-back, tapped round, wins)
# godot --headless --path game -- --autotest=fail43     (left arrow-back: the ball rides back onto the grass; reset; tap; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["the belt comes out pointing back at Pip", belt.facing == -1])
	if mode == "solve43":
		await check_quiet_sparkle(checks)
		test_drop(belt, BELT_GOAL + Vector2(-50, 40))
		await wait(0.5)
		checks.append(["on its spot the turn badge shows, Go lights up", belt.placed and belt.turn_badge.visible and go_button.enabled])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the turn badge", hint_sparkle.modulate.a > 0.2
			and hint_sparkle.position.distance_to(belt.global_position + belt.turn_badge_at()) < 1.0])
		test_tap(belt)
		await wait(0.6)
		checks.append(["a tap turns it to point at Moss", belt.facing == 1 and belt.position == BELT_GOAL])
		press_go()
		await wait_for_run(14.0)
		checks.append(["the belt shoots the ball over the gap into the pot: won", carried and knocked and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "piece_turn", "ui_go", "belt_whirr", "pot_clink", "moss_gulp", "jingle_win"])
	else:
		test_drop(belt, BELT_GOAL)
		await wait(0.5)
		var won := await run_it(14.0)
		checks.append(["pointing back, it carries the ball onto the grass: not won", carried and not knocked and not won and ball.position.x < 600.0])
		await check_reset(checks)
		test_tap(belt)
		await wait(0.6)
		press_go()
		await wait_for_run(14.0)
		checks.append(["turned round, it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "piece_turn", "moss_gulp"])
