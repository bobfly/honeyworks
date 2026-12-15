extends MediumLevel
## Level 24 - Turn the Fan. Level 7's sail cart, but the paddle fan comes out of the
## toolbox facing the wrong way. Once it is on its spot a little round badge with a
## two-way arrow shows on it: tap the fan and it turns round. Facing left, the wind
## blows the cart back into the stopper behind it, tok, and nothing else happens;
## facing right, the cart sails the honey to Moss.

const START_SHELF := [Vector2(60, 400), Vector2(560, 436)]
const BOAT_SHELF := [Vector2(820, 880), Vector2(1500, 880)]
const BALL_START := Vector2(440, 383)
const PIP_AT := Vector2(270, 423)
const PIP_SHOT := Vector2(430, -20)
const FAN_GOAL := Vector2(720, GROUND_Y - 136)
const FAN_TRAY := Vector2(330, 1120)
const BOAT_START := Vector2(1050, 821)
const BOAT_END := Vector2(1278, 821)

var fan: DraggablePart
var boat: LeafBoat
## For the checks.
var sailed := false
var sailed_back := false
var _blow_t := 0.0

func _init() -> void:
	level_number = 24
	tray_rect = Rect2(40, 1060, 560, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(860, 905, 26, GROUND_Y - 905))
	post(Rect2(1440, 905, 26, GROUND_Y - 905))
	shelf(START_SHELF[0], START_SHELF[1])
	shelf(BOAT_SHELF[0], BOAT_SHELF[1])
	fan = piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL)
	fan.turnable = true
	fan.facing = -1
	fan.blow_started.connect(_on_blow)
	add_pip(PIP_AT)
	add_moss(Vector2(1665, GROUND_Y + 6))
	add_ball(BALL_START)
	add_pot(BOAT_START + LeafBoat.POT_ON_BOAT)
	boat = LeafBoat.new()
	boat.setup(self, BOAT_START, BOAT_END, Vector2(1665, GROUND_Y - 280))
	add_child(boat)
	boat.add_back_stop()
	add_pieces()
	add_catch_area(Vector2(1720, GROUND_Y - 240), Vector2(330, 480))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	sailed = false
	sailed_back = false
	if fan.placed:
		fan.arm(ball)

func _on_reset() -> void:
	super()
	fan.disarm()

func _on_blow() -> void:
	if state != State.RUNNING:
		return
	_blow_t = _run_time
	if fan.facing > 0:
		sailed = true
		boat.sail([pip.nodes["Hat"], moss.nodes["Leaf"]])
	else:
		sailed_back = true
		boat.sail_back([pip.nodes["Hat"], moss.nodes["Leaf"]])

func _is_miss() -> bool:
	if sailed:
		return pot.position.y > GROUND_Y - 80
	if sailed_back:
		return _run_time - _blow_t > 2.2
	return super()

func _reset_props() -> void:
	boat.go_home()
	await super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve24   (fan dropped facing left, tapped round, sails to Moss)
# godot --headless --path game -- --autotest=fail24    (left as it comes: the cart rolls back into its stopper; reset; turn it and win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["the fan comes out facing left", fan.facing == -1 and fan.look.get_child(1).scale.x < 0])
	if mode == "solve24":
		await check_quiet_sparkle(checks)
		test_drop(fan, FAN_GOAL + Vector2(-60, 40))
		await wait(0.5)
		checks.append(["on its spot the turn badge shows, Go lights up", fan.placed and fan.turn_badge.visible and go_button.enabled])
		press_hint()
		await wait(0.4)
		checks.append(["the hint now points at the turn badge", hint_sparkle.modulate.a > 0.2
			and hint_sparkle.position.distance_to(fan.global_position + fan.turn_badge_at()) < 1.0])
		test_tap(fan)
		await wait(0.6)
		checks.append(["a tap turns it round where it is", fan.placed and fan.facing == 1 and fan.position == FAN_GOAL
			and fan.look.get_child(1).scale.x > 0])
		test_tap(fan)
		await wait(0.6)
		checks.append(["another tap turns it back", fan.facing == -1])
		test_tap(fan)
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["the wind sails the cart: level won", sailed and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "piece_turn", "ui_go", "fan_clack", "fan_whirr", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(fan, FAN_GOAL)
		await wait(0.5)
		var won := await run_it(16.0)
		checks.append(["blowing the wrong way the cart rolls back: not won", sailed_back and not sailed and not won])
		await check_reset(checks)
		checks.append(["the cart came home", boat.position.distance_to(BOAT_START) < 2.0])
		test_tap(fan)
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["turned round, it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["stop_tok", "jingle_fail", "piece_turn", "moss_gulp"])
