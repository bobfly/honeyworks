extends LevelBase
## Level 13 - Four-Piece Puzzle. The first level with four pieces, and a surprise at the
## end: Pip, turned round, sends the ball left over a plank bridge, down the ramp into
## the slingshot; TWANG, it flies up onto the high shelf and boops a row of blocks; tok,
## tok, tok, the last block pushes the POT off the end, the pot lands on Pip's tail
## springboard and BOINGs up onto Moss's big rock. No hint hand; a quiet sparkle.

const HINT_SPARKLE_AFTER := 20.0

const PIP_SHELF := [Vector2(1120, 740), Vector2(1450, 740)]
const RAMP := [Vector2(330, 1012), Vector2(780, 760)]
const HIGH_SHELF := [Vector2(700, 330), Vector2(1505, 330)]
const ROW_Y := 330.0
const SLOTS := [950, 1035, 1120, 1205, 1290]
const GAP := 3
## A little wooden pit under the plank's gap: without the bridge the ball drops in.
const PIT := Rect2(880, 900, 290, 140)
const PIP_AT := Vector2(1360, 748)      # facing left
const BALL_START := Vector2(1170, 696)
const PIP_SHOT := Vector2(-300, -10)
const POT_START := Vector2(1480, 274)
const POT_PUSH := Vector2(130, -140)
## Moss sits on a big round rock: centre x, half width, height.
const ROCK := Vector3(1790, 190, 300)

const PLANK_GOAL := Vector2(950, 770)
const PLANK_ROT := -0.06
const PLANK_TRAY := Vector2(230, 1122)
const SLING_GOAL := Vector2(200, GROUND_Y - 120)
const SLING_TRAY := Vector2(520, 1122)
const BLOCK_TRAY := Vector2(660, 1122)
const SPRING_GOAL := Vector2(1560, GROUND_Y - 85)
const SPRING_TRAY := Vector2(800, 1124)
const SNAP_DISTANCE := 170.0
const FLING_APEX := Vector2(610, 120)
## The pot's flight off Pip's tail, up onto the rock.
const POT_APEX := Vector2(1700, 420)

var plank: DraggablePart
var sling: DraggablePart
var block: DraggablePart
var spring: DraggablePart
var row: DominoRow
var hint_sparkle: Sprite2D
var _since_progress := 0.0
var _sparkle_tween: Tween
var _pip_turn: Tween
var _chain_started := false
## For the checks.
var flung := false
var stopped_at := -1
var pot_boinged := false

func _init() -> void:
	level_number = 13
	tray_rect = Rect2(40, 1060, 860, 126)
	run_limit = 16.0

func _build_level() -> void:
	post(Rect2(SLING_GOAL.x - 14, GROUND_Y - 34, 28, 34))
	post(Rect2(1160, 765, 26, GROUND_Y - 765))
	post(Rect2(1410, 765, 26, GROUND_Y - 765))
	post(Rect2(720, 355, 26, GROUND_Y - 355))
	post(Rect2(1450, 355, 26, 740 - 355))
	# the pit: two short walls and a floor plank
	post(Rect2(PIT.position.x, PIT.position.y, 26, PIT.size.y))
	post(Rect2(PIT.end.x - 26, PIT.position.y, 26, PIT.size.y))
	for x in [PIT.position.x, PIT.end.x - 26]:
		static_poly(PackedVector2Array([Vector2(x, PIT.position.y), Vector2(x + 26, PIT.position.y),
			Vector2(x + 26, GROUND_Y), Vector2(x, GROUND_Y)]), Color(0, 0, 0, 0))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(RAMP[0], RAMP[1])
	shelf(HIGH_SHELF[0], HIGH_SHELF[1])
	rock(ROCK.x, ROCK.y, ROCK.z)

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

	plank = add_piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_GOAL, SNAP_DISTANCE, false)
	plank.goal_rot = PLANK_ROT
	sling = add_piece(preload("res://parts/slingshot.tscn"), SLING_TRAY, SLING_GOAL, SNAP_DISTANCE, false)
	sling.flung.connect(_on_flung)
	block = add_piece(preload("res://parts/block.tscn"), BLOCK_TRAY, row.centre(GAP), SNAP_DISTANCE, false)
	spring = add_piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL, SNAP_DISTANCE, false)
	spring.boinged.connect(_on_pot_boing)
	add_pip(PIP_AT, false)
	add_moss(Vector2(ROCK.x, GROUND_Y - ROCK.z + 6))
	add_ball(BALL_START)
	add_pot(POT_START)
	for p in [plank, sling, block, spring]:
		add_child(p)
	plank.target.rotation = PLANK_ROT
	add_catch_area(Vector2(ROCK.x + 30, GROUND_Y - ROCK.z - 220), Vector2(220, 340))
	for p in [plank, sling, block, spring]:
		p.add_sparkles_to(self)

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	_stop_sparkle()
	flung = false
	stopped_at = -1
	pot_boinged = false
	_chain_started = false
	if sling.placed:
		sling.arm(ball, FLING_APEX)
	if spring.placed:
		spring.arm(pot, POT_APEX)

func _on_reset() -> void:
	sling.disarm()
	spring.disarm()
	_since_progress = 0.0
	_turn_pip(false)

func _on_piece_placed(piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()
	if piece == block:
		row.set_piece(GAP, block)

func pick_up(piece: DraggablePart, p: Vector2) -> void:
	if piece == block:
		row.set_piece(GAP, null)
	super(piece, p)

## TWANG: up to the high shelf. Pip spins round to watch.
func _on_flung() -> void:
	flung = true
	squash_ball(Vector2(0.75, 1.25))
	await Delay.on(self, 0.35)
	if state == State.RUNNING:
		_turn_pip(true)

func _turn_pip(round_: bool) -> void:
	if _pip_turn:
		_pip_turn.kill()
	var sx := absf(pip.scale.x) * (-1.0 if round_ else 1.0)
	_pip_turn = create_tween()
	_pip_turn.tween_property(pip, "scale:x", sx, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## The last block pushes the pot off the end of the shelf.
func _on_row_end(_last: Node2D) -> void:
	Audio.play("block_clonk")
	pot.linear_velocity = LevelBase.fast(POT_PUSH)
	pot.angular_velocity = 2.0
	moss.look_at_global(SPRING_GOAL)

## BOING - but it's the POT this time! Pip's extra-surprised eep.
func _on_pot_boing() -> void:
	pot_boinged = true
	moss.clear_look()
	pip.do_boing()

func _is_miss() -> bool:
	if stopped_at >= 0:
		return true
	if not flung:
		var in_pit := ball.position.x > PIT.position.x and ball.position.x < PIT.end.x and ball.position.y > PIT.position.y
		return not ball.freeze and (ball.position.x < 140.0 or in_pit)
	return pot.position.y > GROUND_Y - 80 or (_run_time > 4.0 and not _chain_started and ball.position.y > GROUND_Y - 120)

func _reset_props() -> void:
	moss.clear_look()
	await row.stand_up()
	await super()

func _level_process(delta: float) -> void:
	if state == State.RUNNING and flung and not _chain_started and not ball.freeze \
			and absf(ball.position.y - (ROW_Y - 44.0)) < 70.0 and ball.position.x + 44.0 >= row.first_face_x() - 8.0:
		_chain_started = true
		ball.linear_velocity = LevelBase.fast(Vector2(-140, -40))
		row.topple()
	if HINT_SPARKLE_AFTER <= 0.0 or state != State.EDIT or held != null or all_placed():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

func _blink_sparkle() -> void:
	var missing: DraggablePart = null
	for p in [plank, sling, block, spring]:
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
	return [[plank, PLANK_GOAL], [sling, SLING_GOAL], [block, row.centre(GAP)], [spring, SPRING_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve13   (wrong spot slides back, sloppy drops snap; expects a win)
# godot --headless --path game -- --autotest=fail13a   (no plank: into the pit)     fail13b (no slingshot: to the corner)
# godot --headless --path game -- --autotest=fail13c   (no block: the row stops)    fail13d (no springboard: the pot on the grass)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint hand at the start", hint_sparkle.modulate.a == 0.0])
	var missing: DraggablePart = null
	if mode == "solve13":
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the plank's spot first", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == PLANK_GOAL])
		test_drop(spring, SLING_GOAL)
		await wait(0.7)
		checks.append(["springboard on the slingshot's stake slides back", not spring.placed])
		for p: Array in soak_pieces():
			test_drop(p[0], p[1] + Vector2(50, -40))
		await wait(0.6)
		checks.append(["sloppy drops of all four snap in", plank.placed and sling.placed and block.placed and spring.placed])
		press_go()
	else:
		missing = {"fail13a": plank, "fail13b": sling, "fail13c": block, "fail13d": spring}[mode]
		for p: Array in soak_pieces():
			if p[0] != missing:
				test_drop(p[0], p[1])
		await wait(0.6)
		start_run()
	var waited := await wait_for_run(20.0)
	var won := state == State.WON
	if mode == "solve13":
		checks.append(["flung, the row fell, the POT boinged", flung and _chain_started and stopped_at < 0 and pot_boinged])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["the big button shows (arrow on, or play again on the last level)", again_button.visible and again_button.icon == expected_again_icon()])
		check_sounds(checks, ["hint_twinkle", "piece_back", "piece_snap", "ui_go", "pip_strike", "sling_twang",
			"block_tok_0", "block_clonk", "tail_boing", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["not won", not won])
		checks.append(["the chain stopped at the missing piece", {"fail13a": not flung, "fail13b": not flung,
			"fail13c": stopped_at == GAP, "fail13d": _chain_started and not pot_boinged}[mode]])
		await wait(4.0)
		checks.append(["ball and pot back, blocks upright", state == State.EDIT and ball.position.distance_to(BALL_START) < 2.0
			and pot.position.distance_to(pot_start) < 2.0 and row.blocks.all(func(b): return b == null or absf(b.rotation) < 0.001)])
		test_drop(missing, missing.goal_pos)
		await wait(0.6)
		press_go()
		await wait_for_run(20.0)
		checks.append(["then adding the missing piece wins", state == State.WON])
		await wait(2.2)
		check_sounds(checks, ["jingle_fail", "moss_hmm", "moss_gulp"])
