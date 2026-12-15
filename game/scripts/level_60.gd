extends HardLevel
## Level 60 - Grand Finale. The last one: two pots, a big golden star and confetti.
## Pip's shelf has a gap: the plank bridges it. The ball rolls across, past the lever's
## knob: CLICK, the gate on the high shelf swings up and the first pot hops out to Moss
## (gulp!). The ball rolls on, off the shelf's end, down onto the belt, which carries it
## up to the second pot: clink, and down it goes to Moss too. A springboard in the
## toolbox too, which isn't needed (its faint spot is on the grass).

const PIP_SHELF := [Vector2(60, 360), Vector2(470, 382)]
const PIP_SHELF_B := [Vector2(650, 391), Vector2(820, 400)]
const PLANK_GOAL := Vector2(560, 404)
const PLANK_ROT := 0.0526
const PLANK_TRAY := Vector2(220, 1122)
const SPRING_SPOT := Vector2(300, GROUND_Y - 85)
const SPRING_TRAY := Vector2(820, 1124)
const POT2_SHELF := [Vector2(1340, 330), Vector2(1600, 360)]
const POT_SHELF := [Vector2(1185, 712), Vector2(1560, 732)]
const BALL_START := Vector2(330, 340)
const PIP_AT := Vector2(170, 365)
const PIP_SHOT := Vector2(420, -20)
const LEVER_GOAL := Vector2(740, 366)
const LEVER_TRAY := Vector2(440, 1122)
const BELT_GOAL := Vector2(1010, 790)
const BELT_ROT := -0.38
const BELT_TRAY := Vector2(640, 1122)
const POT2_START := Vector2(1520, 302)
const GATE_HINGE := Vector2(1612, 196)
const POT2_OUT := Vector2(300, -260)
const POT_START := Vector2(1490, 672)
const POT_KNOCK := Vector2(260, -200)
const MOSS_AT := Vector2(1770, GROUND_Y + 6)

var plank: DraggablePart
var lever: DraggablePart
var belt: DraggablePart
var spring: DraggablePart
var gate: Gate
## For the checks.
var gate_opened := false
var carried := false
var knocked := false

func _init() -> void:
	level_number = 60
	tray_rect = Rect2(40, 1060, 920, 126)
	run_limit = 14.0

func _build_level() -> void:
	post(Rect2(90, 390, 26, GROUND_Y - 390))
	post(Rect2(430, 405, 26, GROUND_Y - 405))
	post(Rect2(670, 415, 26, GROUND_Y - 415))
	post(Rect2(780, 425, 26, GROUND_Y - 425))
	post(Rect2(997, 830, 26, GROUND_Y - 830))
	post(Rect2(1220, 737, 26, GROUND_Y - 737))
	post(Rect2(1520, 757, 26, GROUND_Y - 757))
	post(Rect2(1380, 355, 26, 712 - 355 - 20))
	post(Rect2(1668, 176, 26, 360 - 176 + 40))
	peg(1681, 186, GATE_HINGE.x - 6)
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(PIP_SHELF_B[0], PIP_SHELF_B[1])
	shelf(POT2_SHELF[0], POT2_SHELF[1])
	shelf(POT_SHELF[0], POT_SHELF[1])
	gate = Gate.new()
	gate.position = GATE_HINGE
	add_child(gate)
	gate.add_rope(self, LEVER_GOAL + Vector2(40, 22))
	plank = piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_GOAL)
	plank.goal_rot = PLANK_ROT
	lever = piece(preload("res://parts/lever.tscn"), LEVER_TRAY, LEVER_GOAL)
	lever.pressed.connect(_on_lever)
	belt = piece(preload("res://parts/belt.tscn"), BELT_TRAY, BELT_GOAL)
	belt.goal_rot = BELT_ROT
	belt.target.rotation = BELT_ROT
	belt.carried.connect(func(): carried = true)
	spring = piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_SPOT, false)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot2(POT2_START)
	add_pot(POT_START)
	add_pieces()
	plank.target.rotation = PLANK_ROT
	big_star()
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 240), Vector2(340, 480))
	catch_pot2()

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	gate_opened = false
	carried = false
	knocked = false
	if lever.placed:
		lever.arm(ball)
	if belt.placed:
		belt.arm(ball)

func _on_reset() -> void:
	super()
	lever.disarm()
	belt.disarm()

func _on_lever() -> void:
	if state != State.RUNNING:
		return
	gate_opened = true
	gate.open()
	await Delay.on(self, 0.25)
	if state != State.RUNNING:
		return
	launch_pot2(POT2_OUT)
	pip.do_cheer()

func _medium_process(_delta: float) -> void:
	gate.show_rope(lever.placed)
	if state == State.RUNNING and carried and not knocked and not ball.freeze \
			and ball.position.distance_to(pot.position) < 100.0:
		knocked = true
		Audio.play("pot_clink")
		pot.linear_velocity = LevelBase.fast(POT_KNOCK)
		pot.angular_velocity = 3.0
		ball.linear_velocity = LevelBase.fast(Vector2(-100, -40))

func _on_catch(body: Node) -> void:
	if body == pot and not pot2_eaten:
		return   # the second pot waits for the first (it can't, in practice: the gate opens first)
	super(body)

func _is_miss() -> bool:
	if pot2_missed():
		return true
	return super()

func _reset_props() -> void:
	gate.close()
	await reset_pot2()
	await super()

func _on_won() -> void:
	confetti_win()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve60    (plank, lever, belt; springboard left over: two pots, big star, confetti)
# godot --headless --path game -- --autotest=fail60     (lever, belt and the spare, no plank: the ball drops in the gap; hint at it; add it; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve60":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["plank, lever and belt in, the springboard left over", all_right() and not spring.placed and go_button.enabled])
		press_go()
		await wait_for_run(16.0)
		checks.append(["across, CLICK, gate pot, belt pot: both eaten, won", gate_opened and pot2_eaten and carried and knocked and state == State.WON])
		await wait(4.5)
		checks.append(["big star and confetti", star.size == 1.5 and confetti_shown == 1])
		check_sounds(checks, ["piece_snap", "ui_go", "lever_click", "gate_creak", "belt_whirr", "pot_clink", "moss_gulp", "jingle_win"])
	else:
		test_drop(lever, LEVER_GOAL)
		test_drop(belt, BELT_GOAL)
		test_drop(spring, SPRING_SPOT)
		await wait(0.5)
		var won := await run_it(16.0)
		checks.append(["no plank: the ball drops into the gap, not won", not gate_opened and not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the gap", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == PLANK_GOAL])
		test_drop(plank, PLANK_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["with the plank it wins (the springboard just sits there)", pot2_eaten and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "lever_click", "moss_gulp"])
