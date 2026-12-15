extends HardLevel
## Level 59 - Almost There. Four pieces and a spare plank, and the belt comes out of the
## toolbox pointing the wrong way. Pip, facing left, sends the ball into the pipe; it
## pops out going right onto the belt (tapped to point right), which carries it off the
## end onto the springboard: BOING, up and over onto the paddle fan, whirr, and the wind
## sails the cart and the honey to Moss. The plank isn't needed (its faint spot is on
## the grass). No springboard: the ball flies off the belt onto the grass, a miss.

const PIP_SHELF := [Vector2(420, 420), Vector2(700, 420)]
const BALL_START := Vector2(520, 376)
const PIP_AT := Vector2(620, 428)     # facing left
const PIP_SHOT := Vector2(-330, -10)
const LOW_SHELF := [Vector2(440, 710), Vector2(570, 710)]
const BELT_GOAL := Vector2(740, 731)
const PIPE_GOAL := Vector2(279, 482)
const PIPE_EXIT := 594.0
const SPRING_GOAL := Vector2(1080, GROUND_Y - 85)
const BALL_APEX := Vector2(1200, 520)
const FAN_GOAL := Vector2(1330, GROUND_Y - 136)
const BOAT_SHELF := [Vector2(1480, 880), Vector2(1870, 880)]
const BOAT_START := Vector2(1580, 821)
const BOAT_END := Vector2(1648, 821)
const MOSS_AT := Vector2(1800, GROUND_Y + 6)
const PLANK_SPOT := Vector2(250, GROUND_Y - 14)
const PIPE_TRAY := Vector2(130, 1120)
const BELT_TRAY := Vector2(340, 1122)
const SPRING_TRAY := Vector2(560, 1124)
const FAN_TRAY := Vector2(720, 1120)
const PLANK_TRAY := Vector2(880, 1122)

var pipe: DraggablePart
var belt: DraggablePart
var spring: DraggablePart
var fan: DraggablePart
var plank: DraggablePart
var boat: LeafBoat
var _still := 0.0
## For the checks.
var piped := false
var carried := false
var boinged := false
var sailed := false

func _init() -> void:
	level_number = 59
	tray_rect = Rect2(40, 1060, 960, 126)
	run_limit = 15.0

func _build_level() -> void:
	post(Rect2(450, 445, 26, 710 - 445))
	post(Rect2(670, 445, 26, 710 - 445))
	post(Rect2(480, 735, 26, GROUND_Y - 735))
	post(Rect2(727, 771, 26, GROUND_Y - 771))
	post(Rect2(1520, 905, 26, GROUND_Y - 905))
	post(Rect2(1760, 905, 26, GROUND_Y - 905))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(LOW_SHELF[0], LOW_SHELF[1])
	shelf(BOAT_SHELF[0], BOAT_SHELF[1])
	pipe = piece(preload("res://parts/pipe.tscn"), PIPE_TRAY, PIPE_GOAL)
	pipe.exit_speed = PIPE_EXIT
	pipe.swallowed.connect(func(): pip.look_at_global(pipe.top_mouth()))
	pipe.popped.connect(func(): piped = true; pip.clear_look(); pip.do_boing(); squash_ball(Vector2(1.2, 0.8)))
	belt = piece(preload("res://parts/belt.tscn"), BELT_TRAY, BELT_GOAL)
	belt.turnable = true
	belt.facing = -1
	belt.right_facing = 1
	belt.carried.connect(func(): carried = true)
	spring = piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL)
	spring.boinged.connect(_on_boing)
	fan = piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL)
	fan.blow_started.connect(_on_blow)
	plank = piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_SPOT, false)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(BOAT_START + LeafBoat.POT_ON_BOAT)
	boat = LeafBoat.new()
	boat.setup(self, BOAT_START, BOAT_END, MOSS_AT + Vector2(0, -280))
	add_child(boat)
	move_child(boat, moss.get_index())
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x + 30, GROUND_Y - 240), Vector2(260, 480))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	piped = false
	carried = false
	boinged = false
	sailed = false
	_still = 0.0
	if pipe.placed:
		pipe.arm(ball)
	if belt.placed:
		belt.arm(ball)
	if spring.placed:
		spring.arm(ball, BALL_APEX)
	if fan.placed:
		fan.arm(ball)

func _on_reset() -> void:
	super()
	pipe.disarm()
	belt.disarm()
	spring.disarm()
	fan.disarm()

func _on_boing() -> void:
	boinged = true
	squash_ball(Vector2(1.25, 0.72))
	pip.do_boing()

func _on_blow() -> void:
	if state != State.RUNNING:
		return
	sailed = true
	boat.sail([pip.nodes["Hat"], moss.nodes["Leaf"]])

func _medium_process(delta: float) -> void:
	if state == State.RUNNING and not sailed and _run_time > 1.5 and not ball.freeze \
			and ball.linear_velocity.length() < 40.0:
		_still += delta
	else:
		_still = 0.0

func _is_miss() -> bool:
	if sailed:
		return pot.position.y > GROUND_Y - 80
	if not boinged and ball.position.x > 1180.0 and ball.position.y > 800.0:
		return true   # off the belt and down on the grass without the springboard
	return _still > 1.2 or super()

func _reset_props() -> void:
	boat.go_home()
	await super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve59    (pipe, belt tapped round, springboard, fan; plank left over: win)
# godot --headless --path game -- --autotest=fail59     (all four in but the belt still points left: miss; tap it; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["the belt comes out pointing left", belt.facing == -1])
	if mode == "solve59":
		await check_quiet_sparkle(checks)
		for p: DraggablePart in [pipe, belt, spring, fan]:
			test_drop(p, p.goal_pos)
		await wait(0.5)
		test_tap(belt)
		await wait(0.6)
		checks.append(["four in, belt pointing right, plank left over", all_right() and not plank.placed and go_button.enabled])
		press_go()
		await wait_for_run(17.0)
		checks.append(["pipe, belt, BOING, whirr, sail: won", piped and carried and boinged and sailed and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "piece_turn", "ui_go", "pipe_pop", "belt_whirr", "tail_boing", "fan_whirr", "box_whack", "moss_gulp", "jingle_win"])
	else:
		for p: DraggablePart in [pipe, belt, spring, fan, plank]:
			test_drop(p, p.goal_pos)
		await wait(0.6)
		var won := await run_it(17.0)
		checks.append(["belt pointing left: the ball goes back, not won", piped and not boinged and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the belt's turn badge", hint_sparkle.modulate.a > 0.2
			and hint_sparkle.position.distance_to(belt.global_position + belt.turn_badge_at()) < 1.0])
		test_tap(belt)
		await wait(0.6)
		press_go()
		await wait_for_run(17.0)
		checks.append(["belt turned round: it wins (the plank just lies there)", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "piece_turn", "moss_gulp"])
