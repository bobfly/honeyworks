extends MediumLevel
## Level 29 - Lever Gate. A new piece, the lever. The honey pot waits on a sloping shelf
## behind a little wooden gate; a rope hangs from the gate. Put the lever on its spot on
## Pip's shelf (the rope's end ties on): the ball rolls past its knob, CLICK, the arm
## goes down, the rope pulls tight, the gate swings up (creak) and the pot slides out
## into Moss's paws. No lever: the ball rolls off the end and the gate stays shut.

const PIP_SHELF := [Vector2(60, 400), Vector2(900, 440)]
const POT_SHELF := [Vector2(1180, 560), Vector2(1560, 600)]
const BALL_START := Vector2(400, 371)
const PIP_AT := Vector2(230, 418)
const LEVER_GOAL := Vector2(640, 398)
const LEVER_TRAY := Vector2(300, 1122)
const POT_START := Vector2(1446, 532)
const GATE_HINGE := Vector2(1532, 430)
const MOSS_AT := Vector2(1745, GROUND_Y + 6)
## The pot slides out of the open gate and hops to Moss.
const POT_OUT := Vector2(300, -260)

var lever: DraggablePart
var gate: Gate
## For the checks.
var gate_opened := false

func _init() -> void:
	level_number = 29
	tray_rect = Rect2(40, 1060, 520, 126)
	run_limit = 10.0

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(860, 455, 26, GROUND_Y - 455))
	post(Rect2(1220, 585, 26, GROUND_Y - 585))
	post(Rect2(1590, 400, 26, GROUND_Y - 400))
	peg(1603, 418, GATE_HINGE.x - 6)
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(POT_SHELF[0], POT_SHELF[1])
	gate = Gate.new()
	gate.position = GATE_HINGE
	add_child(gate)
	gate.add_rope(self, LEVER_GOAL + Vector2(40, 22))
	lever = piece(preload("res://parts/lever.tscn"), LEVER_TRAY, LEVER_GOAL)
	lever.pressed.connect(_on_lever)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 220), Vector2(380, 440))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.8, 1.15))
	return Vector2(560, -30)

func _on_piece_placed(p: DraggablePart) -> void:
	super(p)
	gate.show_rope(lever.placed)

func _medium_process(_delta: float) -> void:
	gate.show_rope(lever.placed)

func _on_run_started() -> void:
	super()
	gate_opened = false
	if lever.placed:
		lever.arm(ball)

func _on_reset() -> void:
	super()
	lever.disarm()

func _reset_props() -> void:
	gate.close()
	await super()

## CLICK, creak: the gate swings up, the pot slides out to Moss. Pip cheers.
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
# godot --headless --path game -- --autotest=solve29   (lever on its spot: click, gate opens, pot to Moss)
# godot --headless --path game -- --autotest=fail29    (no lever: the gate stays shut; then add it and win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve29":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["the lever snaps onto Pip's shelf, the rope shows", lever.placed and gate._rope.visible and go_button.enabled])
		press_go()
		await wait_for_run(12.0)
		checks.append(["click, the gate opens, the pot goes to Moss: level won", lever.is_down and gate_opened and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "pip_strike", "lever_click", "gate_creak", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		start_run()
		await wait_for_run(12.0)
		checks.append(["no lever: the gate stays shut, not won", not gate_opened and state != State.WON])
		await check_reset(checks)
		test_drop(lever, LEVER_GOAL + Vector2(30, 40))
		await wait(0.5)
		press_go()
		await wait_for_run(12.0)
		checks.append(["then the lever wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "lever_click", "gate_creak", "moss_gulp"])
