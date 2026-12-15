extends HardLevel
## Level 53 - Two Balls. Pip has two balls this time. The first rolls past the lever,
## CLICK, the gate further along swings open, and the ball drops into the little pit
## and stays there, filling it. The second ball rolls up to Pip; he hits it too, and it
## rolls right over the first one, through the open gate, across the plank and into the
## honey pot, which tips down to Moss.

const PIP_SHELF := [Vector2(60, 400), Vector2(700, 420)]
const PIT_FLOOR := [Vector2(690, 512), Vector2(812, 512)]
const MID_SHELF := [Vector2(800, 421), Vector2(1150, 450)]
const POT_SHELF := [Vector2(1540, 486), Vector2(1730, 492)]
const BALL_START := Vector2(440, 370)
const BALL2_WAIT := Vector2(130, 361)
const PIP_AT := Vector2(270, 417)
const PIP_SHOT := Vector2(420, -20)
const LEVER_GOAL := Vector2(600, 387)
const LEVER_TRAY := Vector2(250, 1122)
const PLANK_GOAL := Vector2(1345, 486)
const PLANK_ROT := 0.092
const PLANK_TRAY := Vector2(520, 1122)
const GATE_HINGE := Vector2(1000, 266)
const POT_START := Vector2(1660, 436)
const POT_KNOCK := Vector2(260, -220)
const MOSS_AT := Vector2(1790, GROUND_Y + 6)

var lever: DraggablePart
var plank: DraggablePart
var gate: Gate
var ball1: RigidBody2D
var ball2: RigidBody2D
var _squash1: Node2D
var _sprite1: Sprite2D
var _squash2: Node2D
var _sprite2: Sprite2D
var _settle := 0.0
var _blocked := 0.0
var _over := false
## 1: the first ball is out; 2: the second ball is on its way.
var phase := 0
## For the checks.
var knocked := false

func _init() -> void:
	level_number = 53
	tray_rect = Rect2(40, 1060, 760, 126)
	run_limit = 18.0

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(676, 440, 26, GROUND_Y - 440))
	post(Rect2(800, 450, 26, GROUND_Y - 450))
	post(Rect2(1110, 475, 26, GROUND_Y - 475))
	post(Rect2(1036, 240, 26, 432 - 240 - 30))
	peg(1049, 255, GATE_HINGE.x - 6)
	post(Rect2(1580, 510, 26, GROUND_Y - 510))
	post(Rect2(1690, 515, 26, GROUND_Y - 515))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(PIT_FLOOR[0], PIT_FLOOR[1])
	shelf(MID_SHELF[0], MID_SHELF[1])
	shelf(Vector2(800, 421), Vector2(826, 421), 91.0)   # the pit's far wall
	shelf(POT_SHELF[0], POT_SHELF[1])
	gate = Gate.new()
	gate.position = GATE_HINGE
	add_child(gate)
	gate.add_rope(self, LEVER_GOAL + Vector2(40, 22))
	lever = piece(preload("res://parts/lever.tscn"), LEVER_TRAY, LEVER_GOAL)
	lever.pressed.connect(_on_lever)
	plank = piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_GOAL)
	plank.goal_rot = PLANK_ROT
	plank.target.rotation = PLANK_ROT
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	ball2 = add_ball(BALL2_WAIT)
	_squash2 = ball_squash
	_sprite2 = ball_sprite
	ball1 = add_ball(BALL_START)
	_squash1 = ball_squash
	_sprite1 = ball_sprite
	move_child(ball2, pip.get_index())   # the waiting ball rolls up behind Pip
	add_pot(POT_START)
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 220), Vector2(300, 400))

func _use(b: RigidBody2D) -> void:
	ball = b
	ball_squash = _squash1 if b == ball1 else _squash2
	ball_sprite = _sprite1 if b == ball1 else _sprite2

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	phase = 1
	knocked = false
	_settle = 0.0
	_blocked = 0.0
	_over = false
	if lever.placed:
		lever.arm(ball1)

func _on_reset() -> void:
	super()
	lever.disarm()

func _on_lever() -> void:
	if state != State.RUNNING:
		return
	gate.open()
	pip.do_cheer()

func _medium_process(delta: float) -> void:
	gate.show_rope(lever.placed)
	if state != State.RUNNING:
		return
	if phase == 1 and not ball1.freeze:
		var in_pit := ball1.position.x > 700.0 and ball1.position.x < 810.0 and ball1.position.y > 440.0
		_settle = _settle + delta if in_pit and ball1.linear_velocity.length() < 40.0 else 0.0
		if _settle > 0.4:
			phase = 2
			_second_shot()
	# the second ball rolls over the first one in the pit: keep it going (a ball
	# sitting on a ball can wedge against the pit's edge)
	if phase == 2 and not ball2.freeze and not _over and ball2.position.x > 680.0 \
			and ball2.linear_velocity.x < 300.0:
		ball2.linear_velocity.x = 300.0
	if phase == 2 and ball2.position.x > 850.0:
		_over = true
	if phase == 2 and not ball2.freeze and not gate.opened and ball2.linear_velocity.length() < 25.0 \
			and ball2.position.x > 820.0 and ball2.position.x < GATE_HINGE.x:
		_blocked += delta
	else:
		_blocked = 0.0
	if phase == 2 and not ball2.freeze and not knocked and ball2.position.distance_to(pot.position) < 100.0:
		knocked = true
		Audio.play("pot_clink")
		pot.linear_velocity = LevelBase.fast(POT_KNOCK)
		pot.angular_velocity = 3.0
		ball2.linear_velocity = LevelBase.fast(Vector2(-100, -40))

## The second ball rolls up to Pip, and he hits it too.
func _second_shot() -> void:
	_use(ball2)
	_run_time = 0.0
	var t := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(ball2, "position", BALL_START, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(ball2, "rotation", (BALL_START.x - BALL2_WAIT.x) / 44.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Audio.play("piece_back", -6.0)
	await t.finished
	if state != State.RUNNING:
		return
	sync_body(ball2)
	move_child(ball2, -1)
	await pip.do_shot()
	if state != State.RUNNING:
		return
	var impulse: Vector2 = _on_pip_hit()
	ball2.linear_velocity = Vector2.ZERO
	ball2.angular_velocity = 0.0
	LevelBase.unfreeze(ball2)
	ball2.apply_central_impulse(LevelBase.fast(impulse))

func _is_miss() -> bool:
	if phase < 2:
		return ball1.position.y > GROUND_Y - 120   # the first ball isn't the one that wins
	if ball2.freeze:
		return false
	return _blocked > 0.8 or super()

func _reset_props() -> void:
	gate.close()
	phase = 0
	if ball == ball2:
		_use(ball1)
	ball2.set_deferred("freeze", true)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(ball2, "position", BALL2_WAIT, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(ball2, "rotation", 0.0, 0.9)
	await super()
	if t.is_running():
		await t.finished
	ball2.linear_velocity = Vector2.ZERO
	ball2.angular_velocity = 0.0
	sync_body(ball2)
	move_child(ball2, pip.get_index())

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve53    (lever and plank: first ball clicks and fills the pit, second wins)
# godot --headless --path game -- --autotest=fail53     (no lever, run anyway: ball two stops at the gate; both balls go home; add it; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["a second ball waits behind Pip", ball2.position == BALL2_WAIT and ball == ball1])
	if mode == "solve53":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["lever and plank in", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(24.0)
		checks.append(["click, plop in the pit, second shot, over and through: won", lever.is_down and gate.opened and phase == 2 and knocked and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "pip_strike", "lever_click", "gate_creak", "pot_clink", "moss_gulp", "jingle_win"])
	else:
		test_drop(plank, PLANK_GOAL)
		await wait(0.5)
		press_go()
		await wait(0.3)
		checks.append(["no lever: Go waits", state == State.EDIT])
		start_run()   # run it anyway, to see the second ball stop at the shut gate
		await wait_for_run(24.0)
		checks.append(["no lever: the second ball stops at the shut gate", phase == 2 and not gate.opened and state != State.WON])
		await check_reset(checks)
		checks.append(["both balls back home", ball == ball1 and ball2.position.distance_to(BALL2_WAIT) < 2.0 and ball2.freeze])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the lever's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == LEVER_GOAL])
		test_drop(lever, LEVER_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(24.0)
		checks.append(["with the lever it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["ui_denied", "jingle_fail", "lever_click", "moss_gulp"])
