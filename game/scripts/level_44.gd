extends HardLevel
## Level 44 - Belt and Fan. Two pieces that both turn round: the belt and the paddle
## fan. The belt comes out pointing the right way; the fan doesn't. The ball drops on
## the belt, rides it to the end, falls onto the paddles: whirr, and the wind sails
## the cart and the honey to Moss. Fan the wrong way: the cart bumps its stopper.

const PIP_SHELF := [Vector2(60, 330), Vector2(400, 350)]
const BOAT_SHELF := [Vector2(1120, 880), Vector2(1660, 880)]
const BALL_START := Vector2(300, 315)
const PIP_AT := Vector2(150, 324)
const PIP_SHOT := Vector2(300, -10)
const BELT_GOAL := Vector2(570, 600)
const BELT_TRAY := Vector2(230, 1122)
const FAN_GOAL := Vector2(990, GROUND_Y - 136)
const FAN_TRAY := Vector2(520, 1120)
const BOAT_START := Vector2(1260, 821)
const BOAT_END := Vector2(1480, 821)
const MOSS_AT := Vector2(1790, GROUND_Y + 6)

var belt: DraggablePart
var fan: DraggablePart
var boat: LeafBoat
## For the checks.
var carried := false
var sailed := false
var sailed_back := false
var _blow_t := 0.0

func _init() -> void:
	level_number = 44
	tray_rect = Rect2(40, 1060, 680, 126)
	run_limit = 13.0

func _build_level() -> void:
	post(Rect2(90, 360, 26, GROUND_Y - 360))
	post(Rect2(360, 380, 26, GROUND_Y - 380))
	post(Rect2(557, 640, 26, GROUND_Y - 640))
	post(Rect2(1160, 905, 26, GROUND_Y - 905))
	post(Rect2(1600, 905, 26, GROUND_Y - 905))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(BOAT_SHELF[0], BOAT_SHELF[1])
	belt = piece(preload("res://parts/belt.tscn"), BELT_TRAY, BELT_GOAL)
	belt.turnable = true
	belt.facing = 1
	belt.right_facing = 1
	belt.carried.connect(func(): carried = true)
	fan = piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL)
	fan.turnable = true
	fan.facing = -1
	fan.right_facing = 1
	fan.blow_started.connect(_on_blow)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(BOAT_START + LeafBoat.POT_ON_BOAT)
	boat = LeafBoat.new()
	boat.setup(self, BOAT_START, BOAT_END, MOSS_AT + Vector2(0, -280))
	add_child(boat)
	boat.add_back_stop()
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x + 40, GROUND_Y - 240), Vector2(300, 480))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	carried = false
	sailed = false
	sailed_back = false
	if belt.placed:
		belt.arm(ball)
	if fan.placed:
		fan.arm(ball)

func _on_reset() -> void:
	super()
	belt.disarm()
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
# godot --headless --path game -- --autotest=solve44    (belt as it comes, fan tapped round: wins)
# godot --headless --path game -- --autotest=fail44     (both as they come: the cart bumps its stopper; tap the fan; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["the belt comes out right, the fan the wrong way", belt.facing == 1 and fan.facing == -1])
	if mode == "solve44":
		await check_quiet_sparkle(checks)
		test_drop(belt, BELT_GOAL)
		test_drop(fan, FAN_GOAL)
		await wait(0.5)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the fan's turn badge", hint_sparkle.modulate.a > 0.2
			and hint_sparkle.position.distance_to(fan.global_position + fan.turn_badge_at()) < 1.0])
		test_tap(fan)
		await wait(0.6)
		checks.append(["both right now", all_right()])
		press_go()
		await wait_for_run(15.0)
		checks.append(["belt, paddles, wind, cart: level won", carried and sailed and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "piece_turn", "ui_go", "belt_whirr", "fan_clack", "fan_whirr", "moss_gulp", "jingle_win"])
	else:
		test_drop(belt, BELT_GOAL)
		test_drop(fan, FAN_GOAL)
		await wait(0.5)
		var won := await run_it(15.0)
		checks.append(["the fan blows the wrong way: the cart bumps its stopper", carried and sailed_back and not won])
		await check_reset(checks)
		test_tap(fan)
		await wait(0.6)
		press_go()
		await wait_for_run(15.0)
		checks.append(["fan turned round, it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["stop_tok", "jingle_fail", "moss_gulp"])
