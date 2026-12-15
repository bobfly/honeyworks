extends HardLevel
## Level 56 - Belt Bridge. Two belts, one under the other, and they must point opposite
## ways. Pip, up on the right, sends the ball left onto the top belt, which carries it
## on to the left and drops it onto the bottom belt, which brings it back to the right
## and shoots it along the low shelf into the honey pot: over it goes to Moss. Both
## belts come out of the toolbox pointing right: the top one needs a tap.

const PIP_SHELF := [Vector2(1150, 300), Vector2(1700, 300)]
const POT_SHELF := [Vector2(840, 830), Vector2(1470, 845)]
const BALL_START := Vector2(1360, 256)
const PIP_AT := Vector2(1500, 308)    # facing left
const PIP_SHOT := Vector2(-330, -10)
const BELT_A := Vector2(950, 520)
const BELT_B := Vector2(660, 740)
const BELT_TRAYS := [Vector2(200, 1122), Vector2(470, 1122)]
const POT_START := Vector2(1400, 787)
const POT_KNOCK := Vector2(260, -240)
const MOSS_AT := Vector2(1770, GROUND_Y + 6)

var belts: Array[DraggablePart] = []
## For the checks.
var knocked := false
var rides := 0
var _still := 0.0

func _init() -> void:
	level_number = 56
	tray_rect = Rect2(40, 1060, 640, 126)
	run_limit = 13.0

func _build_level() -> void:
	post(Rect2(1180, 325, 26, 830 - 325 + 10))
	post(Rect2(1660, 325, 26, GROUND_Y - 325))
	post(Rect2(937, 560, 26, 830 - 560))
	post(Rect2(647, 780, 26, GROUND_Y - 780))
	post(Rect2(880, 855, 26, GROUND_Y - 855))
	post(Rect2(1430, 870, 26, GROUND_Y - 870))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(POT_SHELF[0], POT_SHELF[1])
	shelf(Vector2(1180, 420), Vector2(1206, 420), 280.0)   # Pip's shelf's post: a wall
	for i in 2:
		var b := piece(preload("res://parts/belt.tscn"), BELT_TRAYS[i], [BELT_A, BELT_B][i])
		b.turnable = true
		b.facing = 1
		b.right_facing = -1 if i == 0 else 1
		b.carried.connect(func(): rides += 1)
		belts.append(b)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 220), Vector2(300, 400))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	knocked = false
	rides = 0
	_still = 0.0
	for b in belts:
		if b.placed:
			b.arm(ball)

func _on_reset() -> void:
	super()
	for b in belts:
		b.disarm()

func _medium_process(delta: float) -> void:
	if state == State.RUNNING and _run_time > 1.5 and not ball.freeze and ball.linear_velocity.length() < 40.0:
		_still += delta
	else:
		_still = 0.0
	if state == State.RUNNING and rides >= 2 and not knocked and not ball.freeze \
			and ball.position.distance_to(pot.position) < 100.0:
		knocked = true
		Audio.play("pot_clink")
		pot.linear_velocity = LevelBase.fast(POT_KNOCK)
		pot.angular_velocity = 3.0
		ball.linear_velocity = LevelBase.fast(Vector2(-100, -40))

## Stuck against the wall at the top belt's end.
func _is_miss() -> bool:
	if rides < 2 and not knocked and ball.position.x > 1150.0 and ball.position.y > 700.0:
		return true   # came round without riding both belts: stopped before it reaches the pot
	return _still > 1.2 or super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve56    (top belt tapped to point left, bottom right: there and back, win)
# godot --headless --path game -- --autotest=fail56     (both pointing right: the top belt throws the ball off; tap it; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["both belts come out pointing right", belts[0].facing == 1 and belts[1].facing == 1])
	if mode == "solve56":
		await check_quiet_sparkle(checks)
		test_drop(belts[0], BELT_A)
		test_drop(belts[1], BELT_B)
		await wait(0.5)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the top belt's turn badge", hint_sparkle.modulate.a > 0.2
			and hint_sparkle.position.distance_to(belts[0].global_position + belts[0].turn_badge_at()) < 1.0])
		test_tap(belts[0])
		await wait(0.6)
		checks.append(["top left, bottom right", all_right()])
		press_go()
		await wait_for_run(15.0)
		checks.append(["left, drop, right, into the pot: won", rides == 2 and knocked and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "piece_turn", "ui_go", "belt_whirr", "pot_clink", "moss_gulp", "jingle_win"])
	else:
		test_drop(belts[0], BELT_A)
		test_drop(belts[1], BELT_B)
		await wait(0.5)
		var won := await run_it(15.0)
		checks.append(["both pointing right: the ball rides off the wrong end, not won", rides == 1 and not knocked and not won])
		await check_reset(checks)
		test_tap(belts[0])
		await wait(0.6)
		press_go()
		await wait_for_run(15.0)
		checks.append(["top belt turned round: it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "piece_turn", "moss_gulp"])
