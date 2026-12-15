extends LevelBase
## Level 14 - Big Honey Machine. Nothing new: a celebration of everything so far, across
## the whole screen. Drop, BOING off Pip's tail, DING off the bumper onto the block
## shelf, tok, tok, tok, the last block tumbles off the end onto the paddle fan, the fan
## whirrs, the leaf boat sails, and the pot drops to Moss. Four pieces to put back, each
## on its own spot. A bigger win: Moss and Pip dance and the star is a big golden one.

const HINT_SPARKLE_AFTER := 20.0

const PIP_SHELF := [Vector2(60, 560), Vector2(420, 590)]
const BALL_START := Vector2(340, 544)
const PIP_AT := Vector2(190, 577)
const PIP_SHOT := Vector2(330, -10)
const PEG_POST_X := 680.0
const HIGH_SHELF := [Vector2(760, 330), Vector2(1240, 330)]
const ROW_Y := 330.0
const SLOTS := [930, 1015, 1100, 1185]
const GAP := 1
const BOAT_SHELF := [Vector2(1420, 880), Vector2(1810, 880)]
const BOAT_START := Vector2(1520, 821)
const BOAT_END := Vector2(1588, 821)
const MOSS_AT := Vector2(1800, GROUND_Y + 6)

const SPRING_GOAL := Vector2(530, GROUND_Y - 85)
const SPRING_TRAY := Vector2(200, 1124)
const BUMPER_GOAL := Vector2(520, 200)
const BUMPER_TRAY := Vector2(420, 1118)
const BLOCK_TRAY := Vector2(590, 1122)
const FAN_GOAL := Vector2(1310, GROUND_Y - 136)
const FAN_TRAY := Vector2(760, 1120)
const SNAP_DISTANCE := 150.0
const BOUNCE_APEX := Vector2(522, 60)
const KICK_APEX := Vector2(690, 160)
const FALLBACK_BOUNCES := [Vector2(530, 420), Vector2(530, 640)]

var spring: DraggablePart
var bumper: DraggablePart
var block: DraggablePart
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
var pinged := false
var stopped_at := -1
var block_fell := false
var sailed := false

func _init() -> void:
	level_number = 14
	tray_rect = Rect2(40, 1060, 860, 126)
	run_limit = 16.0

func _build_level() -> void:
	post(Rect2(90, 585, 26, GROUND_Y - 585))
	post(Rect2(PEG_POST_X, BUMPER_GOAL.y - 24, 26, GROUND_Y - BUMPER_GOAL.y + 24))
	peg(PEG_POST_X + 13, BUMPER_GOAL.y, BUMPER_GOAL.x)
	post(Rect2(1200, 355, 26, GROUND_Y - 355 - 260))
	post(Rect2(1460, 905, 26, GROUND_Y - 905))
	post(Rect2(1700, 905, 26, GROUND_Y - 905))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(HIGH_SHELF[0], HIGH_SHELF[1])
	shelf(BOAT_SHELF[0], BOAT_SHELF[1])

	row = DominoRow.new(self, ROW_Y, SLOTS, [GAP], deg_to_rad(60.0))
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

	spring = add_piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL, SNAP_DISTANCE, false)
	bumper = add_piece(preload("res://parts/honey-bumper.tscn"), BUMPER_TRAY, BUMPER_GOAL, SNAP_DISTANCE, false)
	block = add_piece(preload("res://parts/block.tscn"), BLOCK_TRAY, row.centre(GAP), SNAP_DISTANCE, false)
	fan = add_piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL, SNAP_DISTANCE, false)
	spring.boinged.connect(_on_boing)
	bumper.pinged.connect(_on_ping)
	fan.blow_started.connect(_on_blow)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(BOAT_START + LeafBoat.POT_ON_BOAT)
	boat = LeafBoat.new()
	boat.setup(self, BOAT_START, BOAT_END, MOSS_AT + Vector2(0, -280))
	add_child(boat)
	move_child(boat, moss.get_index())   # behind Moss, so the tipped boat doesn't cover him
	for p in [spring, bumper, block, fan]:
		add_child(p)
	add_catch_area(Vector2(MOSS_AT.x + 30, GROUND_Y - 240), Vector2(260, 480))
	for p in [spring, bumper, block, fan]:
		p.add_sparkles_to(self)

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)
	_init_big_star.call_deferred()

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	_stop_sparkle()
	bounces = 0
	pinged = false
	stopped_at = -1
	block_fell = false
	sailed = false
	_chain_started = false
	if spring.placed:
		spring.arm(ball, BOUNCE_APEX)
	if bumper.placed:
		bumper.arm(ball, KICK_APEX)

func _on_reset() -> void:
	spring.disarm()
	bumper.disarm()
	fan.disarm()
	_since_progress = 0.0

func _on_piece_placed(piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()
	if piece == block:
		row.set_piece(GAP, block)

func pick_up(piece: DraggablePart, p: Vector2) -> void:
	if piece == block:
		row.set_piece(GAP, null)
	super(piece, p)

func _on_boing() -> void:
	bounces += 1
	if bounces == 1:
		pip.do_boing()
	squash_ball(Vector2(1.25, 0.72))
	if pinged or bounces > FALLBACK_BOUNCES.size():
		return
	await Delay.on(self, 0.3)
	while state == State.RUNNING and not pinged and ball.linear_velocity.y < 0.0:
		await get_tree().physics_frame
	if state == State.RUNNING and not pinged:
		spring.arm(ball, FALLBACK_BOUNCES[bounces - 1])

func _on_ping() -> void:
	pinged = true
	spring.disarm()
	squash_ball(Vector2(0.78, 1.2))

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
	if super():
		return true
	var resting := not ball.freeze and ball.get_contact_count() > 0 and ball.linear_velocity.length() < 40.0
	return bounces > 0 and not pinged and resting and _run_time > 2.0

func _reset_props() -> void:
	if _drop_tween:
		_drop_tween.kill()
	moss.clear_look()
	boat.go_home()
	await row.stand_up()
	await super()

## The big win: a big golden star, and Moss and Pip dance together.
func _init_big_star() -> void:
	star.size = 1.5

func _on_won() -> void:
	pip.do_happy_dance()
	var home := moss.position
	var d := create_tween()
	for i in 3:
		d.tween_property(moss, "position:y", home.y - 40, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		d.parallel().tween_property(moss, "rotation", 0.08 if i % 2 == 0 else -0.08, 0.18)
		d.tween_property(moss, "position:y", home.y, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	d.tween_property(moss, "rotation", 0.0, 0.15)

func _level_process(delta: float) -> void:
	if state == State.RUNNING and pinged and not _chain_started and not ball.freeze \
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
	for p in [spring, bumper, block, fan]:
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
	return [[spring, SPRING_GOAL], [bumper, BUMPER_GOAL], [block, row.centre(GAP)], [fan, FAN_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve14   (wrong spot slides back, sloppy drops snap; expects a big win)
# godot --headless --path game -- --autotest=fail14a .. fail14d   (no springboard / bumper / block / fan)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint hand at the start", hint_sparkle.modulate.a == 0.0])
	var missing: DraggablePart = null
	if mode == "solve14":
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the springboard's spot first", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == SPRING_GOAL])
		test_drop(fan, BUMPER_GOAL)
		await wait(0.7)
		checks.append(["the fan on the bumper's peg slides back", not fan.placed])
		for p: Array in soak_pieces():
			test_drop(p[0], p[1] + Vector2(-40, 50))
		await wait(0.6)
		checks.append(["sloppy drops of all four snap in", spring.placed and bumper.placed and block.placed and fan.placed])
		press_go()
	else:
		missing = {"fail14a": spring, "fail14b": bumper, "fail14c": block, "fail14d": fan}[mode]
		for p: Array in soak_pieces():
			if p[0] != missing:
				test_drop(p[0], p[1])
		await wait(0.6)
		start_run()
	var waited := await wait_for_run(20.0)
	var won := state == State.WON
	if mode == "solve14":
		checks.append(["boing, ding, the row fell, the block hit the fan, the boat sailed", bounces >= 1 and pinged
			and _chain_started and block_fell and sailed])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.5)
		checks.append(["the big golden star", star.visible and star.scale.x > 1.3])
		checks.append(["the big button shows (arrow on, or play again on the last level)", again_button.visible and again_button.icon == expected_again_icon()])
		check_sounds(checks, ["hint_twinkle", "piece_back", "piece_snap", "ui_go", "pip_strike", "tail_boing", "bumper_ding",
			"block_tok_0", "block_tok_2", "block_clonk", "fan_clack", "fan_whirr", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["not won, the boat never sailed", not won and not sailed])
		checks.append(["the chain stopped at the missing piece", {"fail14a": bounces == 0, "fail14b": bounces >= 1 and not pinged,
			"fail14c": stopped_at == GAP, "fail14d": block_fell}[mode]])
		await wait(4.0)
		checks.append(["ball and pot back, boat home, blocks upright", state == State.EDIT and ball.position.distance_to(BALL_START) < 2.0
			and pot.position.distance_to(pot_start) < 2.0 and boat.position.distance_to(BOAT_START) < 2.0
			and row.blocks.all(func(b): return b == null or (absf(b.rotation) < 0.001 and absf(b.position.y - row.centre(0).y) < 1.0))])
		test_drop(missing, missing.goal_pos)
		await wait(0.6)
		press_go()
		await wait_for_run(20.0)
		checks.append(["then adding the missing piece wins", state == State.WON])
		await wait(2.2)
		check_sounds(checks, ["jingle_fail", "moss_hmm", "moss_gulp"])
