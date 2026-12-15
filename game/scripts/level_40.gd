extends MediumLevel
## Level 40 - Medium Parade. The medium finale, level 20's long machine with the new
## lever in it. Pip sends the ball left into the pipe; it pops out going right and, in
## the air, flicks the lever's knob: CLICK, the rope swings the gate on the high shelf
## open. BOING off the springboard, up onto the high shelf, through the open gate, tok,
## tok, tok, the last block tumbles onto the paddle fan, the wind sails the cart, BONK,
## and the pot flies to Moss. Five pieces and a spare plank. Big star and confetti.

const PIP_SHELF := [Vector2(420, 420), Vector2(700, 420)]
const BALL_START := Vector2(520, 376)
const PIP_AT := Vector2(620, 428)     # facing left
const PIP_SHOT := Vector2(-330, -10)
const LAND_SHELF := [Vector2(850, 316), Vector2(1050, 330)]
const HIGH_SHELF := [Vector2(1050, 330), Vector2(1400, 330)]
const ROW_Y := 330.0
const SLOTS := [1110, 1195, 1280, 1365]
const GAPS := [2]
const BRACKET := [Vector2(456, 759), Vector2(580, 759)]
const BOAT_SHELF := [Vector2(1480, 880), Vector2(1870, 880)]
const BOAT_START := Vector2(1580, 821)
const BOAT_END := Vector2(1648, 821)
const MOSS_AT := Vector2(1800, GROUND_Y + 6)
const GATE_HINGE := Vector2(1010, 168)

const PIPE_GOAL := Vector2(279, 482)
const PIPE_EXIT := 594.0
const LEVER_GOAL := Vector2(513, 730)
const SPRING_GOAL := Vector2(760, GROUND_Y - 85)
const FAN_GOAL := Vector2(1370, GROUND_Y - 136)
const PLANK_SPOT := Vector2(1120, GROUND_Y - 18)
const PIPE_TRAY := Vector2(130, 1120)
const LEVER_TRAY := Vector2(290, 1122)
const SPRING_TRAY := Vector2(430, 1124)
const BLOCK_TRAY := Vector2(560, 1122)
const FAN_TRAY := Vector2(680, 1120)
const PLANK_TRAY := Vector2(920, 1122)
const BOUNCE_APEX := Vector2(860, 40)

var pipe: DraggablePart
var lever: DraggablePart
var spring: DraggablePart
var block: DraggablePart
var fan: DraggablePart
var plank: DraggablePart
var boat: LeafBoat
var row: DominoRow
var gate: Gate
var _chain_started := false
var _drop_tween: Tween
## For the checks.
var bounces := 0
var piped := false
var stopped_at := -1
var block_fell := false
var sailed := false
var confetti_shown := 0

func _init() -> void:
	level_number = 40
	tray_rect = Rect2(40, 1060, 1080, 126)
	run_limit = 16.0

func _build_level() -> void:
	post(Rect2(450, 445, 26, GROUND_Y - 445))
	post(Rect2(670, 445, 26, GROUND_Y - 445))
	post(Rect2(880, 345, 26, GROUND_Y - 345 - 400))
	post(Rect2(1050, 150, 26, 330 - 150))
	peg(1063, GATE_HINGE.y, GATE_HINGE.x + 6)
	post(Rect2(1360, 355, 26, GROUND_Y - 355 - 260))
	post(Rect2(1520, 905, 26, GROUND_Y - 905))
	post(Rect2(1760, 905, 26, GROUND_Y - 905))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(LAND_SHELF[0], LAND_SHELF[1])
	shelf(HIGH_SHELF[0], HIGH_SHELF[1])
	shelf(BRACKET[0], BRACKET[1], 22.0)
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
	gate = Gate.new()
	gate.position = GATE_HINGE
	add_child(gate)
	gate.add_rope(self, LEVER_GOAL + Vector2(30, 22))

	pipe = piece(preload("res://parts/pipe.tscn"), PIPE_TRAY, PIPE_GOAL)
	pipe.exit_speed = PIPE_EXIT
	pipe.swallowed.connect(func(): pip.look_at_global(pipe.top_mouth()))
	pipe.popped.connect(_on_popped)
	lever = piece(preload("res://parts/lever.tscn"), LEVER_TRAY, LEVER_GOAL)
	lever.pressed.connect(_on_lever)
	spring = piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL)
	spring.boinged.connect(_on_boing)
	block = piece(preload("res://parts/block.tscn"), BLOCK_TRAY, row.centre(GAPS[0]))
	fan = piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL)
	fan.blow_started.connect(_on_blow)
	plank = piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_SPOT, false)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	ball.continuous_cd = RigidBody2D.CCD_MODE_DISABLED
	add_pot(BOAT_START + LeafBoat.POT_ON_BOAT)
	boat = LeafBoat.new()
	boat.setup(self, BOAT_START, BOAT_END, MOSS_AT + Vector2(0, -280))
	add_child(boat)
	move_child(boat, moss.get_index())
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x + 30, GROUND_Y - 240), Vector2(260, 480))
	(func(): star.size = 1.5).call_deferred()

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_piece_placed(p: DraggablePart) -> void:
	super(p)
	row.set_piece(GAPS[0], block if block.placed else null)

func pick_up(p: DraggablePart, at: Vector2) -> void:
	super(p, at)
	row.set_piece(GAPS[0], block if block.placed else null)

func _on_run_started() -> void:
	super()
	bounces = 0
	piped = false
	stopped_at = -1
	block_fell = false
	sailed = false
	_chain_started = false
	row.set_piece(GAPS[0], block if block.placed else null)
	if pipe.placed:
		pipe.arm(ball)
	if lever.placed:
		lever.arm(ball)
	if spring.placed:
		spring.arm(ball, BOUNCE_APEX)
	if fan.placed:
		fan.arm(ball)

func _on_reset() -> void:
	super()
	pipe.disarm()
	lever.disarm()
	spring.disarm()
	fan.disarm()

func _on_popped() -> void:
	piped = true
	pip.clear_look()
	pip.do_boing()
	squash_ball(Vector2(1.2, 0.8))

func _on_lever() -> void:
	if state == State.RUNNING:
		gate.open()

func _on_boing() -> void:
	bounces += 1
	squash_ball(Vector2(1.25, 0.72))
	moss.look_at_global(ball.position)

func _medium_process(_delta: float) -> void:
	gate.show_rope(lever.placed)
	if state == State.RUNNING and bounces > 0 and not _chain_started and not ball.freeze \
			and absf(ball.position.y - (ROW_Y - 44.0)) < 70.0 and ball.position.x + 44.0 >= row.first_face_x() - 8.0:
		_chain_started = true
		ball.linear_velocity = LevelBase.fast(Vector2(-140, -40))
		moss.look_at_global(row.centre(SLOTS.size() - 1))
		row.topple()

## The last block tumbles off the shelf's end onto the paddles.
func _on_row_end(last: Node2D) -> void:
	block_fell = true
	var land := FAN_GOAL + Vector2(0, -40)
	var t := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_drop_tween = t
	t.tween_property(last, "position:x", land.x, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(last, "position:y", land.y, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(last, "rotation", PI * 1.5, 0.55)
	await t.finished
	if state != State.RUNNING:
		return
	Audio.play("block_clonk", -4.0)
	fan.kick()
	var b := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_drop_tween = b
	b.tween_property(last, "position", Vector2(FAN_GOAL.x - 110, GROUND_Y - 20), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	b.parallel().tween_property(last, "rotation", PI * 2.5, 0.4)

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
	if bounces > 0 and not gate.opened and _run_time > 0.0 and ball.linear_velocity.length() < 20.0 and not ball.freeze:
		return true   # stopped at the shut gate
	if _chain_started:
		return false
	return super()

func _reset_props() -> void:
	if _drop_tween:
		_drop_tween.kill()
	moss.clear_look()
	gate.close()
	boat.go_home()
	await row.stand_up()
	await super()

## The biggest medium win: a big golden star, Moss and Pip dance, and confetti.
func _on_won() -> void:
	confetti_shown += 1
	var colors := [Color("ffd23f"), Color("ff8fab"), Color("7bd389"), Color("6ec6ff"), Color("c9a0ff")]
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
	pip.do_happy_dance()
	var home := moss.position
	var d := create_tween()
	for i in 3:
		d.tween_property(moss, "position:y", home.y - 40, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		d.parallel().tween_property(moss, "rotation", 0.08 if i % 2 == 0 else -0.08, 0.18)
		d.tween_property(moss, "position:y", home.y, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	d.tween_property(moss, "rotation", 0.0, 0.15)

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve40    (all five in, the plank stays: the whole parade, big win)
# godot --headless --path game -- --autotest=fail40     (no lever: the ball stops at the shut gate; add it, win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve40":
		await check_quiet_sparkle(checks)
		await place_all_right(Vector2(-30, 40))
		checks.append(["five pieces in, the plank left over", all_right() and not plank.placed and go_button.enabled])
		press_go()
		await wait_for_run(20.0)
		checks.append(["pipe, click, boing, gate, tok, fan, sail: the big win", piped and lever.is_down and bounces > 0 and sailed and state == State.WON])
		await wait(4.5)
		checks.append(["big star and confetti", star.size == 1.5 and confetti_shown == 1])
		check_sounds(checks, ["piece_snap", "ui_go", "pipe_pop", "lever_click", "gate_creak", "tail_boing", "block_tok_0", "fan_whirr", "box_whack", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		for p: DraggablePart in [pipe, spring, block, fan, plank]:
			test_drop(p, p.goal_pos)
		await wait(0.6)
		checks.append(["four pieces and the spare plank light up Go", go_button.enabled])
		var won := await run_it(20.0)
		checks.append(["no lever: the gate stays shut, the ball stops there", bounces > 0 and not gate.opened and not _chain_started and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the lever's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == LEVER_GOAL])
		test_drop(lever, LEVER_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(20.0)
		checks.append(["with the lever it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "lever_click", "gate_creak", "moss_gulp"])
