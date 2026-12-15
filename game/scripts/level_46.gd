extends HardLevel
## Level 46 - Down and Up. The bucket lowers the ball, the springboard sends it back
## up. Pip's ball rolls off his shelf into the bucket hanging from the pulley; the
## ball's weight takes it down, squeak squeak, to the grass, where it tips the ball
## out over the little fence onto the springboard: BOING, up onto the high shelf and
## into the honey pot, which tips down to Moss.
## No bucket: the ball drops to the grass and stops at the fence.

const PIP_SHELF := [Vector2(60, 300), Vector2(520, 320)]
const HIGH_SHELF := [Vector2(1120, 430), Vector2(1520, 450)]
const BALL_START := Vector2(420, 284)
const PIP_AT := Vector2(230, 294)
const PIP_SHOT := Vector2(380, -10)
const PULLEY_AT := Vector2(620, 170)
const HOOK_X := PULLEY_AT.x + 80.0
const HIGH_Y := 470.0
const LOW_Y := 930.0
const BUCKET_GOAL := Vector2(HOOK_X, HIGH_Y)
const BALL_IN_BUCKET := Vector2(0, -36)
const LOWER_TIME := 1.8
const ROPE_TIE := Vector2(504.0, 420.0)
const FENCE := Rect2(830, GROUND_Y - 70, 26, 70)
const SPRING_GOAL := Vector2(980, GROUND_Y - 85)
const SPRING_APEX := Vector2(1160, 300)
const POT_START := Vector2(1450, 392)
const POT_KNOCK := Vector2(260, -200)
const MOSS_AT := Vector2(1750, GROUND_Y + 6)
const BUCKET_TRAY := Vector2(220, 1120)
const SPRING_TRAY := Vector2(460, 1124)

var bucket: DraggablePart
var spring: DraggablePart
var pulley: Node2D
var hook: Sprite2D
var rope: Line2D
var _lower: Tween
var _ball_in := false
## For the checks.
var lowered := false
var boinged := false
var knocked := false

func _init() -> void:
	level_number = 46
	tray_rect = Rect2(40, 1060, 600, 126)
	run_limit = 14.0

func _build_level() -> void:
	post(Rect2(90, 330, 26, GROUND_Y - 330))
	post(Rect2(480, 345, 26, GROUND_Y - 345))
	peg(493, PULLEY_AT.y, PULLEY_AT.x)
	post(Rect2(480, PULLEY_AT.y - 20, 26, 330 - PULLEY_AT.y))
	peg(493, ROPE_TIE.y, ROPE_TIE.x + 30)
	post(FENCE)
	post(Rect2(1160, 455, 26, GROUND_Y - 455))
	post(Rect2(1480, 475, 26, GROUND_Y - 475))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(HIGH_SHELF[0], HIGH_SHELF[1])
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
	add_child(pulley)
	bucket = piece(preload("res://parts/bucket.tscn"), BUCKET_TRAY, BUCKET_GOAL)
	spring = piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL)
	spring.boinged.connect(_on_boing)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	move_child(hook, -1)
	_draw_rope()
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 220), Vector2(300, 400))

## The rope: from the hook up the wheel's right side, over its top, down to the peg.
func _draw_rope() -> void:
	hook.position = (bucket.position if bucket.placed and held != bucket else BUCKET_GOAL) + Vector2(0, -60)
	var pts := PackedVector2Array([hook.position + Vector2(0, -26)])
	for i in 9:
		var a := -PI * float(i) / 8.0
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
	lowered = false
	boinged = false
	knocked = false
	_ball_in = false
	if spring.placed:
		spring.arm(ball, SPRING_APEX)

func _on_reset() -> void:
	super()
	spring.disarm()

func _on_boing() -> void:
	boinged = true
	squash_ball(Vector2(1.25, 0.72))
	pip.do_cheer()

func _medium_process(_delta: float) -> void:
	_draw_rope()
	if state != State.RUNNING:
		return
	if bucket.placed and not _ball_in and not ball.freeze and ball.linear_velocity.y > 0.0 \
			and ball.position.distance_to(bucket.position + BALL_IN_BUCKET) < 90.0:
		_ball_in = true
		_catch_ball()
	if _ball_in and ball.freeze and not lowered:
		ball.position = bucket.position + BALL_IN_BUCKET
	if boinged and not knocked and not ball.freeze and ball.position.distance_to(pot.position) < 100.0:
		knocked = true
		Audio.play("pot_clink")
		pot.linear_velocity = LevelBase.fast(POT_KNOCK)
		pot.angular_velocity = 3.0
		ball.linear_velocity = LevelBase.fast(Vector2(-100, -40))

## Plop: the ball lands in the bucket, and its weight takes it down to the grass.
func _catch_ball() -> void:
	ball.set_deferred("freeze", true)
	Audio.play("ball_bounce")
	var t := create_tween()
	t.tween_property(bucket, "scale", Vector2(1.06, 0.92), 0.08)
	t.tween_property(bucket, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await t.finished
	if state != State.RUNNING:
		return
	Audio.play("rope_creak")
	Audio.play("wheel_squeak")
	_lower = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_lower.tween_method(_lower_step, 0.0, 1.0, LOWER_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _lower.finished
	if state != State.RUNNING:
		return
	# tip: the bucket rocks and the ball hops out over the fence
	lowered = true
	var r := create_tween()
	r.tween_property(bucket, "rotation", 0.35, 0.15)
	r.tween_property(bucket, "rotation", 0.0, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	ball.position = bucket.position + Vector2(40, -60)
	LevelBase.unfreeze(ball)
	ball.linear_velocity = LevelBase.fast(Vector2(250, -470))

func _lower_step(v: float) -> void:
	bucket.position.y = lerpf(HIGH_Y, LOW_Y, v)
	pulley.turn_to(-(LOW_Y - HIGH_Y) * v / pulley.RADIUS)

func _is_miss() -> bool:
	if _ball_in and not lowered:
		return false
	return super()

func _reset_props() -> void:
	if _lower:
		_lower.kill()
	_ball_in = false
	pulley.turn_to(0.0)
	if bucket.placed:
		bucket.rotation = 0.0
		create_tween().tween_property(bucket, "position:y", HIGH_Y, 0.9).set_trans(Tween.TRANS_SINE)
	await super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve46    (bucket and springboard: down, up, into the pot, win)
# godot --headless --path game -- --autotest=fail46     (no bucket: the ball stops at the fence; Go waits with one piece; add it; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve46":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["bucket on the hook, springboard on the grass", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(16.0)
		checks.append(["down in the bucket, BOING up, into the pot: won", lowered and boinged and knocked and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "rope_creak", "wheel_squeak", "tail_boing", "pot_clink", "moss_gulp", "jingle_win"])
	else:
		test_drop(spring, SPRING_GOAL)
		await wait(0.5)
		press_go()
		await wait(0.3)
		checks.append(["one piece in: Go waits", state == State.EDIT])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the bucket's hook", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == BUCKET_GOAL])
		test_drop(bucket, BUCKET_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["with the bucket it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["ui_denied", "tail_boing", "moss_gulp"])
