extends MediumLevel
## Level 28 - Two Gaps. Two planks, three gaps that look alike. Two gaps are in the
## ball's road, stepping down from Pip's shelf to the honey; the third is in a lower
## shelf where the ball only goes when it has fallen through. Either plank fits any gap.
## Both road gaps bridged: the ball rolls all the way and knocks the pot to Moss.

const PIP_SHELF := [Vector2(40, 380), Vector2(420, 410)]
const MID_SHELF := [Vector2(740, 470), Vector2(1000, 480)]
const POT_SHELF := [Vector2(1320, 540), Vector2(1580, 550)]
const LOW_LEFT := [Vector2(540, 760), Vector2(860, 772)]
const LOW_RIGHT := [Vector2(1180, 800), Vector2(1480, 812)]
const GAP_A := Vector2(580, 433)
const GAP_B := Vector2(1160, 503)
const GAP_C := Vector2(1020, 795)
const PLANK_TRAYS := [Vector2(250, 1122), Vector2(600, 1122)]
const BALL_START := Vector2(330, 351)
const PIP_AT := Vector2(190, 400)
const POT_START := Vector2(1530, 501)
const MOSS_AT := Vector2(1740, GROUND_Y + 6)

var planks: Array[DraggablePart] = []

func _init() -> void:
	level_number = 28
	tray_rect = Rect2(40, 1060, 780, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(70, 405, 26, GROUND_Y - 405))
	post(Rect2(960, 490, 26, GROUND_Y - 490))
	post(Rect2(1540, 565, 26, GROUND_Y - 565))
	post(Rect2(570, 780, 26, GROUND_Y - 780))
	post(Rect2(1440, 825, 26, GROUND_Y - 825))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(MID_SHELF[0], MID_SHELF[1])
	shelf(POT_SHELF[0], POT_SHELF[1])
	shelf(LOW_LEFT[0], LOW_LEFT[1])
	shelf(LOW_RIGHT[0], LOW_RIGHT[1])
	for i in 2:
		planks.append(piece(preload("res://parts/plank.tscn"), PLANK_TRAYS[i], [GAP_A, GAP_B][i]))
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	for i in 2:
		planks[i].add_spot(self, [GAP_B, GAP_A][i])
		planks[i].add_spot(self, GAP_C)
	add_catch_area(Vector2(1720, GROUND_Y - 200), Vector2(400, 420))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.8, 1.15))
	return Vector2(780, -40)

## The planks are the same: any plank in each road gap will do.
func _covered(gap: Vector2) -> bool:
	return planks.any(func(p: DraggablePart): return p.placed and p.spot == gap)

func all_right() -> bool:
	return _covered(GAP_A) and _covered(GAP_B)

func hint_spot() -> Vector2:
	for gap in [GAP_A, GAP_B]:
		if not _covered(gap):
			return gap
	return Vector2.INF

func soak_pieces() -> Array:
	return [[planks[0], GAP_A], [planks[1], GAP_B]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve28   (planks swapped round still win)
# godot --headless --path game -- --autotest=fail28    (one in the low gap: falls through; reset; move it up, win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve28":
		await check_quiet_sparkle(checks)
		test_drop(planks[0], GAP_B + Vector2(30, -40))
		test_drop(planks[1], GAP_A + Vector2(-30, 40))
		await wait(0.6)
		checks.append(["either plank fits either gap", planks[0].spot == GAP_B and planks[1].spot == GAP_A and go_button.enabled])
		test_drop(planks[1], GAP_B)
		await wait(0.6)
		checks.append(["a plank dropped on a filled gap sends the other one back", planks[1].spot == GAP_B and not planks[0].placed])
		test_drop(planks[0], GAP_A)
		await wait(0.6)
		press_go()
		await wait_for_run(15.0)
		checks.append(["both road gaps bridged: level won", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "piece_back", "ui_go", "pip_strike", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		test_drop(planks[0], GAP_A)
		test_drop(planks[1], GAP_C + Vector2(20, 30))
		await wait(0.6)
		checks.append(["the low gap takes a plank too", planks[1].spot == GAP_C and go_button.enabled])
		var won := await run_it(15.0)
		checks.append(["through the second road gap: not won", not won])
		await check_reset(checks)
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the empty road gap", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == GAP_B])
		test_drop(planks[1], GAP_B)
		await wait(0.6)
		press_go()
		await wait_for_run(15.0)
		checks.append(["moved up, it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["jingle_fail", "moss_gulp"])
