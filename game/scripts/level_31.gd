extends MediumLevel
## Level 31 - Lever Up High. The lever's spot is up on a high shelf the ball can't roll
## to. Pip's tail springboard on the grass boings the ball up there; it rolls past the
## lever's knob, CLICK, and the rope opens the gate on the honey shelf: the pot slides
## out to Moss. Both pieces are needed.

const PIP_SHELF := [Vector2(60, 400), Vector2(580, 440)]
const HIGH_SHELF := [Vector2(880, 300), Vector2(1300, 320)]
const POT_SHELF := [Vector2(1480, 620), Vector2(1680, 650)]
const BALL_START := Vector2(440, 383)
const PIP_AT := Vector2(270, 423)
const SPRING_GOAL := Vector2(740, GROUND_Y - 85)
const SPRING_TRAY := Vector2(250, 1124)
const LEVER_GOAL := Vector2(1050, 279)
const LEVER_TRAY := Vector2(520, 1122)
const UP_APEX := Vector2(870, 150)
const POT_START := Vector2(1614, 581)
const GATE_HINGE := Vector2(1702, 492)
const MOSS_AT := Vector2(1790, GROUND_Y + 6)
const POT_OUT := Vector2(150, -360)

var spring: DraggablePart
var lever: DraggablePart
var gate: Gate
## For the checks.
var boinged := false
var gate_opened := false

func _init() -> void:
	level_number = 31
	tray_rect = Rect2(40, 1060, 640, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(1260, 335, 26, GROUND_Y - 335))
	post(Rect2(1500, 640, 26, GROUND_Y - 640))
	post(Rect2(1748, 470, 26, GROUND_Y - 470))
	peg(1761, 480, GATE_HINGE.x - 6)
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(HIGH_SHELF[0], HIGH_SHELF[1])
	shelf(POT_SHELF[0], POT_SHELF[1])
	gate = Gate.new()
	gate.position = GATE_HINGE
	add_child(gate)
	gate.add_rope(self, LEVER_GOAL + Vector2(40, 22))
	spring = piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL)
	spring.boinged.connect(_on_boing)
	lever = piece(preload("res://parts/lever.tscn"), LEVER_TRAY, LEVER_GOAL)
	lever.pressed.connect(_on_lever)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x + 10, GROUND_Y - 190), Vector2(300, 380))   # clear of the pot at its start

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.8, 1.15))
	return Vector2(420, -40)

func _on_piece_placed(p: DraggablePart) -> void:
	super(p)
	gate.show_rope(lever.placed)

func _medium_process(_delta: float) -> void:
	gate.show_rope(lever.placed)

func _on_run_started() -> void:
	super()
	boinged = false
	gate_opened = false
	if spring.placed:
		spring.arm(ball, UP_APEX)
	if lever.placed:
		lever.arm(ball)

func _on_reset() -> void:
	super()
	spring.disarm()
	lever.disarm()

func _reset_props() -> void:
	gate.close()
	await super()

func _on_boing() -> void:
	boinged = true
	squash_ball(Vector2(1.25, 0.72))
	pip.do_boing()

func _on_lever() -> void:
	if state != State.RUNNING:
		return
	gate_opened = true
	gate.open()
	await Delay.on(self, 0.25)
	if state != State.RUNNING:
		return
	pot.linear_velocity = LevelBase.fast(POT_OUT)
	pot.angular_velocity = 2.0
	pip.do_cheer()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve31    (both in: boing up, click, gate, win)
# godot --headless --path game -- --autotest=fail31a    (lever only: the ball can't get up there; add the springboard, win)
# godot --headless --path game -- --autotest=fail31b    (springboard only: up and along, the gate stays shut; add the lever, win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve31":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["both pieces in", spring.placed and lever.placed and go_button.enabled])
		press_go()
		await wait_for_run(15.0)
		checks.append(["boing, click, creak: level won", boinged and lever.is_down and gate_opened and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "tail_boing", "lever_click", "gate_creak", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		var have: DraggablePart = lever if mode == "fail31a" else spring
		var add: DraggablePart = spring if mode == "fail31a" else lever
		test_drop(have, have.goal_pos)
		await wait(0.6)
		var won := await run_it(15.0)
		checks.append(["one piece only: the gate stays shut, not won", not gate_opened and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the missing piece's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == add.goal_pos])
		test_drop(add, add.goal_pos)
		await wait(0.6)
		press_go()
		await wait_for_run(15.0)
		checks.append(["with both it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "lever_click", "moss_gulp"])
