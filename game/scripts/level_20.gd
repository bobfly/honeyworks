extends LevelBase
## Level 20 - Grand Honey Parade. The finale: the longest machine, five pieces, every
## idea the child knows, across the whole screen. Pip, up on his shelf facing left,
## sends the ball into the pipe; round the bend it goes and POPS out underneath him going
## right, BOINGs off the tail springboard up onto the block shelf, tok, tok, tok down a row with two gaps,
## the last block tumbles off the end onto the paddle fan, the wind sails the cart,
## BONK on the stopper, and the pot flies into Moss's paws. Big golden star and a dance.
## (Changed while building: two blocks instead of the bucket, so the whole run reads
## left to right and back without the lift crossing the cart.)

const HINT_SPARKLE_AFTER := 20.0

const PIP_SHELF := [Vector2(420, 420), Vector2(700, 420)]
const BALL_START := Vector2(520, 376)
const PIP_AT := Vector2(620, 428)     # facing left
const PIP_SHOT := Vector2(-330, -10)
const HIGH_SHELF := [Vector2(850, 330), Vector2(1300, 330)]
const ROW_Y := 330.0
const SLOTS := [1010, 1095, 1180, 1265]
const GAPS := [1, 2]
const BOAT_SHELF := [Vector2(1480, 880), Vector2(1870, 880)]
const BOAT_START := Vector2(1580, 821)
const BOAT_END := Vector2(1648, 821)
const MOSS_AT := Vector2(1800, GROUND_Y + 6)

## The pipe's top mouth meets the left end of Pip's shelf; it pops the ball out of the
## bottom mouth going right, fast, under the shelf to the springboard.
const PIPE_GOAL := Vector2(279, 482)
const PIPE_EXIT := 594.0
const PIPE_TRAY := Vector2(140, 1120)
const SPRING_GOAL := Vector2(760, GROUND_Y - 85)
const SPRING_TRAY := Vector2(320, 1124)
const BLOCK_TRAYS := [Vector2(470, 1122), Vector2(550, 1122)]
const FAN_GOAL := Vector2(1370, GROUND_Y - 136)
const FAN_TRAY := Vector2(730, 1120)
const SNAP_DISTANCE := 150.0
## The springboard throws the ball high over the pipe onto the block shelf.
## (straight up past the shelf's left end, then over onto it)
const BOUNCE_APEX := Vector2(860, 40)

var pipe: DraggablePart
var spring: DraggablePart
var blocks: Array[DraggablePart] = []
var fan: DraggablePart
var boat: LeafBoat
var row: DominoRow
var hint_sparkle: Sprite2D
var _since_progress := 0.0
var _sparkle_tween: Tween
var _chain_started := false
var _drop_tween: Tween
## For the checks.
var bounces := 0
var piped := false
var stopped_at := -1
var block_fell := false
var sailed := false

func _init() -> void:
	level_number = 20
	tray_rect = Rect2(40, 1060, 860, 126)
	run_limit = 16.0

func _build_level() -> void:
	post(Rect2(450, 445, 26, GROUND_Y - 445))
	post(Rect2(670, 445, 26, GROUND_Y - 445))
	post(Rect2(880, 355, 26, GROUND_Y - 355 - 400))
	post(Rect2(1260, 355, 26, GROUND_Y - 355 - 260))
	post(Rect2(1520, 905, 26, GROUND_Y - 905))
	post(Rect2(1760, 905, 26, GROUND_Y - 905))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(HIGH_SHELF[0], HIGH_SHELF[1])
	shelf(BOAT_SHELF[0], BOAT_SHELF[1])

	row = DominoRow.new(self, ROW_Y, SLOTS, GAPS, deg_to_rad(60.0))
	row.reached_end.connect(_on_row_end)
	row.stopped.connect(func(at: int): stopped_at = at; moss.react("glance"))
	var first := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(DominoRow.WIDTH, DominoRow.HEIGHT)
	cs.shape = rect
	first.add_child(cs)
	first.position = row.centre(0)
	add_child(first)

	pipe = add_piece(preload("res://parts/pipe.tscn"), PIPE_TRAY, PIPE_GOAL, SNAP_DISTANCE, false)
	pipe.exit_speed = PIPE_EXIT
	pipe.swallowed.connect(func(): pip.look_at_global(pipe.top_mouth()))
	pipe.popped.connect(_on_popped)
	spring = add_piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL, SNAP_DISTANCE, false)
	for i in GAPS.size():
		blocks.append(add_piece(preload("res://parts/block.tscn"), BLOCK_TRAYS[i], row.centre(GAPS[i]), SNAP_DISTANCE, false))
	fan = add_piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL, SNAP_DISTANCE, false)
	spring.boinged.connect(_on_boing)
	fan.blow_started.connect(_on_blow)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	ball.continuous_cd = RigidBody2D.CCD_MODE_DISABLED   # see level 17
	add_pot(BOAT_START + LeafBoat.POT_ON_BOAT)
	boat = LeafBoat.new()
	boat.setup(self, BOAT_START, BOAT_END, MOSS_AT + Vector2(0, -280))
	add_child(boat)
	move_child(boat, moss.get_index())   # behind Moss, so the tipped boat doesn't cover him
	for p in pieces:
		add_child(p)
	add_catch_area(Vector2(MOSS_AT.x + 30, GROUND_Y - 240), Vector2(260, 480))
	for p in pieces:
		p.add_sparkles_to(self)

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)
	_init_big_star.call_deferred()

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	_stop_sparkle()
	bounces = 0
	piped = false
	stopped_at = -1
	block_fell = false
	sailed = false
	_chain_started = false
	if pipe.placed:
		pipe.arm(ball)
	if spring.placed:
		spring.arm(ball, BOUNCE_APEX)

func _on_reset() -> void:
	pipe.disarm()
	spring.disarm()
	fan.disarm()
	_since_progress = 0.0

func _on_piece_placed(piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()
	var i := blocks.find(piece)
	if i >= 0:
		row.set_piece(GAPS[i], piece)

func pick_up(piece: DraggablePart, p: Vector2) -> void:
	var i := blocks.find(piece)
	if i >= 0:
		row.set_piece(GAPS[i], null)
	super(piece, p)

## POP: out of the pipe underneath him, going the other way. Pip jumps (eep!).
func _on_popped() -> void:
	piped = true
	pip.clear_look()
	pip.do_boing()
	squash_ball(Vector2(1.2, 0.8))

## BOING off Pip's tail: up and over the pipe to the block shelf.
func _on_boing() -> void:
	bounces += 1
	squash_ball(Vector2(1.25, 0.72))
	moss.look_at_global(ball.position)

## The last block tumbles off the shelf's end and drops onto the paddles (if the fan is there).
func _on_row_end(last: Node2D) -> void:
	block_fell = true
	var land := FAN_GOAL + Vector2(0, -40) if fan.placed else Vector2(FAN_GOAL.x, GROUND_Y - 20)
	var t := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_drop_tween = t
	t.tween_property(last, "position:x", land.x, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(last, "position:y", land.y, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(last, "rotation", PI * 1.5, 0.55)
	await t.finished
	if state != State.RUNNING:
		return
	if fan.placed:
		Audio.play("block_clonk", -4.0)
		fan.kick()
		# bounce the block off the paddles onto the grass
		var b := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_drop_tween = b
		b.tween_property(last, "position", Vector2(FAN_GOAL.x - 110, GROUND_Y - 20), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		b.parallel().tween_property(last, "rotation", PI * 2.5, 0.4)
	else:
		Audio.play("block_tok_0")
		moss.react("glance")

func _on_blow() -> void:
	if state != State.RUNNING:
		return
	sailed = true
	boat.sail([pip.nodes["Hat"], moss.nodes["Leaf"]])

func _is_miss() -> bool:
	if sailed:
		return pot.position.y > GROUND_Y - 80
	if stopped_at >= 0:
		return true
	if block_fell and not fan.placed:
		return true
	if _chain_started:
		return false
	return super()

func _reset_props() -> void:
	if _drop_tween:
		_drop_tween.kill()
	moss.clear_look()
	boat.go_home()
	await row.stand_up()
	await super()

## The biggest win: a big golden star, Moss and Pip dance, and a shower of little
## stars and leaves falls over everything.
var confetti_shown := 0

func _confetti() -> void:
	var colors := [Color("ffd23f"), Color("ff8fab"), Color("7bd389"), Color("6ec6ff"), Color("ffffff")]
	for i in colors.size():
		var c := CPUParticles2D.new()
		c.position = Vector2(960, -40)
		c.one_shot = true
		c.amount = 24
		c.lifetime = 3.2
		c.explosiveness = 0.15
		c.texture = load("res://art/sparkle.svg")
		c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		c.emission_rect_extents = Vector2(980, 10)
		c.direction = Vector2(0, 1)
		c.spread = 40
		c.initial_velocity_min = 120
		c.initial_velocity_max = 260
		c.gravity = Vector2(0, 260)
		c.angular_velocity_min = -280
		c.angular_velocity_max = 280
		c.scale_amount_min = 0.2
		c.scale_amount_max = 0.45
		c.color = colors[i]
		c.z_index = 50
		add_child(c)
		c.emitting = true
		c.finished.connect(c.queue_free)
	confetti_shown += 1

func _init_big_star() -> void:
	star.size = 1.5

func _on_won() -> void:
	_confetti()
	pip.do_happy_dance()
	var home := moss.position
	var d := create_tween()
	for i in 3:
		d.tween_property(moss, "position:y", home.y - 40, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		d.parallel().tween_property(moss, "rotation", 0.08 if i % 2 == 0 else -0.08, 0.18)
		d.tween_property(moss, "position:y", home.y, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	d.tween_property(moss, "rotation", 0.0, 0.15)

func _level_process(delta: float) -> void:
	if state == State.RUNNING and bounces > 0 and not _chain_started and not ball.freeze \
			and absf(ball.position.y - (ROW_Y - 44.0)) < 70.0 and ball.position.x + 44.0 >= row.first_face_x() - 8.0:
		_chain_started = true
		ball.linear_velocity = LevelBase.fast(Vector2(-140, -40))
		moss.look_at_global(row.centre(SLOTS.size() - 1))
		row.topple()
	if HINT_SPARKLE_AFTER <= 0.0 or state != State.EDIT or held != null or all_placed():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

func _blink_sparkle() -> void:
	var missing: DraggablePart = null
	for p in [pipe, spring, blocks[0], blocks[1], fan]:
		if not p.placed:
			missing = p
			break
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
	return [[pipe, PIPE_GOAL], [spring, SPRING_GOAL], [blocks[0], row.centre(GAPS[0])], [blocks[1], row.centre(GAPS[1])], [fan, FAN_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve20   (wrong spot slides back, sloppy drops snap; expects the big win)
# godot --headless --path game -- --autotest=fail20a .. fail20d   (no pipe / springboard / second block / fan)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint hand at the start", hint_sparkle.modulate.a == 0.0])
	var missing: DraggablePart = null
	if mode == "solve20":
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the pipe's spot first", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == PIPE_GOAL])
		test_drop(fan, SPRING_GOAL)
		await wait(0.7)
		checks.append(["the fan on the springboard's spot slides back", not fan.placed])
		for p: Array in soak_pieces():
			test_drop(p[0], p[1] + Vector2(-40, 50))
		await wait(0.6)
		checks.append(["sloppy drops of all five snap in", pieces.all(func(q): return q.placed)])
		press_go()
	else:
		missing = {"fail20a": pipe, "fail20b": spring, "fail20c": blocks[1], "fail20d": fan}[mode]
		for p: Array in soak_pieces():
			if p[0] != missing:
				test_drop(p[0], p[1])
		await wait(0.6)
		start_run()
	var waited := await wait_for_run(22.0)
	var won := state == State.WON
	if mode == "solve20":
		checks.append(["pipe, boing, the row fell, the block hit the fan, the cart sailed", piped and bounces >= 1
			and _chain_started and block_fell and sailed])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.5)
		checks.append(["the big golden star and the confetti", star.visible and star.scale.x > 1.3 and confetti_shown == 1])
		checks.append(["the big button shows (play again on the last level)", again_button.visible and again_button.icon == expected_again_icon()])
		check_sounds(checks, ["hint_twinkle", "piece_back", "piece_snap", "ui_go", "pip_strike", "pipe_rumble", "pipe_pop", "tail_boing",
			"block_tok_0", "block_clonk", "fan_clack", "fan_whirr", "box_whack", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["not won, the cart never sailed", not won and not sailed])
		checks.append(["the chain stopped at the missing piece", {"fail20a": not piped, "fail20b": piped and bounces == 0,
			"fail20c": stopped_at == GAPS[1], "fail20d": block_fell}[mode]])
		await wait(4.0)
		checks.append(["ball and pot back, cart home, blocks upright", state == State.EDIT and ball.position.distance_to(BALL_START) < 2.0
			and pot.position.distance_to(pot_start) < 2.0 and boat.position.distance_to(BOAT_START) < 2.0
			and row.blocks.all(func(b): return b == null or (absf(b.rotation) < 0.001 and absf(b.position.y - row.centre(0).y) < 1.0))])
		test_drop(missing, missing.goal_pos)
		await wait(0.6)
		press_go()
		await wait_for_run(22.0)
		checks.append(["then adding the missing piece wins", state == State.WON])
		await wait(2.2)
		check_sounds(checks, ["jingle_fail", "moss_hmm", "moss_gulp"])
