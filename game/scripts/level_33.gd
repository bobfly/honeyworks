extends MediumLevel
## Level 33 - Which Hook. One bucket, two hooks under the end of Pip's shelf. The high
## hook hangs from a branch peg: a bucket there catches the ball, bobs, and nothing
## else happens. The low hook is on the rope: the ball drops in, the bucket sinks, the
## pulley turns and the honey bucket rises to Moss's treehouse and tips the pot out.
## The child learns: the hook with the rope.

const PIP_SHELF := [Vector2(620, 430), Vector2(990, 460)]
const BALL_START := Vector2(900, 412)
const PIP_AT := Vector2(760, 448)
const PIP_SHOT := Vector2(330, -10)
const FLOOR := [Vector2(1320, 770), Vector2(1900, 770)]   # the treehouse floor
const MOSS_AT := Vector2(1690, 776)
const BEAM_POST_X := 1360.0
const BEAM_Y := 140.0
const PULLEY_AT := Vector2(1190, 205)
const BUCKET_TRAY := Vector2(330, 1120)
const LEFT_X := PULLEY_AT.x - 80.0
const RIGHT_X := PULLEY_AT.x + 80.0
const BRANCH_GOAL := Vector2(1036, 540)    # the wrong hook, on a peg
const ROPE_Y := 730.0
const ROPE_GOAL := Vector2(LEFT_X, ROPE_Y)
const LOW_Y := GROUND_Y - 62.0
const TOP_Y := 700.0                         # where the honey bucket stops
const POT_IN_BUCKET := Vector2(0, -40)
const LIFT_TIME := 2.0
const POT_TIP := Vector2(420, -380)

var pulley: Node2D
var bucket: DraggablePart
var rope_hook: Sprite2D
var branch_hook: Sprite2D
var honey: Sprite2D
var rope: Line2D
var _lift: Tween
var _ball_in := false
## For the checks.
var lifted := false
var bobbed := false

func _init() -> void:
	level_number = 33
	tray_rect = Rect2(40, 1060, 560, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(650, 455, 26, GROUND_Y - 455))
	post(Rect2(BEAM_POST_X, BEAM_Y - 20, 26, GROUND_Y - BEAM_Y + 20))
	post(Rect2(1860, 795, 26, GROUND_Y - 795))
	peg(BEAM_POST_X + 13, BEAM_Y, PULLEY_AT.x)
	peg(BEAM_POST_X + 13, BRANCH_GOAL.y - 80, BRANCH_GOAL.x - 10)
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(FLOOR[0], FLOOR[1])
	rope = Line2D.new()
	rope.width = 7.0
	rope.default_color = Color("c0493a")
	rope.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(rope)
	branch_hook = sprite("res://art/pulley/hook.svg", 0.5)
	branch_hook.flip_v = true
	branch_hook.position = BRANCH_GOAL + Vector2(0, -60)
	add_child(branch_hook)
	rope_hook = sprite("res://art/pulley/hook.svg", 0.5)
	rope_hook.flip_v = true
	rope_hook.position = ROPE_GOAL + Vector2(0, -60)
	add_child(rope_hook)
	honey = sprite("res://art/pulley/bucket.svg", 1.0)
	honey.position = Vector2(RIGHT_X, LOW_Y)
	pulley = Node2D.new()
	pulley.set_script(preload("res://scripts/pulley.gd"))
	pulley.position = PULLEY_AT
	bucket = piece(preload("res://parts/bucket.tscn"), BUCKET_TRAY, ROPE_GOAL)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(honey.position + POT_IN_BUCKET)
	pot.freeze = true
	add_child(honey)
	add_child(pulley)
	add_pieces()
	bucket.add_spot(self, BRANCH_GOAL)
	move_child(branch_hook, -1)
	move_child(rope_hook, -1)
	add_catch_area(MOSS_AT + Vector2(-20, -170), Vector2(260, 320))
	_draw_rope()

func _on_rope() -> bool:
	return bucket.placed and bucket.spot == ROPE_GOAL

## The rope: from the rope hook up over the wheel and down to the honey bucket. The
## rope hook rides along with the bucket hung on it.
func _draw_rope() -> void:
	rope_hook.position = (bucket.position if _on_rope() else ROPE_GOAL) + Vector2(0, -60)
	var pts := PackedVector2Array([rope_hook.position + Vector2(0, -26)])
	for i in 9:
		var a := PI + PI * float(i) / 8.0
		pts.append(PULLEY_AT + Vector2(cos(a), sin(a)) * (pulley.RADIUS - 6.0))
	pts.append(honey.position + Vector2(0, -60))
	rope.points = pts

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	(func(): pot.freeze = true).call_deferred()
	return PIP_SHOT

func _on_piece_placed(p: DraggablePart) -> void:
	super(p)
	_draw_rope()

func _on_run_started() -> void:
	super()
	_ball_in = false
	lifted = false
	bobbed = false

func _medium_process(_delta: float) -> void:
	if state == State.EDIT:
		_draw_rope()   # the hook follows the bucket as it snaps on
	if state == State.RUNNING and bucket.placed and not _ball_in and not ball.freeze and ball.linear_velocity.y > 0.0 \
			and absf(ball.position.x - bucket.position.x) < 60.0 and ball.position.y > bucket.position.y - 70.0:
		_ball_in = true
		_catch_ball()
	if _ball_in and ball.freeze:
		ball.position = bucket.position + Vector2(0, -24)

func _catch_ball() -> void:
	ball.set_deferred("freeze", true)
	Audio.play("pot_clink", -6.0)
	var t := create_tween()
	t.tween_property(bucket, "scale", bucket.scale * Vector2(1.06, 0.92), 0.08)
	t.tween_property(bucket, "scale", bucket.scale, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await t.finished
	if state != State.RUNNING:
		return
	if _on_rope():
		_lift_up()
	else:
		_bob()

## On the branch: the bucket swings and bobs, the peg creaks, and that's all.
func _bob() -> void:
	bobbed = true
	Audio.play("rope_creak", -6.0)
	moss.react("glance")
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for a in [0.12, -0.09, 0.05, -0.02, 0.0]:
		t.tween_property(bucket, "rotation", a, 0.22).set_trans(Tween.TRANS_SINE)

func _lift_up() -> void:
	lifted = true
	Audio.play("rope_creak")
	Audio.play("wheel_squeak")
	moss.look_at_global(honey.position)
	_lift = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_lift.tween_method(_lift_step, 0.0, 1.0, LIFT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lift.parallel().tween_callback(pip.do_cheer).set_delay(LIFT_TIME * 0.45)
	await _lift.finished
	if state != State.RUNNING:
		return
	moss.clear_look()
	var tip := create_tween()
	tip.tween_property(honey, "rotation", 0.7, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tip.finished
	if state != State.RUNNING:
		return
	unfreeze(pot)
	pot.linear_velocity = LevelBase.fast(POT_TIP)
	pot.angular_velocity = 2.0

func _lift_step(v: float) -> void:
	var d := (LOW_Y - TOP_Y) * v
	bucket.position.y = ROPE_Y + d
	honey.position.y = LOW_Y - d
	if pot.freeze:
		pot.position = honey.position + POT_IN_BUCKET
	pulley.turn_to(-d / pulley.RADIUS)
	_draw_rope()

func _is_miss() -> bool:
	if lifted:
		return pot.position.y > GROUND_Y - 80 and not pot.freeze
	if bobbed:
		return true
	return not _ball_in and ball.position.y > GROUND_Y - 120

func _reset_props() -> void:
	if _lift:
		_lift.kill()
	moss.clear_look()
	_ball_in = false
	var t := create_tween().set_parallel()
	if bucket.placed:
		t.tween_property(bucket, "position:y", bucket.spot.y, 0.9).set_trans(Tween.TRANS_SINE)
		t.tween_property(bucket, "rotation", 0.0, 0.3)
	t.tween_property(honey, "position:y", LOW_Y, 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(honey, "rotation", 0.0, 0.3)
	t.tween_method(func(_v: float): _draw_rope(), 0.0, 1.0, 0.9)
	pulley.turn_to(0.0)
	await super()
	_draw_rope()
	pot.position = honey.position + POT_IN_BUCKET
	sync_body(pot)

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve33   (bucket on the rope hook: the honey goes up to Moss)
# godot --headless --path game -- --autotest=fail33    (bucket on the branch hook: plop, bob, nothing; moved to the rope hook, it wins)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve33":
		await check_quiet_sparkle(checks)
		test_drop(bucket, ROPE_GOAL + Vector2(40, 30))
		await wait(0.6)
		checks.append(["the bucket snaps onto the rope hook", bucket.placed and bucket.spot == ROPE_GOAL and go_button.enabled])
		press_go()
		await wait_for_run(16.0)
		checks.append(["the honey went up to Moss: level won", lifted and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "rope_creak", "wheel_squeak", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(bucket, BRANCH_GOAL + Vector2(-30, 20))
		await wait(0.6)
		checks.append(["the bucket snaps onto the branch hook too, Go lights up", bucket.placed and bucket.spot == BRANCH_GOAL and go_button.enabled])
		var won := await run_it(16.0)
		checks.append(["plop, bob, the honey stays down: not won", bobbed and not lifted and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the rope hook", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == ROPE_GOAL])
		test_drop(bucket, ROPE_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["on the rope hook it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "rope_creak", "moss_gulp"])
