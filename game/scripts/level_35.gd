extends MediumLevel
## Level 35 - Slingshot Aim. Three stakes stand on the grass at the foot of the ramp;
## the slingshot fits on any of them. It always flings the same way, so where it stands
## decides where the ball comes down: from the near stake it lands short of the honey
## shelf, from the far stake it flies over it, from the middle stake it lands on the
## shelf and rolls into the pot, which tips down to Moss.

const PIP_SHELF := [Vector2(820, 720), Vector2(1120, 720)]
const RAMP := [Vector2(520, 1012), Vector2(820, 720)]
const POT_SHELF := [Vector2(1400, 480), Vector2(1570, 480)]
const PIP_AT := Vector2(1030, 728)     # facing left
const BALL_START := Vector2(860, 676)
const PIP_SHOT := Vector2(-300, -10)
const MOSS_AT := Vector2(1790, GROUND_Y + 6)
const POT_START := Vector2(1484, 424)
const POT_KNOCK := Vector2(420, -200)
const STAKES := [100.0, 270.0, 470.0]
const RIGHT_STAKE := 1
const SLING_Y := GROUND_Y - 120
const SLING_TRAY := Vector2(1100, 1122)
## The fling's top is always this far right of the pouch, and this high.
const FLING_REACH := 793.0
const FLING_TOP := 120.0

var sling: DraggablePart
## For the checks.
var flung := false
var knocked := false

func _init() -> void:
	level_number = 35
	tray_rect = Rect2(900, 1060, 440, 126)   # on the right: the stakes are on the left
	run_limit = 12.0

func _stake(i: int) -> Vector2:
	return Vector2(STAKES[i], SLING_Y)

func _build_level() -> void:
	for x in STAKES:
		post(Rect2(x - 14, GROUND_Y - 34, 28, 34))
	post(Rect2(870, 740, 26, GROUND_Y - 740))
	post(Rect2(1090, 740, 26, GROUND_Y - 740))
	post(Rect2(1430, 505, 26, GROUND_Y - 505))
	post(Rect2(1540, 505, 26, GROUND_Y - 505))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(RAMP[0], RAMP[1])
	shelf(POT_SHELF[0], POT_SHELF[1])
	sling = piece(preload("res://parts/slingshot.tscn"), SLING_TRAY, _stake(RIGHT_STAKE))
	sling.flung.connect(_on_flung)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	for i in STAKES.size():
		if i != RIGHT_STAKE:
			sling.add_spot(self, _stake(i))
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 240), Vector2(320, 480))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	flung = false
	knocked = false
	if sling.placed:
		var pouch_x: float = sling.spot.x - 88.0
		sling.arm(ball, Vector2(pouch_x + FLING_REACH, FLING_TOP))

func _on_reset() -> void:
	super()
	sling.disarm()

func _on_flung() -> void:
	flung = true
	squash_ball(Vector2(0.75, 1.25))
	pip.look_at_global(Vector2(1300, 200))
	await Delay.on(self, 0.35)
	if state == State.RUNNING:
		pip.do_cheer()

func _medium_process(_delta: float) -> void:
	if state == State.RUNNING and flung and not knocked and not ball.freeze \
			and ball.position.distance_to(pot.position) < 100.0:
		knocked = true
		pip.clear_look()
		Audio.play("pot_clink")
		pot.linear_velocity = LevelBase.fast(POT_KNOCK)
		pot.angular_velocity = 3.0
		ball.linear_velocity = LevelBase.fast(Vector2(-120, -60))

func _is_miss() -> bool:
	if not flung:
		return ball.position.x < 80.0 and not ball.freeze
	return super()

func _reset_props() -> void:
	pip.clear_look()
	await super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve35    (the middle stake: onto the shelf, into the pot)
# godot --headless --path game -- --autotest=fail35a    (the near stake: lands short; moved to the middle, wins)
# godot --headless --path game -- --autotest=fail35b    (the far stake: flies over; moved to the middle, wins)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve35":
		await check_quiet_sparkle(checks)
		test_drop(sling, _stake(RIGHT_STAKE) + Vector2(30, -40))
		await wait(0.6)
		checks.append(["the slingshot snaps onto the middle stake", sling.placed and sling.spot == _stake(RIGHT_STAKE)])
		press_go()
		await wait_for_run(14.0)
		checks.append(["fling, onto the shelf, into the pot: level won", flung and knocked and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "sling_stretch", "sling_twang", "pot_clink", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		var wrong := 0 if mode == "fail35a" else 2
		test_drop(sling, _stake(wrong) + Vector2(-20, 30))
		await wait(0.6)
		checks.append(["the slingshot fits that stake too", sling.placed and sling.spot == _stake(wrong) and go_button.enabled])
		var won := await run_it(14.0)
		checks.append(["flung, but it misses the pot: not won (%s %s %s)" % [flung, knocked, won], flung and not knocked and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the middle stake", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == _stake(RIGHT_STAKE)])
		test_drop(sling, _stake(RIGHT_STAKE))
		await wait(0.6)
		press_go()
		await wait_for_run(14.0)
		checks.append(["from the middle stake it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "sling_twang", "moss_gulp"])
