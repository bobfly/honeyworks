extends LevelBase
## Level 11 - Slingshot Sail. "Wrong way first" (levels 05-06) and "move the pot
## without touching it" (level 07) in one longer chain: Pip, turned round, sends the
## ball down the ramp to the LEFT into the slingshot, which flings it in a huge arc over
## him onto the paddle fan high on the right; the wind sails the leaf boat with the pot
## off its shelf to Moss. No hint hand; one quiet sparkle after a while.

const HINT_SPARKLE_AFTER := 20.0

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
const SNAP_DISTANCE := 180.0
## Top of the slingshot's fling: high over Pip, coming down on the paddle fan.
const FLING_APEX := Vector2(880, 80)

var sling: DraggablePart
var fan: DraggablePart
var boat: LeafBoat
var hint_sparkle: Sprite2D

var _since_progress := 0.0
var _sparkle_tween: Tween
var _pip_turn: Tween
## For the checks.
var flung := false
var pip_turned := false
var sailed := false

func _init() -> void:
	level_number = 11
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

	fan = add_piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL, SNAP_DISTANCE, false)
	fan.blow_started.connect(_on_blow)
	fan.drop_velocity = Vector2(-160, 60)   # off the ledge's left end, away from the boat
	sling = add_piece(preload("res://parts/slingshot.tscn"), SLING_TRAY, SLING_GOAL, SNAP_DISTANCE, false)
	sling.flung.connect(_on_flung)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(BOAT_START + LeafBoat.POT_ON_BOAT)
	boat = LeafBoat.new()
	boat.setup(self, BOAT_START, BOAT_END, MOSS_AT + Vector2(0, -280))
	add_child(boat)
	move_child(boat, moss.get_index())   # behind Moss, so the tipped boat doesn't cover him
	add_child(fan)
	add_child(sling)
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 240), Vector2(420, 480))
	fan.add_sparkles_to(self)
	sling.add_sparkles_to(self)

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

## Pip is turned round: his cue meets the ball's right side.
func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	_stop_sparkle()
	flung = false
	pip_turned = false
	sailed = false
	if sling.placed:
		sling.arm(ball, FLING_APEX)
	if fan.placed:
		fan.arm(ball)

func _on_reset() -> void:
	sling.disarm()
	fan.disarm()
	_since_progress = 0.0
	_turn_pip(false)

func _on_piece_placed(_piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()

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
	if not flung:
		return ball.position.x < 140.0 and not ball.freeze
	return super()

## Whoosh: the boat sails the pot off its shelf; Moss's leaf flutters.
func _on_blow() -> void:
	if state != State.RUNNING:
		return
	sailed = true
	boat.sail([moss.nodes["Leaf"]])

func _reset_props() -> void:
	boat.go_home()
	await super()

# ---------- quiet sparkle hint ----------

func _level_process(delta: float) -> void:
	if HINT_SPARKLE_AFTER <= 0.0 or state != State.EDIT or held != null or all_placed():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

## One soft blink where the first missing piece belongs (slingshot first).
func _blink_sparkle() -> void:
	var missing: DraggablePart = sling if not sling.placed else fan
	_stop_sparkle()
	hint_sparkle.position = missing.goal_pos
	hint_sparkle.scale = Vector2.ONE * 0.5
	hint_sparkle.rotation = 0.0
	Audio.play("hint_twinkle")
	var t := create_tween().set_parallel()
	_sparkle_tween = t
	t.tween_property(hint_sparkle, "modulate:a", 0.7, 0.5).set_trans(Tween.TRANS_SINE)
	t.tween_property(hint_sparkle, "scale", Vector2.ONE * 0.8, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(hint_sparkle, "rotation", 0.6, 1.4)
	t.chain().tween_property(hint_sparkle, "modulate:a", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(hint_sparkle, "scale", Vector2.ONE * 0.6, 0.9)

func _stop_sparkle() -> void:
	if _sparkle_tween:
		_sparkle_tween.kill()
		_sparkle_tween = null
	hint_sparkle.modulate.a = 0.0

func soak_pieces() -> Array:
	return [[sling, SLING_GOAL], [fan, FAN_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve11   (wrong spot slides back, sloppy drops snap; expects a win)
# godot --headless --path game -- --autotest=fail11a   (fan only: the ball rolls into the corner; reset; then add the slingshot)
# godot --headless --path game -- --autotest=fail11b   (slingshot only: flung, lands on the ledge and rolls off; reset)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint hand at the start", hint_sparkle.modulate.a == 0.0])
	if mode == "solve11":
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the slingshot's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == SLING_GOAL])
		test_drop(fan, SLING_GOAL)
		await wait(0.7)
		checks.append(["fan dropped on the slingshot's stake slides back", not fan.placed])
		test_drop(sling, SLING_GOAL + Vector2(80, -60))
		await wait(0.6)
		checks.append(["sloppy slingshot drop snaps onto the stake", sling.placed and sling.position.distance_to(SLING_GOAL) < 1.0])
		test_drop(fan, FAN_GOAL + Vector2(-70, 80))
		await wait(0.6)
		checks.append(["sloppy fan drop snaps onto the ledge", fan.placed and fan.position.distance_to(FAN_GOAL) < 1.0])
		press_go()
	elif mode == "fail11a":
		test_drop(fan, FAN_GOAL)
		await wait(0.6)
		start_run()
	else:
		test_drop(sling, SLING_GOAL)
		await wait(0.6)
		start_run()
	var waited := await wait_for_run(18.0)
	var won := state == State.WON
	if mode == "solve11":
		checks.append(["flung over Pip (he turned round), the fan blew", flung and pip_turned and sailed])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["the big button shows (arrow on, or play again on the last level)", again_button.visible and again_button.icon == expected_again_icon()])
		check_sounds(checks, ["hint_twinkle", "piece_back", "piece_snap", "ui_go", "pip_strike", "sling_stretch", "sling_twang",
			"fan_clack", "fan_whirr", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["not won, the boat never sailed", not won and not sailed])
		checks.append(["flung only with the slingshot", flung == (mode == "fail11b")])
		await wait(3.6)
		checks.append(["ball and pot glide back, Pip faces left again", state == State.EDIT and not pip_turned
			and ball.position.distance_to(BALL_START) < 2.0 and pot.position.distance_to(pot_start) < 2.0])
		var other := sling if mode == "fail11a" else fan
		test_drop(other, other.goal_pos)
		await wait(0.6)
		press_go()
		await wait_for_run(18.0)
		checks.append(["then adding the other piece wins", state == State.WON])
		await wait(2.2)
		check_sounds(checks, ["jingle_fail", "moss_hmm", "fan_whirr", "moss_gulp"])
