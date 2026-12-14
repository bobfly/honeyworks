extends LevelBase
## Level 07 - Windy Sail. The ball never touches the pot: it drops onto the paddle fan,
## the spinning wheel drives the fan, and the wind sails a little leaf boat carrying the
## pot along the shelf until it tips the pot off to Moss. One new piece. No hint hand;
## one quiet sparkle after a while.

const HINT_SPARKLE_AFTER := 20.0

const START_SHELF := [Vector2(60, 400), Vector2(560, 436)]
const BOAT_SHELF := [Vector2(860, 880), Vector2(1500, 880)]
const BALL_START := Vector2(440, 383)
const PIP_AT := Vector2(270, 423)
const PIP_SHOT := Vector2(430, -20)

const FAN_GOAL := Vector2(720, GROUND_Y - 136)
const FAN_TRAY := Vector2(330, 1120)
const SNAP_DISTANCE := 200.0

## The boat's deck centre, at the start and where the wind leaves it (then it tips).
const BOAT_START := Vector2(1010, 821)
const BOAT_END := Vector2(1380, 821)
const POT_ON_BOAT := Vector2(50, -56)
const SAIL_TIME := 2.4

var fan: DraggablePart
var boat: AnimatableBody2D
var sail: Sprite2D
var right_wall: CollisionShape2D
var hint_sparkle: Sprite2D

var _since_progress := 0.0
var _sparkle_tween: Tween
var _boat_tween: Tween
## For the checks.
var sailed := false

func _init() -> void:
	level_number = 7
	tray_rect = Rect2(40, 1060, 560, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(900, 905, 26, GROUND_Y - 905))
	post(Rect2(1440, 905, 26, GROUND_Y - 905))
	shelf(START_SHELF[0], START_SHELF[1])
	shelf(BOAT_SHELF[0], BOAT_SHELF[1])

	fan = add_piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL, SNAP_DISTANCE, false)
	fan.blow_started.connect(_on_blow)
	add_pip(PIP_AT)
	add_moss(Vector2(1665, GROUND_Y + 6))
	add_ball(BALL_START)
	add_pot(BOAT_START + POT_ON_BOAT)
	_add_boat()
	add_child(fan)
	add_catch_area(Vector2(1720, GROUND_Y - 240), Vector2(330, 480))
	fan.add_sparkles_to(self)

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

## The leaf boat: a moving body the pot rides on (deck, two end walls), with its sail.
func _add_boat() -> void:
	boat = AnimatableBody2D.new()
	boat.sync_to_physics = true
	boat.position = BOAT_START
	boat.physics_material_override = material(0.9, 0.0)
	for r: Rect2 in [Rect2(-170, 0, 340, 16), Rect2(-195, -40, 25, 56), Rect2(170, -40, 25, 56)]:
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = r.size
		cs.shape = rect
		cs.position = r.get_center()
		boat.add_child(cs)
		right_wall = cs
	var s := sprite("res://art/boat/sail.svg", 1.3)
	s.position = Vector2(-90, 4) + Vector2(40, -96) * 1.3
	sail = s
	boat.add_child(s)
	var hull := sprite("res://art/boat/hull.svg", 1.4)
	hull.position = Vector2(0, -16 * 1.4)
	boat.add_child(hull)
	add_child(boat)

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	_stop_sparkle()
	sailed = false
	if fan.placed:
		fan.arm(ball)

func _on_reset() -> void:
	fan.disarm()
	_since_progress = 0.0

func _on_piece_placed(_piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()

## Whoosh: the sail puffs out and the boat glides along, then tips the pot off the end.
func _on_blow() -> void:
	if state != State.RUNNING:
		return
	sailed = true
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_boat_tween = t
	t.tween_property(sail, "scale:x", sail.scale.x * 1.18, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(boat, "position", BOAT_END, SAIL_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(pip.nodes["Hat"], "rotation", -0.25, 0.3).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(moss.nodes["Leaf"], "rotation", 0.6, 0.6).set_delay(1.4).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func(): right_wall.set_deferred("disabled", true))
	t.tween_property(boat, "rotation", 0.75, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(sail, "scale:x", sail.scale.x, 0.4)
	t.parallel().tween_property(pip.nodes["Hat"], "rotation", 0.0, 0.5)
	t.tween_property(moss.nodes["Leaf"], "rotation", 0.0, 0.5)

## Once the fan blows, the ball on the grass is no miss: only the pot on the ground is.
func _is_miss() -> bool:
	if sailed:
		return pot.position.y > GROUND_Y - 80
	return super()

func _reset_props() -> void:
	if _boat_tween:
		_boat_tween.kill()
	var t := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(boat, "position", BOAT_START, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(boat, "rotation", 0.0, 0.9)
	right_wall.set_deferred("disabled", false)
	await super()

# ---------- quiet sparkle hint ----------

func _level_process(delta: float) -> void:
	if HINT_SPARKLE_AFTER <= 0.0 or state != State.EDIT or held != null or all_placed():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

func _blink_sparkle() -> void:
	_stop_sparkle()
	hint_sparkle.position = fan.goal_pos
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
	return [[fan, FAN_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve7   (sloppy drop snaps; the wind sails the pot to Moss)
# godot --headless --path game -- --autotest=fail7    (no fan: the boat never moves; reset; then add it and win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint hand, no outline at the start", fan.target.glow == 0.0 and hint_sparkle.modulate.a == 0.0])
	if mode == "solve7":
		press_go()
		checks.append(["Go does nothing with no fan", state == State.EDIT])
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the fan's spot after %d s" % HINT_SPARKLE_AFTER,
			hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == FAN_GOAL])
		test_drop(fan, Vector2(1300, 500))
		await wait(0.7)
		checks.append(["far drop slides back to the tray", not fan.placed and fan.position.distance_to(FAN_TRAY) < 2.0])
		test_drop(fan, FAN_GOAL + Vector2(-100, 70))
		await wait(0.6)
		checks.append(["sloppy drop snaps onto its spot", fan.placed and fan.position.distance_to(FAN_GOAL) < 1.0])
		checks.append(["Go lights up", go_button.enabled])
		press_go()
	else:
		start_run()
	var waited := await wait_for_run(16.0)
	var won := state == State.WON
	if mode == "solve7":
		checks.append(["the fan blew and the boat sailed", sailed])
		checks.append(["the ball never touched the pot", not _pot_touched])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["the big button shows (arrow on, or play again on the last level)", again_button.visible and again_button.icon == expected_again_icon()])
		check_sounds(checks, ["ui_denied", "hint_twinkle", "piece_pick", "piece_back", "piece_snap", "ui_go",
			"pip_aim", "pip_strike", "fan_clack", "fan_whirr", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["level not won, boat never moved", not won and not sailed])
		await wait(3.6)
		checks.append(["ball and pot glide back by themselves", state == State.EDIT
			and ball.position.distance_to(BALL_START) < 2.0 and pot.position.distance_to(pot_start) < 2.0])
		test_drop(fan, FAN_GOAL + Vector2(60, -70))
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["then adding the fan wins", state == State.WON])
		await wait(2.2)
		check_sounds(checks, ["jingle_fail", "moss_hmm", "fan_whirr", "moss_gulp"])
		# a second run after the reset: the boat came back to the start
