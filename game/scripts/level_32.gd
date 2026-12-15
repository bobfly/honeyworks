extends MediumLevel
## Level 32 - Two Honey Pots. Two pots for Moss from one shot. The ball rolls over the
## plank and nudges the first pot off its shelf: it drops on Pip's springboard, BOING,
## and flies to Moss (gulp). The ball drops after it, BOING, up onto the high shelf,
## boops a row of three blocks and the last one tips the second pot down to Moss
## (gulp again, and a big burp). Three pieces: plank, springboard, block.

const PIP_SHELF := [Vector2(60, 400), Vector2(580, 440)]
const MID_SHELF := [Vector2(900, 500), Vector2(1240, 530)]
const HIGH_SHELF := [Vector2(1460, 330), Vector2(1800, 330)]
const ROW_Y := 330.0
const SLOTS := [1580, 1650, 1720]
const GAP := 1
const BALL_START := Vector2(440, 383)
const PIP_AT := Vector2(270, 423)
const PIP_SHOT := Vector2(780, -40)
const PLANK_GOAL := Vector2(740, 463)
const PLANK_TRAY := Vector2(250, 1122)
const SPRING_GOAL := Vector2(1330, GROUND_Y - 85)
const SPRING_TRAY := Vector2(520, 1124)
const BLOCK_TRAY := Vector2(720, 1122)
const POT_A_START := Vector2(1170, 467)
const POT_A_APEX := Vector2(1640, 480)
const BALL_APEX := Vector2(1470, 180)
const POT_START := Vector2(1790, 274)
const POT_KNOCK := Vector2(170, -150)
const MOSS_AT := Vector2(1770, GROUND_Y + 6)

var plank: DraggablePart
var spring: DraggablePart
var block: DraggablePart
var row: DominoRow
var pot_a: RigidBody2D
var _pot_a_wobble: Node2D
var _chain_started := false
var _pot_a_nudged := false
## For the checks.
var pot_a_eaten := false
var stopped_at := -1

func _init() -> void:
	level_number = 32
	tray_rect = Rect2(40, 1060, 800, 126)
	run_limit = 14.0

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(930, 525, 26, GROUND_Y - 525))
	post(Rect2(1200, 555, 26, GROUND_Y - 555))
	post(Rect2(1760, 355, 26, GROUND_Y - 355))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(MID_SHELF[0], MID_SHELF[1])
	shelf(HIGH_SHELF[0], HIGH_SHELF[1])
	row = DominoRow.new(self, ROW_Y, SLOTS, [GAP])
	row.push_x = POT_START.x - 50.0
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
	plank = piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_GOAL)
	spring = piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL)
	spring.boinged.connect(_on_boing)
	block = piece(preload("res://parts/block.tscn"), BLOCK_TRAY, row.centre(GAP))
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	_add_pot_a()
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 240), Vector2(300, 480))
	catch_area.body_entered.connect(_on_pot_a_caught)

## The first pot: the same pot picture, its own body.
func _add_pot_a() -> void:
	pot_a = RigidBody2D.new()
	pot_a.position = POT_A_START
	pot_a.mass = 0.3
	pot_a.physics_material_override = material(0.6, 0.1)
	pot_a.freeze = true
	pot_a.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	var ps := CollisionPolygon2D.new()
	ps.polygon = PackedVector2Array([Vector2(-50, -36), Vector2(50, -36), Vector2(42, 56), Vector2(-42, 56)])
	pot_a.add_child(ps)
	_pot_a_wobble = Node2D.new()
	_pot_a_wobble.position = Vector2(0, 56)
	pot_a.add_child(_pot_a_wobble)
	var s := sprite("res://art/honey-pot.svg", 0.8)
	s.position = Vector2(0, -60)
	_pot_a_wobble.add_child(s)
	add_child(pot_a)

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_piece_placed(p: DraggablePart) -> void:
	super(p)
	row.set_piece(GAP, block if block.placed else null)

func pick_up(p: DraggablePart, at: Vector2) -> void:
	super(p, at)
	row.set_piece(GAP, block if block.placed else null)

# ---------- the run ----------

func _on_run_started() -> void:
	super()
	_chain_started = false
	_pot_a_nudged = false
	pot_a_eaten = false
	stopped_at = -1
	row.set_piece(GAP, block if block.placed else null)
	if spring.placed:
		spring.arm(pot_a, POT_A_APEX)

func _medium_process(_delta: float) -> void:
	if state != State.RUNNING or ball.freeze:
		return
	# the ball nudges the first pot: clink, and it slides off the end
	if not _pot_a_nudged and ball.position.x + 44.0 >= pot_a.position.x - 54.0 \
			and absf(ball.position.y - pot_a.position.y) < 90.0:
		_pot_a_nudged = true
		Audio.play("pot_clink")
		LevelBase.unfreeze(pot_a)
		pot_a.linear_velocity = LevelBase.fast(Vector2(250, -60))
		pot_a.angular_velocity = 1.2
		ball.linear_velocity *= 0.12   # clink: the ball nearly stops, then rolls on after the pot
	if not _chain_started and absf(ball.position.y - (ROW_Y - 44.0)) < 70.0 \
			and ball.position.x + 44.0 >= row.first_face_x() - 8.0:
		_chain_started = true
		ball.linear_velocity = Vector2.ZERO   # boop: it stops by the first block
		ball.angular_velocity = 0.0
		moss.look_at_global(row.centre(SLOTS.size() - 1))
		row.topple()

## The springboard boings the pot first, then gets ready for the ball.
func _on_boing() -> void:
	pip.do_boing()
	if spring.ball == pot_a:
		await Delay.on(self, 0.22)
		if state == State.RUNNING:
			spring.arm(ball, BALL_APEX)
	else:
		squash_ball(Vector2(1.25, 0.72))

func _on_pot_a_caught(body: Node) -> void:
	if body != pot_a or state != State.RUNNING or pot_a_eaten or pot_a.position.y > GROUND_Y - 120.0:
		return
	pot_a_eaten = true
	pot_a.set_deferred("freeze", true)
	var t := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(pot_a, "position", moss.catch_point_global(), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(pot_a, "rotation", 0.0, 0.25)
	t.chain().tween_callback(pot_a.hide)
	moss.catch_and_eat()

## The last block tips the second pot down to Moss.
func _on_row_end(_last: Node2D) -> void:
	Audio.play("block_clonk")
	pot.linear_velocity = LevelBase.fast(POT_KNOCK)
	pot.angular_velocity = 1.5
	moss.clear_look()

func _is_miss() -> bool:
	if stopped_at >= 0:
		return true
	if _pot_a_nudged and not pot_a_eaten and pot_a.position.y > GROUND_Y - 90.0:
		return true
	return super()

func _reset_props() -> void:
	moss.clear_look()
	await row.stand_up()
	pot_a.set_deferred("freeze", true)
	await get_tree().physics_frame
	pot_a.position = POT_A_START
	pot_a.rotation = 0.0
	pot_a.linear_velocity = Vector2.ZERO
	pot_a.angular_velocity = 0.0
	pot_a.show()
	sync_body(pot_a)
	await super()

func _on_reset() -> void:
	super()
	spring.disarm()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve32    (all three in: two pots, two gulps, win)
# godot --headless --path game -- --autotest=fail32a    (no springboard: the pot and ball drop on the grass; add it, win)
# godot --headless --path game -- --autotest=fail32b    (no block: Moss gets the first pot, the row stops; add it, win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve32":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["three pieces in", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(18.0)
		checks.append(["first pot eaten, then the second: level won", pot_a_eaten and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "pot_clink", "tail_boing", "block_tok_0", "block_clonk", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		var skip: DraggablePart = spring if mode == "fail32a" else block
		for p: DraggablePart in [plank, spring, block]:
			if p != skip:
				test_drop(p, p.goal_pos)
		await wait(0.6)
		var won := await run_it(18.0)
		if mode == "fail32a":
			checks.append(["no springboard: nothing reaches Moss", not pot_a_eaten and not won])
		else:
			checks.append(["no block: one pot eaten, the row stops, not won", pot_a_eaten and stopped_at == GAP and not won])
		await check_reset(checks)
		checks.append(["the first pot is back on its shelf", pot_a.visible and pot_a.position.distance_to(POT_A_START) < 2.0])
		test_drop(skip, skip.goal_pos)
		await wait(0.6)
		press_go()
		await wait_for_run(18.0)
		checks.append(["with all three it wins", pot_a_eaten and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "tail_boing", "moss_gulp"])
