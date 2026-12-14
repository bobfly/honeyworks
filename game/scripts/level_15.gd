extends LevelBase
## Level 15 - Bucket Lift. Something heavy going DOWN lifts something else UP. Moss sits
## in his treehouse, high on the right; the pot waits in a bucket on the grass below. A
## rope runs from it up to an empty hook and down to an empty bucket under Pip's shelf.
## The child hangs the pulley on the hook; Pip's ball drops into the empty bucket, it
## sinks (creak), the wheel squeaks round, the honey bucket rises to the treehouse and
## tips the pot onto the floor, into Moss's paws. Scripted lift: the same every time.

const HINT_SPARKLE_AFTER := 20.0

const PIP_SHELF := [Vector2(620, 430), Vector2(990, 460)]
const BALL_START := Vector2(900, 412)
const PIP_AT := Vector2(760, 448)
const PIP_SHOT := Vector2(330, -10)
const FLOOR := [Vector2(1300, 600), Vector2(1900, 600)]   # the treehouse floor
const MOSS_AT := Vector2(1680, 606)
const BEAM_POST_X := 1300.0
const BEAM_Y := 140.0

const PULLEY_GOAL := Vector2(1150, 205)
const PULLEY_TRAY := Vector2(330, 1120)
const SNAP_DISTANCE := 200.0
## The rope's two ends hang from the wheel's sides.
const LEFT_X := PULLEY_GOAL.x - 80.0
const RIGHT_X := PULLEY_GOAL.x + 80.0
## Bucket centres: the empty one high under Pip's shelf, the honey one on the grass;
## the lift swaps their heights.
const HIGH_Y := 560.0
const LOW_Y := GROUND_Y - 62.0
const POT_IN_BUCKET := Vector2(0, -40)
const LIFT_TIME := 2.4
const POT_TIP := Vector2(480, -420)

var pulley: DraggablePart
var bucket_l: Sprite2D
var bucket_r: Sprite2D
var rope: Line2D
var hint_sparkle: Sprite2D
var _since_progress := 0.0
var _sparkle_tween: Tween
var _lift: Tween
var _ball_in := false
var _rope_slack := false
## For the checks.
var lifted := false
var dropped := false

func _init() -> void:
	level_number = 15
	tray_rect = Rect2(40, 1060, 560, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(650, 455, 26, GROUND_Y - 455))
	post(Rect2(BEAM_POST_X, BEAM_Y - 20, 26, GROUND_Y - BEAM_Y + 20))
	post(Rect2(1860, 625, 26, GROUND_Y - 625))
	peg(BEAM_POST_X + 13, BEAM_Y, PULLEY_GOAL.x - 20)
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(FLOOR[0], FLOOR[1])

	rope = Line2D.new()
	rope.width = 7.0
	rope.default_color = Color("c0493a")
	rope.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(rope)
	bucket_l = sprite("res://art/pulley/bucket.svg", 1.0)
	bucket_l.position = Vector2(LEFT_X, HIGH_Y)
	add_child(bucket_l)
	bucket_r = sprite("res://art/pulley/bucket.svg", 1.0)
	bucket_r.position = Vector2(RIGHT_X, LOW_Y)

	pulley = add_piece(preload("res://parts/pulley.tscn"), PULLEY_TRAY, PULLEY_GOAL, SNAP_DISTANCE, false)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(bucket_r.position + POT_IN_BUCKET)
	pot.freeze = true
	add_child(bucket_r)        # in front of the pot: the pot sits inside it
	add_child(pulley)
	add_catch_area(MOSS_AT + Vector2(-20, -170), Vector2(260, 320))
	pulley.add_sparkles_to(self)
	_draw_rope()

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

## The rope: from each bucket's handle up to the wheel, over its top. Without the
## pulley it's draped over the bare hook, and after a miss it lies slack.
func _draw_rope() -> void:
	var l := bucket_l.position + Vector2(0, -60)
	var r := bucket_r.position + Vector2(0, -60)
	var pts := PackedVector2Array()
	if _rope_slack:
		pts.append_array([l, Vector2(l.x + 40, GROUND_Y - 30), Vector2(r.x - 30, GROUND_Y - 20), r])
	elif pulley.placed:
		pts.append(l)
		for i in 9:
			var a := PI + PI * float(i) / 8.0
			pts.append(PULLEY_GOAL + Vector2(cos(a), sin(a)) * (pulley.RADIUS - 6.0))
		pts.append(r)
	else:
		var hook := PULLEY_GOAL + Vector2(0, -60)
		pts.append_array([l, hook, r])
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

func _on_reset() -> void:
	_since_progress = 0.0

func _on_piece_placed(_piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()
	_draw_rope()

func pick_up(piece: DraggablePart, p: Vector2) -> void:
	super(piece, p)
	_draw_rope()

func _physics_process(delta: float) -> void:
	super(delta)
	if state == State.RUNNING and not _ball_in and not ball.freeze and ball.linear_velocity.y > 0.0 \
			and absf(ball.position.x - bucket_l.position.x) < 60.0 and ball.position.y > bucket_l.position.y - 70.0:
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
	if pulley.placed:
		_lift_up()
	else:
		_drop_loose()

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
	pot.linear_velocity = POT_TIP
	pot.angular_velocity = 2.0

func _lift_step(v: float) -> void:
	bucket_l.position.y = lerpf(HIGH_Y, LOW_Y, v)
	bucket_r.position.y = lerpf(LOW_Y, HIGH_Y, v)
	if pot.freeze:
		pot.position = bucket_r.position + POT_IN_BUCKET
	(pulley as Variant).turn_to(-(LOW_Y - HIGH_Y) * v / pulley.RADIUS)
	_draw_rope()

## No pulley: the rope slips off the bare hook, the ball's bucket thuds to the grass.
func _drop_loose() -> void:
	dropped = true
	_rope_slack = true
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(bucket_l, "position:y", LOW_Y, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_method(func(_v: float): _draw_rope(), 0.0, 1.0, 0.45)
	t.tween_callback(Audio.play.bind("seesaw_thump"))
	t.tween_property(bucket_l, "rotation", -0.12, 0.08)
	t.tween_property(bucket_l, "rotation", 0.0, 0.2)
	moss.look_at_global(bucket_r.position)

func _is_miss() -> bool:
	if dropped:
		return true
	if lifted:
		return pot.position.y > GROUND_Y - 80 and not pot.freeze
	return not _ball_in and ball.position.y > GROUND_Y - 120

func _reset_props() -> void:
	if _lift:
		_lift.kill()
	moss.clear_look()
	_ball_in = false
	var t := create_tween().set_parallel()
	t.tween_property(bucket_l, "position:y", HIGH_Y, 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(bucket_l, "rotation", 0.0, 0.3)
	t.tween_property(bucket_r, "position:y", LOW_Y, 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(bucket_r, "rotation", 0.0, 0.3)
	t.tween_method(func(_v: float): _draw_rope(), 0.0, 1.0, 0.9)
	(pulley as Variant).turn_to(0.0)
	await super()
	_rope_slack = false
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
	hint_sparkle.position = PULLEY_GOAL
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
	return [[pulley, PULLEY_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve15   (far drop slides back, sloppy drop snaps; the honey goes UP to Moss)
# godot --headless --path game -- --autotest=fail15    (no pulley: the bucket thuds down; reset; then add it and win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint hand at the start", hint_sparkle.modulate.a == 0.0])
	if mode == "solve15":
		press_go()
		checks.append(["Go does nothing with no pulley", state == State.EDIT])
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the hook", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == PULLEY_GOAL])
		test_drop(pulley, Vector2(1600, 900))
		await wait(0.7)
		checks.append(["far drop slides back to the tray", not pulley.placed and pulley.position.distance_to(PULLEY_TRAY) < 2.0])
		test_drop(pulley, PULLEY_GOAL + Vector2(-90, 80))
		await wait(0.6)
		checks.append(["sloppy drop snaps onto the hook", pulley.placed and pulley.position.distance_to(PULLEY_GOAL) < 1.0])
		press_go()
	else:
		start_run()
	var waited := await wait_for_run(16.0)
	var won := state == State.WON
	if mode == "solve15":
		checks.append(["the ball's bucket sank and lifted the honey", lifted and not dropped])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["the big button shows (arrow on, or play again on the last level)", again_button.visible and again_button.icon == expected_again_icon()])
		check_sounds(checks, ["ui_denied", "hint_twinkle", "piece_back", "piece_snap", "ui_go", "pip_strike",
			"rope_creak", "wheel_squeak", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["not won: the bucket dropped, the honey stayed", not won and dropped and not lifted])
		await wait(4.0)
		checks.append(["buckets, ball and pot back", state == State.EDIT and ball.position.distance_to(BALL_START) < 2.0
			and pot.position.distance_to(pot_start) < 2.0 and absf(bucket_l.position.y - HIGH_Y) < 1.0])
		test_drop(pulley, PULLEY_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["then adding the pulley wins", state == State.WON])
		await wait(2.2)
		check_sounds(checks, ["seesaw_thump", "jingle_fail", "moss_hmm", "rope_creak", "moss_gulp"])
