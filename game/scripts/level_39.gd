extends MediumLevel
## Level 39 - Double Turn. Both pieces come out of the toolbox facing the wrong way:
## the pipe (its back to the ball) and the paddle fan (blowing away from the cart).
## Tap each round. Pip's ball rolls right into the pipe, pops out going left along the
## low shelf, drops on the fan, and the wind sails the cart with the honey to Moss.

const PIP_SHELF := [Vector2(60, 275), Vector2(1100, 315)]
const BALL_START := Vector2(440, 248)
const PIP_AT := Vector2(270, 283)
const PIP_SHOT := Vector2(500, -20)
const PIPE_GOAL := Vector2(1241, 377)   # high: the cart's sail passes under the low shelf
const LOW_SHELF := [Vector2(830, 545), Vector2(1080, 525)]
const FAN_GOAL := Vector2(640, GROUND_Y - 136)
const BOAT_SHELF := [Vector2(740, 880), Vector2(1420, 880)]
const BOAT_START := Vector2(970, 821)
const BOAT_END := Vector2(1198, 821)
const MOSS_AT := Vector2(1585, GROUND_Y + 6)
const PIPE_TRAY := Vector2(1300, 1120)
const FAN_TRAY := Vector2(1620, 1120)
const BACK_HIT := 70.0

var pipe: DraggablePart
var fan: DraggablePart
var boat: LeafBoat
## For the checks.
var piped := false
var bonked := false
var sailed := false
var sailed_back := false
var _bonk_t := 0.0
var _blow_t := 0.0

func _init() -> void:
	level_number = 39
	tray_rect = Rect2(1120, 1060, 680, 126)   # on the right, clear of the fan's spot
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 300, 26, GROUND_Y - 300))
	post(Rect2(1040, 340, 26, 525 - 340))
	peg(1053, 565, 1053)
	post(Rect2(780, 905, 26, GROUND_Y - 905))
	post(Rect2(1380, 905, 26, GROUND_Y - 905))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(LOW_SHELF[0], LOW_SHELF[1])
	shelf(BOAT_SHELF[0], BOAT_SHELF[1])
	pipe = piece(preload("res://parts/pipe.tscn"), PIPE_TRAY, PIPE_GOAL)
	pipe.turnable = true
	pipe.facing = 1
	pipe.right_facing = -1
	pipe.swallowed.connect(func(): pip.look_at_global(pipe.top_mouth()))
	pipe.popped.connect(_on_popped)
	fan = piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL)
	fan.turnable = true
	fan.facing = -1
	fan.blow_started.connect(_on_blow)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	ball.continuous_cd = RigidBody2D.CCD_MODE_DISABLED
	add_pot(BOAT_START + LeafBoat.POT_ON_BOAT)
	boat = LeafBoat.new()
	boat.setup(self, BOAT_START, BOAT_END, MOSS_AT + Vector2(0, -280))
	add_child(boat)
	boat.add_back_stop()
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x + 50, GROUND_Y - 240), Vector2(330, 480))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	piped = false
	bonked = false
	sailed = false
	sailed_back = false
	if pipe.placed and pipe.facing == pipe.right_facing:
		pipe.arm(ball)
	if fan.placed:
		fan.arm(ball)

func _on_reset() -> void:
	super()
	pipe.disarm()
	fan.disarm()

func _on_popped() -> void:
	piped = true
	pip.clear_look()
	pip.do_boing()
	squash_ball(Vector2(1.2, 0.8))

## Where the ball meets the pipe's round back when it is turned the wrong way.
func _back_point() -> Vector2:
	return PIPE_GOAL + Vector2(-118, -60)

func _medium_process(_delta: float) -> void:
	if state != State.RUNNING or ball.freeze:
		return
	if pipe.placed and pipe.facing != pipe.right_facing and not bonked and ball.position.distance_to(_back_point()) < BACK_HIT:
		_bonk()

func _bonk() -> void:
	bonked = true
	_bonk_t = _run_time
	Audio.play("pipe_bonk")
	squash_ball(Vector2(0.75, 1.2))
	ball.linear_velocity = LevelBase.fast(Vector2(-220, -260))
	ball.angular_velocity = -6.0
	var t := create_tween()
	t.tween_property(pipe.look, "position:x", 10.0, 0.06)
	t.tween_property(pipe.look, "position:x", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	pip.do_boing()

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
	if bonked:
		return _run_time - _bonk_t > 2.4
	if sailed_back:
		return _run_time - _blow_t > 2.2
	if sailed:
		return pot.position.y > GROUND_Y - 80
	return super()

func _reset_props() -> void:
	boat.go_home()
	await super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve39    (both tapped round: through the pipe, onto the fan, sail: win)
# godot --headless --path game -- --autotest=fail39a    (both as they come: bonk off the pipe's back; turn the pipe...)
# godot --headless --path game -- --autotest=fail39b    (... the fan still blows the cart backwards; turn it too, win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["both pieces come out turned the wrong way", pipe.facing != pipe.right_facing and fan.facing != fan.right_facing])
	if mode == "solve39":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["both dropped and tapped round", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(15.0)
		checks.append(["pipe, fan, sail: level won", piped and sailed and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "piece_turn", "ui_go", "pipe_pop", "fan_whirr", "box_whack", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(pipe, PIPE_GOAL)
		test_drop(fan, FAN_GOAL)
		await wait(0.6)
		var won := await run_it(15.0)
		checks.append(["the pipe's back: bonk, not won", bonked and not piped and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the pipe's turn badge", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position.distance_to(PIPE_GOAL) < 260.0])
		test_tap(pipe)
		await wait(0.6)
		won = await run_it(15.0)
		checks.append(["through the pipe, but the fan blows the cart back: not won", piped and sailed_back and not won])
		if mode == "fail39b":
			await check_reset(checks)
			test_tap(fan)
			await wait(0.6)
			press_go()
			await wait_for_run(15.0)
			checks.append(["both turned round, it wins", state == State.WON])
			await wait(4.0)
			check_sounds(checks, ["pipe_bonk", "jingle_fail", "piece_turn", "moss_gulp"])
		else:
			check_sounds(checks, ["pipe_bonk", "jingle_fail", "piece_turn"])
