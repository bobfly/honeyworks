extends HardLevel
## Level 55 - Lift and Sail. Level 19's second half, with a spare. Pip's ball rolls off
## his high shelf onto the paddle fan: whirr, the wind sails the cart along the high
## shelf, BONK on the stopper, and the pot flies on into the bucket hanging from the
## pulley. The honey is heavy: down it goes, squeak squeak, to Moss on the grass.
## A block in the toolbox too, which isn't needed (its faint spot is on the grass).

const PIP_SHELF := [Vector2(60, 290), Vector2(760, 320)]
const BALL_START := Vector2(440, 281)
const PIP_AT := Vector2(270, 313)
const PIP_SHOT := Vector2(420, -20)
const FAN_LEDGE := [Vector2(790, 480), Vector2(1000, 480)]
const CART_SHELF := [Vector2(1000, 480), Vector2(1410, 480)]
const CART_START := Vector2(1120, 421)
const CART_END := Vector2(1188, 421)
const MOSS_AT := Vector2(1730, GROUND_Y + 6)
const POST_X := 1840.0
const FAN_GOAL := Vector2(865, 344)
const FAN_TRAY := Vector2(200, 1120)
const BUCKET_TRAY := Vector2(400, 1120)
const BLOCK_TRAY := Vector2(570, 1122)
const BLOCK_SPOT := Vector2(560, GROUND_Y - DominoRow.HEIGHT / 2.0)
const PULLEY_AT := Vector2(1600, 190)
const HOOK_X := PULLEY_AT.x - 80.0
const HIGH_Y := 430.0
const LOW_Y := 720.0
const BUCKET_GOAL := Vector2(HOOK_X, HIGH_Y)
const POT_IN_BUCKET := Vector2(0, -40)
const LOWER_TIME := 2.2
const ROPE_TIE := Vector2(POST_X + 4.0, 400.0)

var fan: DraggablePart
var bucket: DraggablePart
var block: DraggablePart
var cart: LeafBoat
var pulley: Node2D
var hook: Sprite2D
var rope: Line2D
var _lower: Tween
var _pot_in := false
## For the checks.
var sailed := false
var lowered := false

func _init() -> void:
	level_number = 55
	tray_rect = Rect2(40, 1060, 640, 126)
	run_limit = 16.0

func _build_level() -> void:
	post(Rect2(90, 315, 26, GROUND_Y - 315))
	post(Rect2(720, 345, 26, GROUND_Y - 345))
	post(Rect2(850, 505, 26, GROUND_Y - 505))
	post(Rect2(1050, 505, 26, GROUND_Y - 505))
	post(Rect2(1360, 505, 26, GROUND_Y - 505))
	post(Rect2(POST_X, PULLEY_AT.y - 20, 26, GROUND_Y - PULLEY_AT.y + 20))
	peg(POST_X + 13, PULLEY_AT.y, PULLEY_AT.x)
	peg(POST_X + 13, ROPE_TIE.y, ROPE_TIE.x - 40)
	shelf(PIP_SHELF[0], PIP_SHELF[1])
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
	fan = piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL)
	fan.blow_started.connect(_on_blow)
	fan.drop_velocity = Vector2(-160, 60)
	bucket = piece(preload("res://parts/bucket.tscn"), BUCKET_TRAY, BUCKET_GOAL)
	block = piece(preload("res://parts/block.tscn"), BLOCK_TRAY, BLOCK_SPOT, false)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(CART_START + LeafBoat.POT_ON_BOAT)
	cart = LeafBoat.new()
	cart.setup(self, CART_START, CART_END, BUCKET_GOAL + POT_IN_BUCKET)
	add_child(cart)
	add_child(pulley)
	add_pieces()
	move_child(hook, -1)
	_draw_rope()

func _draw_rope() -> void:
	hook.position = (bucket.position if bucket.placed and held != bucket else BUCKET_GOAL) + Vector2(0, -60)
	var pts := PackedVector2Array([hook.position + Vector2(0, -26)])
	for i in 9:
		var a := PI + PI * float(i) / 8.0
		pts.append(PULLEY_AT + Vector2(cos(a), sin(a)) * (pulley.RADIUS - 6.0))
	pts.append(ROPE_TIE)
	rope.points = pts

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	sailed = false
	lowered = false
	_pot_in = false
	if fan.placed:
		fan.arm(ball)

func _on_reset() -> void:
	super()
	fan.disarm()

func _on_blow() -> void:
	if state != State.RUNNING:
		return
	sailed = true
	cart.sail([moss.nodes["Leaf"]])
	moss.look_at_global(BUCKET_GOAL)

func _medium_process(_delta: float) -> void:
	_draw_rope()
	if state == State.RUNNING and sailed and bucket.placed and not _pot_in and not pot.freeze \
			and pot.linear_velocity.y > 0.0 and pot.position.distance_to(bucket.position + POT_IN_BUCKET) < 70.0:
		_pot_in = true
		_catch_pot()
	if _pot_in and pot.freeze and state == State.RUNNING:
		pot.position = bucket.position + POT_IN_BUCKET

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
	_on_catch(pot)

func _lower_step(v: float) -> void:
	bucket.position.y = lerpf(HIGH_Y, LOW_Y, v)
	pulley.turn_to((LOW_Y - HIGH_Y) * v / pulley.RADIUS)

func _is_miss() -> bool:
	if lowered:
		return false
	if sailed:
		return pot.position.y > GROUND_Y - 80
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

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve55    (fan and bucket, block left over: sail, bonk, lift down to Moss)
# godot --headless --path game -- --autotest=fail55     (fan and the spare block: the pot falls; hint at the bucket's hook; add it; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve55":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["fan and bucket in, the block left over", all_right() and not block.placed and go_button.enabled])
		press_go()
		await wait_for_run(18.0)
		checks.append(["whirr, sail, bonk, plop, down to Moss: won", sailed and lowered and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "fan_clack", "fan_whirr", "box_whack", "pot_clink", "rope_creak", "moss_gulp", "jingle_win"])
	else:
		test_drop(fan, FAN_GOAL)
		test_drop(block, BLOCK_SPOT)
		await wait(0.6)
		checks.append(["fan and the spare block: Go lights up", go_button.enabled and block.placed])
		var won := await run_it(18.0)
		checks.append(["no bucket: the pot flies off the cart and falls: not won", sailed and not lowered and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the bucket's hook", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == BUCKET_GOAL])
		test_drop(bucket, BUCKET_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(18.0)
		checks.append(["with the bucket it wins (the block just stands there)", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "rope_creak", "moss_gulp"])
