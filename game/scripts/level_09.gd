extends LevelBase
## Level 09 - Breezy Bounce. Two different pieces the child already knows: Pip's tail
## springboard throws the ball high over a tall hedge onto the paddle fan, and the
## wind sails the leaf boat with the pot to Moss. Each piece has its own spot; a piece
## on the wrong spot slides back. A bird pops out of the hedge as the ball flies over.

const HINT_SPARKLE_AFTER := 20.0

const PIP_SHELF := [Vector2(60, 430), Vector2(440, 460)]
const BALL_START := Vector2(350, 414)
const PIP_AT := Vector2(190, 445)
const PIP_SHOT := Vector2(330, -10)

const SPRING_GOAL := Vector2(560, GROUND_Y - 85)
const SPRING_TRAY := Vector2(200, 1124)
const LAUNCH_APEX := Vector2(830, 380)
const FAN_GOAL := Vector2(1090, GROUND_Y - 136)
const FAN_TRAY := Vector2(450, 1120)
const SNAP_DISTANCE := 190.0

const HEDGE_AT := Vector2(860, GROUND_Y)     # bottom middle of the hedge
const HEDGE_SIZE := Vector2(200, 400)
const BOAT_SHELF := [Vector2(1220, 880), Vector2(1700, 880)]
const BOAT_START := Vector2(1390, 821)
const BOAT_END := Vector2(1478, 821)

var spring: DraggablePart
var fan: DraggablePart
var boat: LeafBoat
var bird: Sprite2D
var hint_sparkle: Sprite2D
var _since_progress := 0.0
var _sparkle_tween: Tween
var _bird_done := false
## For the checks.
var bounced := false
var sailed := false

func _init() -> void:
	level_number = 9
	tray_rect = Rect2(40, 1060, 560, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 455, 26, GROUND_Y - 455))
	post(Rect2(1260, 905, 26, GROUND_Y - 905))
	post(Rect2(1600, 905, 26, GROUND_Y - 905))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(BOAT_SHELF[0], BOAT_SHELF[1])

	# the hedge: solid, so a ball rolling along the grass stops against it
	bird = sprite("res://art/hedge/bird.svg", 1.0)
	bird.position = HEDGE_AT + Vector2(30, -HEDGE_SIZE.y + 60)
	add_child(bird)
	var hedge := sprite("res://art/hedge/hedge.svg", 1.0)
	hedge.position = HEDGE_AT + Vector2(0, -210)
	add_child(hedge)
	var h := HEDGE_SIZE
	static_poly(PackedVector2Array([HEDGE_AT + Vector2(-h.x / 2, 0), HEDGE_AT + Vector2(-h.x / 2 + 20, -h.y + 40),
		HEDGE_AT + Vector2(0, -h.y), HEDGE_AT + Vector2(h.x / 2 - 20, -h.y + 40), HEDGE_AT + Vector2(h.x / 2, 0)]), Color(0, 0, 0, 0))

	spring = add_piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL, SNAP_DISTANCE, false)
	spring.boinged.connect(_on_boing)
	fan = add_piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL, SNAP_DISTANCE, false)
	fan.blow_started.connect(_on_blow)
	add_pip(PIP_AT)
	add_moss(Vector2(1770, GROUND_Y + 6))
	add_ball(BALL_START)
	add_pot(BOAT_START + LeafBoat.POT_ON_BOAT)
	boat = LeafBoat.new()
	boat.setup(self, BOAT_START, BOAT_END, Vector2(1770, GROUND_Y - 280))
	add_child(boat)
	move_child(boat, moss.get_index())   # behind Moss, so the tipped boat doesn't cover him
	add_child(spring)
	add_child(fan)
	add_catch_area(Vector2(1790, GROUND_Y - 240), Vector2(300, 480))
	spring.add_sparkles_to(self)
	fan.add_sparkles_to(self)

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	_stop_sparkle()
	bounced = false
	sailed = false
	_bird_done = false
	if spring.placed:
		spring.arm(ball, LAUNCH_APEX)
	if fan.placed:
		fan.arm(ball)

func _on_reset() -> void:
	spring.disarm()
	fan.disarm()
	_since_progress = 0.0

func _on_piece_placed(_piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()

## BOING off Pip's tail: he feels it up on his shelf (eep!).
func _on_boing() -> void:
	bounced = true
	squash_ball(Vector2(1.25, 0.72))
	pip.do_boing()

func _on_blow() -> void:
	if state != State.RUNNING:
		return
	sailed = true
	boat.sail([pip.nodes["Hat"], moss.nodes["Leaf"]])

## The ball flies over the hedge: rustle, and the bird pops up to look.
func _bird_pop() -> void:
	_bird_done = true
	Audio.play("hedge_rustle")
	var home := bird.position
	var t := create_tween()
	t.tween_property(bird, "position", home + Vector2(0, -110), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(Audio.play.bind("bird_peep"))
	t.tween_property(bird, "rotation", -0.3, 0.2).set_trans(Tween.TRANS_SINE)
	t.tween_property(bird, "rotation", 0.2, 0.3).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.5)
	t.tween_property(bird, "rotation", 0.0, 0.15)
	t.tween_property(bird, "position", home, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

func _is_miss() -> bool:
	if sailed:
		return pot.position.y > GROUND_Y - 80
	return super()

func _reset_props() -> void:
	boat.go_home()
	await super()

# ---------- quiet sparkle hint ----------

func _level_process(delta: float) -> void:
	if state == State.RUNNING and not _bird_done and bounced and absf(ball.position.x - HEDGE_AT.x) < 80.0:
		_bird_pop()
	if HINT_SPARKLE_AFTER <= 0.0 or state != State.EDIT or held != null or all_placed():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

func _blink_sparkle() -> void:
	_stop_sparkle()
	hint_sparkle.position = SPRING_GOAL if not spring.placed else FAN_GOAL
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
	return [[spring, SPRING_GOAL], [fan, FAN_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve9   (wrong spot slides back, sloppy drops snap; expects a win)
# godot --headless --path game -- --autotest=fail9a   (fan only: the ball stops at the hedge; reset)
# godot --headless --path game -- --autotest=fail9b   (springboard only: over the hedge onto the grass; reset)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint hand at the start", hint_sparkle.modulate.a == 0.0])
	if mode == "solve9":
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the springboard's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == SPRING_GOAL])
		test_drop(fan, SPRING_GOAL)
		await wait(0.7)
		checks.append(["fan dropped on the springboard's spot slides back", not fan.placed and fan.position.distance_to(FAN_TRAY) < 2.0])
		test_drop(spring, SPRING_GOAL + Vector2(-90, -60))
		await wait(0.6)
		checks.append(["sloppy springboard drop snaps in", spring.placed and spring.position.distance_to(SPRING_GOAL) < 1.0])
		press_go()
		checks.append(["Go waits for the fan", state == State.EDIT])
		test_drop(fan, FAN_GOAL + Vector2(80, -60))
		await wait(0.6)
		checks.append(["sloppy fan drop snaps in", fan.placed and fan.position.distance_to(FAN_GOAL) < 1.0])
		press_go()
	elif mode == "fail9a":
		test_drop(fan, FAN_GOAL)
		await wait(0.6)
		start_run()
	else:
		test_drop(spring, SPRING_GOAL)
		await wait(0.6)
		start_run()
	var waited := await wait_for_run(16.0)
	var won := state == State.WON
	if mode == "solve9":
		checks.append(["boing, over the hedge, the fan blew", bounced and _bird_done and sailed])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["the big button shows (arrow on, or play again on the last level)", again_button.visible and again_button.icon == expected_again_icon()])
		check_sounds(checks, ["hint_twinkle", "piece_back", "piece_snap", "ui_denied", "ui_go", "pip_strike", "tail_boing",
			"hedge_rustle", "bird_peep", "fan_clack", "fan_whirr", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["not won, the boat never sailed", not won and not sailed])
		if mode == "fail9a":
			checks.append(["the ball stopped at the hedge", ball.position.x < HEDGE_AT.x and not bounced])
		else:
			checks.append(["the ball bounced over the hedge", bounced and _bird_done])
		await wait(3.6)
		checks.append(["ball and pot glide back by themselves", state == State.EDIT
			and ball.position.distance_to(BALL_START) < 2.0 and pot.position.distance_to(pot_start) < 2.0])
		var other := spring if mode == "fail9a" else fan
		test_drop(other, other.goal_pos)
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["then adding the other piece wins", state == State.WON])
		await wait(2.2)
		check_sounds(checks, ["jingle_fail", "moss_hmm", "fan_whirr", "moss_gulp"])
