extends HardLevel
## Level 57 - Faint Four. Four pieces, every spot only a faint outline. Pip, facing
## left, sends the ball into the pipe; it pops out going right onto the low shelf,
## flicks the lever (CLICK, the gate along the shelf swings up), rolls through and
## boops a row of blocks with one gap: tok, tok, tok, the last block tumbles onto the
## paddle fan, whirr, and the wind sails the cart and the honey to Moss.

const PIP_SHELF := [Vector2(420, 420), Vector2(700, 420)]
const BALL_START := Vector2(520, 376)
const PIP_AT := Vector2(620, 428)     # facing left
const PIP_SHOT := Vector2(-330, -10)
const LOW_SHELF := [Vector2(440, 710), Vector2(1330, 710)]
const ROW_Y := 710.0
const SLOTS := [1110, 1195, 1280]
const GAPS := [1]
const GATE_HINGE := Vector2(980, 548)
const BOAT_SHELF := [Vector2(1480, 880), Vector2(1870, 880)]
const BOAT_START := Vector2(1580, 821)
const BOAT_END := Vector2(1648, 821)
const MOSS_AT := Vector2(1800, GROUND_Y + 6)
const PIPE_GOAL := Vector2(279, 482)
const PIPE_EXIT := 594.0
const LEVER_GOAL := Vector2(780, 680)
const FAN_GOAL := Vector2(1390, GROUND_Y - 136)
const PIPE_TRAY := Vector2(140, 1120)
const LEVER_TRAY := Vector2(330, 1122)
const BLOCK_TRAY := Vector2(480, 1122)
const FAN_TRAY := Vector2(620, 1120)

var pipe: DraggablePart
var lever: DraggablePart
var block: DraggablePart
var fan: DraggablePart
var boat: LeafBoat
var row: DominoRow
var gate: Gate
var _chain_started := false
var _drop_tween: Tween
var _blocked := 0.0
## For the checks.
var piped := false
var stopped_at := -1
var sailed := false

func _init() -> void:
	level_number = 57
	tray_rect = Rect2(40, 1060, 700, 126)
	run_limit = 15.0

func _build_level() -> void:
	post(Rect2(450, 445, 26, 710 - 445))
	post(Rect2(670, 445, 26, 710 - 445))
	post(Rect2(480, 735, 26, GROUND_Y - 735))
	post(Rect2(1290, 735, 26, GROUND_Y - 735))
	post(Rect2(1016, 520, 26, 710 - 520 - 30))
	peg(1029, GATE_HINGE.y + 8, GATE_HINGE.x + 6)
	post(Rect2(1520, 905, 26, GROUND_Y - 905))
	post(Rect2(1760, 905, 26, GROUND_Y - 905))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(LOW_SHELF[0], LOW_SHELF[1])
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
	gate.add_rope(self, LEVER_GOAL + Vector2(40, 22))
	pipe = piece(preload("res://parts/pipe.tscn"), PIPE_TRAY, PIPE_GOAL)
	pipe.exit_speed = PIPE_EXIT
	pipe.swallowed.connect(func(): pip.look_at_global(pipe.top_mouth()))
	pipe.popped.connect(func(): piped = true; pip.clear_look(); pip.do_boing(); squash_ball(Vector2(1.2, 0.8)))
	lever = piece(preload("res://parts/lever.tscn"), LEVER_TRAY, LEVER_GOAL)
	lever.pressed.connect(func(): if state == State.RUNNING: gate.open())
	block = piece(preload("res://parts/block.tscn"), BLOCK_TRAY, row.centre(GAPS[0]))
	fan = piece(preload("res://parts/paddle-fan.tscn"), FAN_TRAY, FAN_GOAL)
	fan.blow_started.connect(_on_blow)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(BOAT_START + LeafBoat.POT_ON_BOAT)
	boat = LeafBoat.new()
	boat.setup(self, BOAT_START, BOAT_END, MOSS_AT + Vector2(0, -280))
	add_child(boat)
	move_child(boat, moss.get_index())
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x + 30, GROUND_Y - 240), Vector2(260, 480))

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
	piped = false
	stopped_at = -1
	sailed = false
	_blocked = 0.0
	_chain_started = false
	row.set_piece(GAPS[0], block if block.placed else null)
	if pipe.placed:
		pipe.arm(ball)
	if lever.placed:
		lever.arm(ball)
	if fan.placed:
		fan.arm(ball)

func _on_reset() -> void:
	super()
	pipe.disarm()
	lever.disarm()
	fan.disarm()

func _medium_process(delta: float) -> void:
	gate.show_rope(lever.placed)
	if state != State.RUNNING:
		return
	if not _chain_started and not ball.freeze \
			and absf(ball.position.y - (ROW_Y - 44.0)) < 70.0 and ball.position.x + 44.0 >= row.first_face_x() - 8.0:
		_chain_started = true
		ball.linear_velocity = LevelBase.fast(Vector2(-140, -40))
		moss.look_at_global(row.centre(SLOTS.size() - 1))
		row.topple()
	if not gate.opened and not ball.freeze and ball.linear_velocity.length() < 25.0 and ball.position.x > 800.0 \
			and ball.position.x < GATE_HINGE.x:
		_blocked += delta
	else:
		_blocked = 0.0

func _on_row_end(last: Node2D) -> void:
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
	if fan.placed:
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
	if stopped_at >= 0 or _blocked > 0.8:
		return true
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

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve57    (four faint spots: pipe, lever, block, fan: the whole chain)
# godot --headless --path game -- --autotest=fail57     (three in, no fan: Go waits; hint at the fan; add it; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["four faint spots", [pipe, lever, block, fan].all(func(p: DraggablePart): return p.target.faint)])
	if mode == "solve57":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["all four in", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(17.0)
		checks.append(["pipe, click, tok tok tok, whirr, sail: won", piped and lever.is_down and sailed and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "pipe_pop", "lever_click", "gate_creak", "block_tok_0", "fan_whirr", "box_whack", "moss_gulp", "jingle_win"])
	else:
		for p: DraggablePart in [pipe, lever, block]:
			test_drop(p, p.goal_pos)
		await wait(0.6)
		press_go()
		await wait(0.3)
		checks.append(["no fan: Go waits", state == State.EDIT])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the fan's faint spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == FAN_GOAL])
		test_drop(fan, FAN_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(17.0)
		checks.append(["with the fan it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["ui_denied", "fan_whirr", "moss_gulp"])
