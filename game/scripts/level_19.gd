extends LevelBase
## Level 19 - Up and Over. Two machines one after the other, three known pieces. Pip,
## facing left, sends the ball down the ramp into the slingshot; TWANG, up and over
## him onto the paddle fan on its high ledge; the wind sails the cart with the pot
## along the high shelf, BONK on the stopper, and the pot flies on... into the bucket
## hanging from the pulley. The honey is heavy: the bucket sinks, the wheel squeaks
## round, and it lowers the pot gently down to Moss on the grass.
## (Changed while building: the lift lowers the honey instead of raising it, so the
## fan and the cart can sit together up high.)

const HINT_SPARKLE_AFTER := 20.0

const PIP_SHELF := [Vector2(560, 800), Vector2(840, 800)]
const RAMP := [Vector2(270, 1012), Vector2(560, 800)]
const PIP_AT := Vector2(740, 808)      # facing left
const BALL_START := Vector2(600, 756)
const PIP_SHOT := Vector2(-300, -10)
const FAN_LEDGE := [Vector2(790, 480), Vector2(1000, 480)]
const CART_SHELF := [Vector2(1000, 480), Vector2(1410, 480)]
const CART_START := Vector2(1120, 421)
const CART_END := Vector2(1188, 421)
const MOSS_AT := Vector2(1730, GROUND_Y + 6)
const POST_X := 1840.0

const SLING_GOAL := Vector2(200, GROUND_Y - 120)
const SLING_TRAY := Vector2(150, 1122)
const FAN_GOAL := Vector2(865, 344)
const FAN_TRAY := Vector2(330, 1120)
const BUCKET_TRAY := Vector2(520, 1120)
const SNAP_DISTANCE := 180.0
const FLING_APEX := Vector2(640, 80)

const PULLEY_AT := Vector2(1600, 190)   # clear of the corner buttons
const HOOK_X := PULLEY_AT.x - 80.0
const HIGH_Y := 430.0
const LOW_Y := 720.0
const BUCKET_GOAL := Vector2(HOOK_X, HIGH_Y)
const POT_IN_BUCKET := Vector2(0, -40)
const LOWER_TIME := 2.2
## The rope's other end: tied round a peg on the post.
const ROPE_TIE := Vector2(POST_X + 4.0, 400.0)

var sling: DraggablePart
var fan: DraggablePart
var bucket: DraggablePart
var cart: LeafBoat
var pulley: Node2D
var hook: Sprite2D
var rope: Line2D
var hint_sparkle: Sprite2D
var _since_progress := 0.0
var _sparkle_tween: Tween
var _pip_turn: Tween
var _lower: Tween
var _pot_in := false
## For the checks.
var flung := false
var sailed := false
var lowered := false

func _init() -> void:
	level_number = 19
	tray_rect = Rect2(40, 1060, 600, 126)
	run_limit = 16.0

func _build_level() -> void:
	post(Rect2(SLING_GOAL.x - 14, GROUND_Y - 34, 28, 34))
	post(Rect2(600, 820, 26, GROUND_Y - 820))
	post(Rect2(810, 820, 26, GROUND_Y - 820))
	post(Rect2(850, 505, 26, 820 - 505 - 40))
	post(Rect2(1050, 505, 26, GROUND_Y - 505))
	post(Rect2(1360, 505, 26, GROUND_Y - 505))
	post(Rect2(POST_X, PULLEY_AT.y - 20, 26, GROUND_Y - PULLEY_AT.y + 20))
	peg(POST_X + 13, PULLEY_AT.y, PULLEY_AT.x)
	peg(POST_X + 13, ROPE_TIE.y, ROPE_TIE.x - 40)
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(RAMP[0], RAMP[1])
	shelf(FAN_LEDGE[0], FAN_LEDGE[1])
	shelf(CART_SHELF[0], CART_SHELF[1])

	rope = Line2D.new()
	rope.width = 7.0
	rope.default_color = Color("c0493a")
	rope.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(rope)
	hook = sprite("res://art/pulley/hook.svg", 0.5)
	hook.flip_v = true
	add_child(hook)
	pulley = Node2D.new()
	pulley.set_script(preload("res://scripts/pulley.gd"))
	pulley.position = PULLEY_AT

	fan = add_piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL, SNAP_DISTANCE, false)
	fan.blow_started.connect(_on_blow)
	fan.drop_velocity = Vector2(-160, 60)   # off the ledge's left end, away from the cart
	sling = add_piece(preload("res://parts/slingshot.tscn"), SLING_TRAY, SLING_GOAL, SNAP_DISTANCE, false)
	sling.flung.connect(_on_flung)
	bucket = add_piece(preload("res://parts/bucket.tscn"), BUCKET_TRAY, BUCKET_GOAL, SNAP_DISTANCE, false)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(CART_START + LeafBoat.POT_ON_BOAT)
	cart = LeafBoat.new()
	cart.setup(self, CART_START, CART_END, BUCKET_GOAL + POT_IN_BUCKET)
	add_child(cart)
	add_child(pulley)
	add_child(fan)
	add_child(sling)
	add_child(bucket)
	move_child(hook, -1)
	fan.add_sparkles_to(self)
	sling.add_sparkles_to(self)
	bucket.add_sparkles_to(self)
	_draw_rope()

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

## The rope: from the hook up to the wheel, over its top, down to the peg on the post.
func _draw_rope() -> void:
	hook.position = (bucket.position if bucket.placed and held != bucket else BUCKET_GOAL) + Vector2(0, -60)
	var pts := PackedVector2Array([hook.position + Vector2(0, -26)])
	for i in 9:
		var a := PI + PI * float(i) / 8.0
		pts.append(PULLEY_AT + Vector2(cos(a), sin(a)) * (pulley.RADIUS - 6.0))
	pts.append(ROPE_TIE)
	rope.points = pts

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	_stop_sparkle()
	flung = false
	sailed = false
	lowered = false
	_pot_in = false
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

## TWANG: up and over Pip's head; he spins round to watch it go, and cheers.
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
	var sx := absf(pip.scale.x) * (-1.0 if round_ else 1.0)
	_pip_turn = create_tween()
	_pip_turn.tween_property(pip, "scale:x", sx, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Whoosh: the cart sails along the high shelf; Moss's leaf flutters.
func _on_blow() -> void:
	if state != State.RUNNING:
		return
	sailed = true
	cart.sail([moss.nodes["Leaf"]])
	moss.look_at_global(BUCKET_GOAL)

func _physics_process(delta: float) -> void:
	super(delta)
	_draw_rope()
	if state == State.RUNNING and sailed and bucket.placed and not _pot_in and not pot.freeze \
			and pot.linear_velocity.y > 0.0 and pot.position.distance_to(bucket.position + POT_IN_BUCKET) < 70.0:
		_pot_in = true
		_catch_pot()
	if _pot_in and pot.freeze and state == State.RUNNING:
		pot.position = bucket.position + POT_IN_BUCKET

## Plop: the pot lands in the bucket. It's heavy, so down it goes, slowly, to Moss.
func _catch_pot() -> void:
	pot.set_deferred("freeze", true)
	pot.rotation = 0.0
	Audio.play("pot_clink")
	var t := create_tween()
	t.tween_property(bucket, "scale", Vector2(1.06, 0.92), 0.08)
	t.tween_property(bucket, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await t.finished
	if state != State.RUNNING:
		return
	lowered = true
	Audio.play("rope_creak")
	Audio.play("wheel_squeak")
	_lower = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_lower.tween_method(_lower_step, 0.0, 1.0, LOWER_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _lower.finished
	if state != State.RUNNING:
		return
	moss.clear_look()
	_on_catch(pot)   # the honey is down at Moss's paws: he takes it

func _lower_step(v: float) -> void:
	bucket.position.y = lerpf(HIGH_Y, LOW_Y, v)
	pulley.turn_to((LOW_Y - HIGH_Y) * v / pulley.RADIUS)

func _is_miss() -> bool:
	if lowered:
		return false
	if sailed:
		return pot.position.y > GROUND_Y - 80
	if not flung:
		return ball.position.x < 140.0 and not ball.freeze
	return super()

func _reset_props() -> void:
	if _lower:
		_lower.kill()
	moss.clear_look()
	cart.go_home()
	_pot_in = false
	pulley.turn_to(0.0)
	if bucket.placed:
		create_tween().tween_property(bucket, "position:y", HIGH_Y, 0.9).set_trans(Tween.TRANS_SINE)
	await super()

# ---------- quiet sparkle hint ----------

func _level_process(delta: float) -> void:
	if HINT_SPARKLE_AFTER <= 0.0 or state != State.EDIT or held != null or all_placed():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

## One soft blink where the first missing piece belongs (slingshot, then fan, then bucket).
func _blink_sparkle() -> void:
	var missing: DraggablePart = sling if not sling.placed else (fan if not fan.placed else bucket)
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
	return [[sling, SLING_GOAL], [fan, FAN_GOAL], [bucket, BUCKET_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve19   (wrong spots slide back, sloppy drops snap; expects a win)
# godot --headless --path game -- --autotest=fail19a   (no slingshot: the ball rolls into the corner)
# godot --headless --path game -- --autotest=fail19b   (no fan: flung onto the empty ledge, the cart stays)
# godot --headless --path game -- --autotest=fail19c   (no bucket: the pot flies past the empty hook onto the grass)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint at the start", hint_sparkle.modulate.a == 0.0])
	var missing: DraggablePart = null
	if mode == "solve19":
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the slingshot's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == SLING_GOAL])
		test_drop(bucket, FAN_GOAL)
		await wait(0.7)
		checks.append(["a bucket on the fan's ledge slides back", not bucket.placed])
		test_drop(sling, SLING_GOAL + Vector2(80, -60))
		test_drop(fan, FAN_GOAL + Vector2(-70, 80))
		test_drop(bucket, BUCKET_GOAL + Vector2(-60, 70))
		await wait(0.6)
		checks.append(["sloppy drops of all three snap in", sling.placed and fan.placed and bucket.placed])
		press_go()
	else:
		missing = {"fail19a": sling, "fail19b": fan, "fail19c": bucket}[mode]
		for p: Array in soak_pieces():
			if p[0] != missing:
				test_drop(p[0], p[1])
		await wait(0.6)
		start_run()
	var waited := await wait_for_run(20.0)
	var won := state == State.WON
	if mode == "solve19":
		checks.append(["flung, the cart sailed, the bucket lowered the honey", flung and sailed and lowered])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["the big button shows (arrow on, or play again on the last level)", again_button.visible and again_button.icon == expected_again_icon()])
		check_sounds(checks, ["hint_twinkle", "piece_back", "piece_snap", "ui_go", "pip_strike", "sling_twang", "fan_whirr",
			"box_whack", "pot_clink", "rope_creak", "wheel_squeak", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["not won", not won and not lowered])
		await wait(4.0)
		checks.append(["ball and pot back", state == State.EDIT and ball.position.distance_to(BALL_START) < 2.0
			and pot.position.distance_to(pot_start) < 2.0])
		test_drop(missing, missing.goal_pos)
		await wait(0.6)
		press_go()
		await wait_for_run(20.0)
		checks.append(["then adding the missing piece wins", state == State.WON])
		await wait(2.2)
		check_sounds(checks, ["jingle_fail", "moss_hmm", "moss_gulp"])
