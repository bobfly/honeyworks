extends HardLevel
## Level 49 - Two Gates. Two levers, two gates along one road, and a plank. The first
## gate hangs right across Pip's shelf: the ball must click the first lever to get
## past it. Then over the plank to the far shelf, where the second lever opens the gate
## that holds the honey pot, and it hops out to Moss. Either lever fits either spot.

const PIP_SHELF := [Vector2(60, 400), Vector2(900, 430)]
const FAR_SHELF := [Vector2(1290, 445), Vector2(1660, 470)]
const BALL_START := Vector2(330, 370)
const PIP_AT := Vector2(170, 397)
const PIP_SHOT := Vector2(520, -20)
const LEVER_A := Vector2(470, 386)
const LEVER_B := Vector2(1390, 422)
const LEVER_TRAYS := [Vector2(210, 1122), Vector2(360, 1122)]
const PLANK_GOAL := Vector2(1095, 452)
const PLANK_TRAY := Vector2(620, 1122)
const GATE_A := Vector2(800, 265)
const GATE_B := Vector2(1640, 300)
const POT_START := Vector2(1560, 410)
const POT_OUT := Vector2(300, -260)
const MOSS_AT := Vector2(1770, GROUND_Y + 6)

var levers: Array[DraggablePart] = []
var plank: DraggablePart
var gate_a: Gate
var gate_b: Gate
var _blocked_t := 0.0
## For the checks.
var clicks := 0

func _init() -> void:
	level_number = 49
	tray_rect = Rect2(40, 1060, 800, 126)
	run_limit = 14.0

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(860, 455, 26, GROUND_Y - 455))
	post(Rect2(836, 240, 26, 430 - 240 - 30))
	peg(849, 255, GATE_A.x - 6)
	post(Rect2(1330, 470, 26, GROUND_Y - 470))
	post(Rect2(1676, 280, 26, GROUND_Y - 280))
	peg(1689, 290, GATE_B.x - 6)
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(FAR_SHELF[0], FAR_SHELF[1])
	gate_a = Gate.new()
	gate_a.position = GATE_A
	add_child(gate_a)
	gate_a.add_rope(self, LEVER_A + Vector2(40, 22))
	gate_b = Gate.new()
	gate_b.position = GATE_B
	add_child(gate_b)
	gate_b.add_rope(self, LEVER_B + Vector2(40, 22))
	for i in 2:
		var l := piece(preload("res://parts/lever.tscn"), LEVER_TRAYS[i], [LEVER_A, LEVER_B][i])
		l.pressed.connect(_on_lever.bind(l))
		levers.append(l)
	plank = piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_GOAL)
	plank.goal_rot = 0.0
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	levers[0].add_spot(self, LEVER_B)
	levers[1].add_spot(self, LEVER_A)
	faint_all()
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 220), Vector2(360, 440))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _covered(at: Vector2) -> bool:
	return levers.any(func(l: DraggablePart): return l.placed and l.spot == at)

func all_right() -> bool:
	return plank.placed_right() and _covered(LEVER_A) and _covered(LEVER_B)

func hint_spot() -> Vector2:
	if not _covered(LEVER_A):
		return LEVER_A
	if not plank.placed_right():
		return PLANK_GOAL
	if not _covered(LEVER_B):
		return LEVER_B
	return Vector2.INF

func soak_pieces() -> Array:
	return [[levers[0], LEVER_A], [levers[1], LEVER_B], [plank, PLANK_GOAL]]

func _medium_process(delta: float) -> void:
	gate_a.show_rope(_covered(LEVER_A))
	gate_b.show_rope(_covered(LEVER_B))
	if state == State.RUNNING and not gate_a.opened and not ball.freeze and ball.linear_velocity.length() < 25.0 \
			and ball.position.x > 600.0 and ball.position.x < 820.0:
		_blocked_t += delta
	else:
		_blocked_t = 0.0

func _on_run_started() -> void:
	super()
	clicks = 0
	_blocked_t = 0.0
	for l in levers:
		if l.placed:
			l.arm(ball)

func _on_reset() -> void:
	super()
	for l in levers:
		l.disarm()

func _on_lever(l: DraggablePart) -> void:
	if state != State.RUNNING:
		return
	clicks += 1
	if l.spot == LEVER_A:
		gate_a.open()
		return
	gate_b.open()
	await Delay.on(self, 0.25)
	if state != State.RUNNING:
		return
	pot.linear_velocity = LevelBase.fast(POT_OUT)
	pot.angular_velocity = 2.0
	pip.do_cheer()

func _is_miss() -> bool:
	if _blocked_t > 0.8:
		return true
	return super()

func _reset_props() -> void:
	gate_a.close()
	gate_b.close()
	await super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve49    (two levers either way round, plank: click, click, win)
# godot --headless --path game -- --autotest=fail49     (both levers on the far spot side... one moved to the wrong place: the
#                                                        first gate stays shut; fix it; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve49":
		await check_quiet_sparkle(checks)
		test_drop(levers[1], LEVER_A + Vector2(30, 30))
		test_drop(levers[0], LEVER_B + Vector2(-30, 30))
		test_drop(plank, PLANK_GOAL + Vector2(20, 40))
		await wait(0.6)
		checks.append(["levers either way round, plank across", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(16.0)
		checks.append(["click, creak, across, click, creak: won", clicks == 2 and gate_a.opened and gate_b.opened and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "lever_click", "gate_creak", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(levers[0], LEVER_B)
		test_drop(plank, PLANK_GOAL)
		await wait(0.6)
		checks.append(["two pieces: Go waits", not go_button.enabled])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the first lever's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == LEVER_A])
		test_drop(levers[1], LEVER_A)
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["both levers in: it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["lever_click", "gate_creak", "moss_gulp"])
