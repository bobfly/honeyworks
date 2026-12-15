extends HardLevel
## Level 58 - Trick Shot. Level 35's slingshot with two stakes, then a bounce. Pip
## sends the ball down the ramp into the slingshot; TWANG, up and over him. From the
## right stake it comes down onto the honey bumper hanging high on the right: DING, up
## again and over into the honey pot on the top shelf, which tips down to Moss. From the
## other stake it falls short, under the bumper.

const PIP_SHELF := [Vector2(820, 720), Vector2(1120, 720)]
const RAMP := [Vector2(520, 1012), Vector2(820, 720)]
const POT_SHELF := [Vector2(1580, 420), Vector2(1770, 440)]
const PIP_AT := Vector2(1030, 728)     # facing left
const BALL_START := Vector2(860, 676)
const PIP_SHOT := Vector2(-300, -10)
const MOSS_AT := Vector2(1790, GROUND_Y + 6)
const POT_START := Vector2(1700, 377)
const POT_KNOCK := Vector2(240, -300)
const BUMPER_GOAL := Vector2(1420, 300)
const BUMPER_APEX := Vector2(1490, 120)
const BUMPER_TRAY := Vector2(1290, 1122)
const STAKES := [150.0, 330.0]
const RIGHT_STAKE := 1
const SLING_Y := GROUND_Y - 120
const SLING_TRAY := Vector2(1100, 1122)
## The fling's top is always this far right of the pouch, and this high.
const FLING_REACH := 793.0
const FLING_TOP := 120.0

var sling: DraggablePart
var bumper: DraggablePart
## For the checks.
var flung := false
var pinged := false
var knocked := false

func _init() -> void:
	level_number = 58
	tray_rect = Rect2(900, 1060, 560, 126)   # on the right: the stakes are on the left
	run_limit = 12.0

func _stake(i: int) -> Vector2:
	return Vector2(STAKES[i], SLING_Y)

func _build_level() -> void:
	for x in STAKES:
		post(Rect2(x - 14, GROUND_Y - 34, 28, 34))
	post(Rect2(870, 740, 26, GROUND_Y - 740))
	post(Rect2(1090, 740, 26, GROUND_Y - 740))
	post(Rect2(1620, 445, 26, GROUND_Y - 445))
	post(Rect2(1500, BUMPER_GOAL.y - 24, 26, GROUND_Y - BUMPER_GOAL.y + 24))
	peg(1513, BUMPER_GOAL.y, BUMPER_GOAL.x)
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(RAMP[0], RAMP[1])
	shelf(POT_SHELF[0], POT_SHELF[1])
	sling = piece(preload("res://parts/slingshot.tscn"), SLING_TRAY, _stake(RIGHT_STAKE))
	sling.flung.connect(_on_flung)
	bumper = piece(preload("res://parts/honey-bumper.tscn"), BUMPER_TRAY, BUMPER_GOAL)
	bumper.pinged.connect(func(): pinged = true; moss.look_at_global(POT_START))
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	for i in STAKES.size():
		if i != RIGHT_STAKE:
			sling.add_spot(self, _stake(i))
	faint_all()
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 240), Vector2(320, 480))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	flung = false
	pinged = false
	knocked = false
	if bumper.placed:
		bumper.arm(ball, BUMPER_APEX)
	if sling.placed:
		var pouch_x: float = sling.spot.x - 88.0
		sling.arm(ball, Vector2(pouch_x + FLING_REACH, FLING_TOP))

func _on_reset() -> void:
	super()
	sling.disarm()
	bumper.disarm()

func _on_flung() -> void:
	flung = true
	squash_ball(Vector2(0.75, 1.25))
	pip.look_at_global(Vector2(1300, 200))
	await Delay.on(self, 0.35)
	if state == State.RUNNING:
		pip.do_cheer()

func _medium_process(_delta: float) -> void:
	if state == State.RUNNING and pinged and not knocked and not ball.freeze \
			and ball.position.distance_to(pot.position) < 125.0:
		knocked = true
		pip.clear_look()
		Audio.play("pot_clink")
		pot.linear_velocity = LevelBase.fast(POT_KNOCK)
		pot.angular_velocity = 3.0
		ball.linear_velocity = LevelBase.fast(Vector2(-260, -320))

func _is_miss() -> bool:
	if not flung:
		return ball.position.x < 80.0 and not ball.freeze
	return super()

func _reset_props() -> void:
	pip.clear_look()
	moss.clear_look()
	await super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve58    (slingshot on the far stake, bumper: twang, ding, into the pot)
# godot --headless --path game -- --autotest=fail58     (the near stake: it falls short under the bumper; move it; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve58":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["slingshot on the right stake, bumper on its peg", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(14.0)
		checks.append(["twang, ding, into the pot: won", flung and pinged and knocked and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "sling_twang", "bumper_ding", "pot_clink", "moss_gulp", "jingle_win"])
	else:
		test_drop(sling, _stake(0) + Vector2(-20, 30))
		test_drop(bumper, BUMPER_GOAL)
		await wait(0.6)
		checks.append(["the slingshot fits the near stake too", sling.placed and sling.spot == _stake(0) and go_button.enabled])
		var won := await run_it(14.0)
		checks.append(["from the near stake it falls short: not won", flung and not pinged and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the other stake", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == _stake(RIGHT_STAKE)])
		test_drop(sling, _stake(RIGHT_STAKE))
		await wait(0.6)
		press_go()
		await wait_for_run(14.0)
		checks.append(["from the right stake it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "bumper_ding", "moss_gulp"])
