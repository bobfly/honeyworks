extends MediumLevel
## Level 36 - Windy Gate. Level 24's sail cart, now empty: the honey pot waits up on a
## shelf behind a gate. The fan blows the cart along the low shelf; at the end its nose
## pokes the lever's knob, CLICK, the rope opens the gate and the pot slides to Moss.
## Two pieces: the fan and the lever.

const START_SHELF := [Vector2(60, 400), Vector2(560, 436)]
const BOAT_SHELF := [Vector2(820, 880), Vector2(1530, 880)]
const POT_SHELF := [Vector2(1180, 480), Vector2(1560, 520)]
const BALL_START := Vector2(440, 383)
const PIP_AT := Vector2(270, 423)
const PIP_SHOT := Vector2(430, -20)
const FAN_GOAL := Vector2(720, GROUND_Y - 136)
const FAN_TRAY := Vector2(250, 1120)
const LEVER_TRAY := Vector2(560, 1122)
const BOAT_START := Vector2(1000, 821)
const BOAT_END := Vector2(1200, 821)
## The lever stands past the stopper, its arm reaching back: the knob sits just over
## the cart's nose when the cart stops.
const LEVER_GOAL := Vector2(1459, 851)
const POT_START := Vector2(1446, 452)
const GATE_HINGE := Vector2(1532, 350)
const MOSS_AT := Vector2(1745, GROUND_Y + 6)
const POT_OUT := Vector2(300, -260)

var fan: DraggablePart
var lever: DraggablePart
var boat: LeafBoat
var gate: Gate
## For the checks.
var sailed := false
var bumped := false
var gate_opened := false
var _bump_t := 0.0

func _init() -> void:
	level_number = 36
	tray_rect = Rect2(40, 1060, 680, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(860, 905, 26, GROUND_Y - 905))
	post(Rect2(1480, 905, 26, GROUND_Y - 905))
	post(Rect2(1534, 545, 26, 880 - 545))   # behind the lever, clear of the cart
	post(Rect2(1590, 330, 26, GROUND_Y - 330 - 300))
	peg(1603, 340, GATE_HINGE.x - 6)
	shelf(START_SHELF[0], START_SHELF[1])
	shelf(BOAT_SHELF[0], BOAT_SHELF[1])
	shelf(POT_SHELF[0], POT_SHELF[1])
	gate = Gate.new()
	gate.position = GATE_HINGE
	add_child(gate)
	gate.add_rope(self, LEVER_GOAL + Vector2(30, 22))
	fan = piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL)
	fan.blow_started.connect(_on_blow)
	lever = piece(preload("res://parts/lever.tscn"), LEVER_TRAY, LEVER_GOAL)
	lever.facing = -1
	lever.right_facing = -1
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	boat = LeafBoat.new()
	boat.carries_pot = false
	boat.setup(self, BOAT_START, BOAT_END, MOSS_AT + Vector2(0, -280))
	add_child(boat)
	boat.bumped.connect(_on_bumped)
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 240), Vector2(320, 480))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _medium_process(_delta: float) -> void:
	gate.show_rope(lever.placed)

func _on_run_started() -> void:
	super()
	sailed = false
	bumped = false
	gate_opened = false
	if fan.placed:
		fan.arm(ball)

func _on_reset() -> void:
	super()
	fan.disarm()
	lever.disarm()

func _on_blow() -> void:
	if state != State.RUNNING:
		return
	sailed = true
	boat.sail([pip.nodes["Hat"], moss.nodes["Leaf"]])

## The cart's nose bumps the stopper: with the lever there, it pokes the knob too.
func _on_bumped() -> void:
	bumped = true
	_bump_t = _run_time
	if not lever.placed or state != State.RUNNING:
		return
	lever.press()
	gate_opened = true
	gate.open()
	await Delay.on(self, 0.25)
	if state != State.RUNNING:
		return
	pot.linear_velocity = LevelBase.fast(POT_OUT)
	pot.angular_velocity = 2.0
	pip.do_cheer()

func _is_miss() -> bool:
	if bumped and not gate_opened:
		return _run_time - _bump_t > 1.2
	if sailed:
		return pot.position.y > GROUND_Y - 80
	return super()

func _reset_props() -> void:
	gate.close()
	boat.go_home()
	await super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve36    (fan and lever: sail, click, creak, win)
# godot --headless --path game -- --autotest=fail36     (fan only: the cart sails and bumps, the gate stays shut; add the lever, win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve36":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["fan and lever in", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(15.0)
		checks.append(["whoosh, bump, click, creak: level won", sailed and lever.is_down and gate_opened and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "fan_whirr", "box_whack", "lever_click", "gate_creak", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(fan, FAN_GOAL)
		test_drop(lever, Vector2(300, 600))
		await wait(0.8)
		press_go()
		await wait(0.3)
		checks.append(["one piece in: Go does nothing", state == State.EDIT])
		# a medium level with two needed pieces needs both: hang the lever, see the cart alone first
		checks.append(["the hint points at the lever's spot", hint_spot() == LEVER_GOAL])
		test_drop(lever, LEVER_GOAL)
		await wait(0.6)
		var won := await run_it(15.0)
		checks.append(["with both it wins", won])
		await wait(4.0)
		check_sounds(checks, ["ui_denied", "lever_click", "moss_gulp"])
