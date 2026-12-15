extends MediumLevel
## Level 27 - Spare and Turn. Level 11's long chain with two new twists at once: the
## toolbox holds a wooden block that isn't needed (it has a spot under the ramp where it
## does nothing), and the paddle fan comes out facing the wrong way. Pip sends the ball
## down the ramp into the slingshot, which flings it over him onto the fan; facing
## right, the wind sails the cart and the pot to Moss. Facing left it blows the wrong
## way: Pip's hat and Moss's leaf flap, the cart doesn't move.

## Pip's little flat shelf, and the long ramp from it down to the grass on the left.
const PIP_SHELF := [Vector2(820, 720), Vector2(1120, 720)]
const RAMP := [Vector2(330, 1012), Vector2(820, 720)]
## The fan's little ledge, and the boat's shelf over Moss, both high on the right.
const FAN_LEDGE := [Vector2(1180, 480), Vector2(1390, 480)]
const BOAT_SHELF := [Vector2(1390, 480), Vector2(1800, 480)]
const BOAT_START := Vector2(1510, 421)
const BOAT_END := Vector2(1578, 421)
const PIP_AT := Vector2(1030, 728)     # facing left
const BALL_START := Vector2(860, 676)
const PIP_SHOT := Vector2(-300, -10)
const MOSS_AT := Vector2(1790, GROUND_Y + 6)

const SLING_GOAL := Vector2(200, GROUND_Y - 120)
const SLING_TRAY := Vector2(660, 1122)
const FAN_GOAL := Vector2(1255, 344)
const FAN_TRAY := Vector2(300, 1120)
const BLOCK_SPOT := Vector2(700, GROUND_Y - 78)
const BLOCK_TRAY := Vector2(480, 1122)
## Top of the slingshot's fling: high over Pip, coming down on the paddle fan.
const FLING_APEX := Vector2(880, 80)

var sling: DraggablePart
var fan: DraggablePart
var boat: LeafBoat
var block: DraggablePart
var _pip_turn: Tween
## For the checks.
var flung := false
var pip_turned := false
var sailed := false
var blew_back := false
var _blow_t := 0.0

func _init() -> void:
	level_number = 27
	tray_rect = Rect2(40, 1060, 790, 126)
	run_limit = 14.0

func _build_level() -> void:
	post(Rect2(SLING_GOAL.x - 14, GROUND_Y - 34, 28, 34))   # the stake the slingshot stands on
	post(Rect2(870, 740, 26, GROUND_Y - 740))
	post(Rect2(1090, 740, 26, GROUND_Y - 740))
	post(Rect2(1242, 505, 26, GROUND_Y - 505))
	post(Rect2(1430, 505, 26, GROUND_Y - 505))
	post(Rect2(1690, 505, 26, GROUND_Y - 505))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(RAMP[0], RAMP[1])
	shelf(FAN_LEDGE[0], FAN_LEDGE[1])
	shelf(BOAT_SHELF[0], BOAT_SHELF[1])

	fan = piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL)
	fan.turnable = true
	fan.facing = -1
	fan.blow_started.connect(_on_blow)
	fan.drop_velocity = Vector2(-160, 60)   # off the ledge's left end, away from the boat
	sling = piece(preload("res://parts/slingshot.tscn"), SLING_TRAY, SLING_GOAL)
	block = piece(preload("res://parts/block.tscn"), BLOCK_TRAY, BLOCK_SPOT, false)
	needed.reverse()   # the hint shows the slingshot first
	sling.flung.connect(_on_flung)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(BOAT_START + LeafBoat.POT_ON_BOAT)
	boat = LeafBoat.new()
	boat.setup(self, BOAT_START, BOAT_END, MOSS_AT + Vector2(0, -280))
	add_child(boat)
	move_child(boat, moss.get_index())   # behind Moss, so the tipped boat doesn't cover him
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 240), Vector2(420, 480))

## Pip is turned round: his cue meets the ball's right side.
func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	blew_back = false
	flung = false
	pip_turned = false
	sailed = false
	if sling.placed:
		sling.arm(ball, FLING_APEX)
	if fan.placed:
		fan.arm(ball)

func _on_reset() -> void:
	super()
	sling.disarm()
	fan.disarm()
	_turn_pip(false)

## TWANG: the ball flies over Pip's head; he spins round to watch it go, and cheers.
func _on_flung() -> void:
	flung = true
	squash_ball(Vector2(0.75, 1.25))
	await Delay.on(self, 0.35)
	if state == State.RUNNING:
		_turn_pip(true)
		pip.do_cheer()

func _turn_pip(round_: bool) -> void:
	if _pip_turn:
		_pip_turn.kill()
	pip_turned = round_
	var sx := absf(pip.scale.x) * (-1.0 if round_ else 1.0)
	_pip_turn = create_tween()
	_pip_turn.tween_property(pip, "scale:x", sx, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Before the fling the ball is supposed to be down on the grass: a miss is only when
## it got all the way to the left edge (no slingshot there).
func _is_miss() -> bool:
	if sailed:
		return pot.position.y > GROUND_Y - 80
	if blew_back:
		return _run_time - _blow_t > 2.4
	if not flung:
		return ball.position.x < 140.0 and not ball.freeze
	return super()

## Whoosh: the boat sails the pot off its shelf; Moss's leaf flutters.
func _on_blow() -> void:
	if state != State.RUNNING:
		return
	if fan.facing < 0:
		# blowing the wrong way: only Pip's hat and Moss's leaf flap; the cart stays
		blew_back = true
		_blow_t = _run_time
		var t := create_tween()
		for n: Node2D in [pip.nodes["Hat"], moss.nodes["Leaf"]]:
			t.parallel().tween_property(n, "rotation", 0.35, 0.3).set_trans(Tween.TRANS_SINE)
		t.tween_interval(1.4)
		for n: Node2D in [pip.nodes["Hat"], moss.nodes["Leaf"]]:
			t.parallel().tween_property(n, "rotation", 0.0, 0.4)
		return
	sailed = true
	boat.sail([moss.nodes["Leaf"]])

func _reset_props() -> void:
	boat.go_home()
	await super()


# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve27   (slingshot, fan turned round, spare left in the tray: win)
# godot --headless --path game -- --autotest=fail27a   (fan left facing left: blows the wrong way; reset; turn it, win)
# godot --headless --path game -- --autotest=fail27b   (the spare block and the fan only: rolls off to the left; then the slingshot wins)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve27":
		await check_quiet_sparkle(checks)
		checks.append(["the sparkle starts at the slingshot", hint_sparkle.position == SLING_GOAL])
		await place_all_right()
		checks.append(["slingshot and fan in, fan turned round, block still in the tray", sling.placed and fan.placed
			and fan.facing == 1 and not block.placed and go_button.enabled])
		press_go()
		await wait_for_run(16.0)
		checks.append(["fling, wind, sail: level won", flung and sailed and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "piece_turn", "ui_go", "sling_twang", "fan_whirr", "moss_catch", "moss_gulp", "jingle_win"])
	elif mode == "fail27a":
		test_drop(sling, SLING_GOAL)
		test_drop(fan, FAN_GOAL)
		test_drop(block, BLOCK_SPOT + Vector2(20, -30))
		await wait(0.6)
		checks.append(["all three in, Go lights up", sling.placed and fan.placed and block.placed and go_button.enabled])
		var won := await run_it(16.0)
		checks.append(["the fan blows the wrong way: not won", flung and blew_back and not sailed and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the fan's turn badge", hint_sparkle.modulate.a > 0.2
			and hint_sparkle.position.distance_to(fan.global_position + fan.turn_badge_at()) < 1.0])
		test_tap(fan)
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["turned round, it wins (the spare block didn't matter)", sailed and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["sling_twang", "jingle_fail", "piece_turn", "moss_gulp"])
	else:
		test_drop(fan, FAN_GOAL, 1)
		test_drop(block, BLOCK_SPOT)
		await wait(0.6)
		checks.append(["fan and block in: Go lights up (two pieces)", go_button.enabled])
		var won := await run_it(16.0)
		checks.append(["no slingshot: not won", not flung and not won])
		await check_reset(checks)
		test_drop(block, Vector2(480, 1122))
		await wait(0.6)
		checks.append(["the block goes back to the tray, Go goes off", not block.placed and not go_button.enabled])
		test_drop(sling, SLING_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["then the slingshot wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "piece_back", "moss_gulp"])
