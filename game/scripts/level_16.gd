extends LevelBase
## Level 16 - Bucket Bounce. The lift again, from below: the empty hook hangs HIGH,
## out of reach of a ball falling off Pip's low shelf. Pip's tail springboard bounces
## the ball up in an arc into the hung bucket; it sinks (creak), the wheel squeaks
## round, the honey bucket rises to Moss's treehouse and tips the pot into his paws.
## No springboard: the ball rolls off along the grass. No bucket: the ball flies up
## past the empty hook and falls to the grass. Scripted lift: the same every time.

const HINT_SPARKLE_AFTER := 20.0

const PIP_SHELF := [Vector2(60, 700), Vector2(470, 730)]
const BALL_START := Vector2(380, 683)
const PIP_AT := Vector2(220, 716)
const PIP_SHOT := Vector2(330, -10)
const FLOOR := [Vector2(1300, 600), Vector2(1900, 600)]   # the treehouse floor
const MOSS_AT := Vector2(1680, 606)
const SPRING_GOAL := Vector2(640, GROUND_Y - 85)
const SPRING_TRAY := Vector2(200, 1124)
const BEAM_POST_X := 1300.0
const BEAM_Y := 140.0

const PULLEY_AT := Vector2(1150, 205)
const BUCKET_TRAY := Vector2(460, 1120)
const SNAP_DISTANCE := 200.0
## The rope's two ends hang from the wheel's sides.
const LEFT_X := PULLEY_AT.x - 80.0
const RIGHT_X := PULLEY_AT.x + 80.0
## Bucket centres: the empty one high under Pip's shelf, the honey one on the grass;
## the lift swaps their heights.
const HIGH_Y := 560.0
const BUCKET_GOAL := Vector2(LEFT_X, HIGH_Y)
const LOW_Y := GROUND_Y - 62.0
const POT_IN_BUCKET := Vector2(0, -40)
const LIFT_TIME := 2.6
## The springboard's arc tops out here, just short of the bucket, so the ball drops in.
const LAUNCH_APEX := Vector2(927, 440)
const POT_TIP := Vector2(480, -420)

var pulley: Node2D
var spring: DraggablePart
var bucket_l: DraggablePart
var hook: Sprite2D
var bucket_r: Sprite2D
var rope: Line2D
var hint_sparkle: Sprite2D
var _since_progress := 0.0
var _sparkle_tween: Tween
var _lift: Tween
var _ball_in := false
## For the checks.
var lifted := false
var dropped := false
var bounced := false

func _init() -> void:
	level_number = 16
	tray_rect = Rect2(40, 1060, 560, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 725, 26, GROUND_Y - 725))
	post(Rect2(BEAM_POST_X, BEAM_Y - 20, 26, GROUND_Y - BEAM_Y + 20))
	post(Rect2(1860, 625, 26, GROUND_Y - 625))
	peg(BEAM_POST_X + 13, BEAM_Y, BUCKET_GOAL.x - 20)
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(FLOOR[0], FLOOR[1])

	rope = Line2D.new()
	rope.width = 7.0
	rope.default_color = Color("c0493a")
	rope.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(rope)
	hook = sprite("res://art/pulley/hook.svg", 0.5)
	hook.flip_v = true
	hook.position = BUCKET_GOAL + Vector2(0, -60)
	add_child(hook)
	bucket_r = sprite("res://art/pulley/bucket.svg", 1.0)
	bucket_r.position = Vector2(RIGHT_X, LOW_Y)

	pulley = Node2D.new()
	pulley.set_script(preload("res://scripts/pulley.gd"))
	pulley.position = PULLEY_AT
	spring = add_piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL, SNAP_DISTANCE, false)
	spring.boinged.connect(_on_boing)
	bucket_l = add_piece(preload("res://parts/bucket.tscn"), BUCKET_TRAY, BUCKET_GOAL, SNAP_DISTANCE, false)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(bucket_r.position + POT_IN_BUCKET)
	pot.freeze = true
	add_child(bucket_r)        # in front of the pot: the pot sits inside it
	add_child(pulley)
	add_child(bucket_l)
	add_child(spring)
	move_child(hook, -1)       # the hook in front of the bucket's handle
	add_catch_area(MOSS_AT + Vector2(-20, -170), Vector2(260, 320))
	bucket_l.add_sparkles_to(self)
	spring.add_sparkles_to(self)
	_draw_rope()

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

## The rope: from the left hook up to the wheel, over its top, down to the honey
## bucket's handle. The hook rides along with the hung bucket.
func _draw_rope() -> void:
	hook.position = (bucket_l.position if bucket_l.placed and held != bucket_l else BUCKET_GOAL) + Vector2(0, -60)
	var r := bucket_r.position + Vector2(0, -60)
	var pts := PackedVector2Array([hook.position + Vector2(0, -26)])
	for i in 9:
		var a := PI + PI * float(i) / 8.0
		pts.append(PULLEY_AT + Vector2(cos(a), sin(a)) * (pulley.RADIUS - 6.0))
	pts.append(r)
	rope.points = pts

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	# the run unfreezes the pot as Pip strikes: it stays in its bucket until it tips out
	(func(): pot.freeze = true).call_deferred()
	return PIP_SHOT

func _on_run_started() -> void:
	_stop_sparkle()
	_ball_in = false
	lifted = false
	dropped = false
	bounced = false
	if spring.placed:
		spring.arm(ball, LAUNCH_APEX)

func _on_reset() -> void:
	spring.disarm()
	_since_progress = 0.0

## BOING off Pip's tail: he feels it up on his shelf (eep!).
func _on_boing() -> void:
	bounced = true
	squash_ball(Vector2(1.25, 0.72))
	pip.do_boing()

func _on_piece_placed(_piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()
	_draw_rope()


func _physics_process(delta: float) -> void:
	super(delta)
	_draw_rope()   # every tick: the hook follows the hung bucket wherever it is
	if state == State.RUNNING and bucket_l.placed and not _ball_in and not ball.freeze and ball.linear_velocity.y > 0.0 \
			and absf(ball.position.x - bucket_l.position.x) < 60.0 and ball.position.y > bucket_l.position.y - 70.0 \
			and ball.position.y < bucket_l.position.y + 10.0:
		_ball_in = true
		_catch_ball()
	if _ball_in and ball.freeze:
		ball.position = bucket_l.position + Vector2(0, -24)

## Plop: the ball lands in the empty bucket. Then down it goes.
func _catch_ball() -> void:
	ball.set_deferred("freeze", true)
	Audio.play("pot_clink", -6.0)
	var t := create_tween()
	t.tween_property(bucket_l, "scale", bucket_l.scale * Vector2(1.06, 0.92), 0.08)
	t.tween_property(bucket_l, "scale", bucket_l.scale, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await t.finished
	if state != State.RUNNING:
		return
	_lift_up()

## With the pulley: creak, squeak, the honey bucket rises as the ball's bucket sinks.
func _lift_up() -> void:
	lifted = true
	Audio.play("rope_creak")
	Audio.play("wheel_squeak")
	moss.look_at_global(bucket_r.position)
	_lift = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_lift.tween_method(_lift_step, 0.0, 1.0, LIFT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lift.parallel().tween_callback(pip.do_cheer).set_delay(LIFT_TIME * 0.45)   # Pip waves at the honey going by
	await _lift.finished
	if state != State.RUNNING:
		return
	# the bucket bumps the treehouse floor and tips: the pot slides out to Moss
	moss.clear_look()
	var tip := create_tween()
	tip.tween_property(bucket_r, "rotation", 0.7, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tip.finished
	if state != State.RUNNING:
		return
	unfreeze(pot)
	pot.linear_velocity = LevelBase.fast(POT_TIP)
	pot.angular_velocity = 2.0

func _lift_step(v: float) -> void:
	bucket_l.position.y = lerpf(HIGH_Y, LOW_Y, v)
	bucket_r.position.y = lerpf(LOW_Y, HIGH_Y, v)
	if pot.freeze:
		pot.position = bucket_r.position + POT_IN_BUCKET
	pulley.turn_to(-(LOW_Y - HIGH_Y) * v / pulley.RADIUS)
	_draw_rope()

func _is_miss() -> bool:
	if lifted:
		return pot.position.y > GROUND_Y - 80 and not pot.freeze
	dropped = not _ball_in and ball.position.y > GROUND_Y - 120 and (bounced or not spring.placed)
	return dropped and (bounced or ball.position.x > 900.0)

func _reset_props() -> void:
	if _lift:
		_lift.kill()
	moss.clear_look()
	_ball_in = false
	var t := create_tween().set_parallel()
	if bucket_l.placed:
		t.tween_property(bucket_l, "position:y", HIGH_Y, 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(bucket_r, "position:y", LOW_Y, 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(bucket_r, "rotation", 0.0, 0.3)
	t.tween_method(func(_v: float): _draw_rope(), 0.0, 1.0, 0.9)
	pulley.turn_to(0.0)
	await super()
	_draw_rope()
	pot.position = bucket_r.position + POT_IN_BUCKET
	sync_body(pot)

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
	hint_sparkle.position = SPRING_GOAL if not spring.placed else BUCKET_GOAL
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
	return [[spring, SPRING_GOAL], [bucket_l, BUCKET_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve16   (wrong spot slides back, sloppy drops snap; boing UP into the bucket, the honey rises)
# godot --headless --path game -- --autotest=fail16a   (bucket only: the ball rolls off on the grass; reset; add the springboard, win)
# godot --headless --path game -- --autotest=fail16b   (springboard only: up past the empty hook, down to the grass; reset; add the bucket, win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint at the start", hint_sparkle.modulate.a == 0.0])
	if mode == "solve16":
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the springboard's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == SPRING_GOAL])
		test_drop(bucket_l, SPRING_GOAL)
		await wait(0.7)
		checks.append(["bucket on the springboard's spot slides back", not bucket_l.placed and bucket_l.position.distance_to(BUCKET_TRAY) < 2.0])
		test_drop(spring, SPRING_GOAL + Vector2(-90, -60))
		await wait(0.6)
		checks.append(["sloppy springboard drop snaps in", spring.placed and spring.position.distance_to(SPRING_GOAL) < 1.0])
		press_go()
		checks.append(["Go waits for the bucket", state == State.EDIT])
		test_drop(bucket_l, BUCKET_GOAL + Vector2(-90, 80))
		await wait(0.6)
		checks.append(["sloppy bucket drop snaps onto the hook", bucket_l.placed and bucket_l.position.distance_to(BUCKET_GOAL) < 1.0])
		press_go()
	elif mode == "fail16a":
		test_drop(bucket_l, BUCKET_GOAL)
		await wait(0.6)
		start_run()
	else:
		test_drop(spring, SPRING_GOAL)
		await wait(0.6)
		start_run()
	var waited := await wait_for_run(16.0)
	var won := state == State.WON
	if mode == "solve16":
		checks.append(["boing, up into the bucket, the honey rose", bounced and lifted and not dropped])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["the big button shows (arrow on, or play again on the last level)", again_button.visible and again_button.icon == expected_again_icon()])
		check_sounds(checks, ["hint_twinkle", "piece_back", "piece_snap", "ui_denied", "ui_go", "pip_strike", "tail_boing",
			"pot_clink", "rope_creak", "wheel_squeak", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["not won, the honey stayed down", not won and not lifted and dropped])
		if mode == "fail16a":
			checks.append(["no boing: the ball rolled off on the grass", not bounced])
		else:
			checks.append(["boing, then down past the empty hook", bounced])
		await wait(4.0)
		checks.append(["ball and pot back", state == State.EDIT and ball.position.distance_to(BALL_START) < 2.0
			and pot.position.distance_to(pot_start) < 2.0])
		var other := spring if mode == "fail16a" else bucket_l
		test_drop(other, other.goal_pos)
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["then adding the other piece wins", state == State.WON])
		await wait(2.2)
		check_sounds(checks, ["jingle_fail", "moss_hmm", "rope_creak", "moss_gulp"])
