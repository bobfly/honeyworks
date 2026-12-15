extends LevelBase
## Level 03 - Honey Seesaw. Two planks, the same plank the child already knows. One
## bridges the gap (known); the other, laid over the round rock, is a seesaw with its
## far end tucked under the honey pot. The ball thumps the near end and the pot flies
## up and over into Moss's paws. The planks are identical: either one goes in either
## spot. No hint hand; one quiet sparkle after a while, like level 02.

## Seconds without a correct placement before the sparkle blinks (0 = never).
const HINT_SPARKLE_AFTER := 20.0

const START_SHELF := [Vector2(60, 400), Vector2(580, 440)]
const MIDDLE_SHELF := [Vector2(900, 500), Vector2(1100, 510)]
const BALL_START := Vector2(440, 383)
const PIP_AT := Vector2(270, 423)       # on the start shelf, cue lined up behind the ball
const PIP_SHOT := Vector2(780, -40)

## The rock the seesaw rests on: centre x, half width, height.
const ROCK := Vector3(1330, 92, 72)
const BRIDGE_GOAL := Vector2(740, 463)
## The plank's centre sits on the rock's top; tilted so its right end rests on the grass.
const SEESAW_GOAL := Vector2(1330, GROUND_Y - 72 - 18)
var SEESAW_TILT := asin((GROUND_Y - 18.0 - SEESAW_GOAL.y) / 196.0)
const PLANK_TRAYS := [Vector2(255, 1124), Vector2(665, 1124)]
const SNAP_DISTANCE := 150.0

## Where the pot waits before the seesaw is in: on the grass, right of the rock.
const POT_GROUND := Vector2(1500, GROUND_Y - 56)
## On the seesaw's right end, in the plank's own frame (plank half length 196, half thickness 18).
const POT_ON_PLANK := Vector2(160, -18 - 56)
## Where the ball meets the seesaw's left end, in the plank's own frame (ball radius 44).
const THUMP_ON_PLANK := Vector2(-150, -18 - 44)
## Top of the pot's flight: up and over, then down into Moss's paws.
const POT_APEX := Vector2(1640, 330)
const MOSS_AT := Vector2(1720, GROUND_Y + 6)

var planks: Array[DraggablePart] = []
## Which plank sits in each spot (0 = bridge, 1 = seesaw), or null.
var spot_piece: Array = [null, null]
var ghosts: Array[Node2D] = []
var hint_sparkle: Sprite2D

var _since_progress := 0.0
var _sparkle_tween: Tween
var _pot_tween: Tween
var _thumping := false
## For the checks: the seesaw flung the pot.
var launched := false
var pip_at_thump := Vector2.ZERO

func _init() -> void:
	level_number = 3
	tray_rect = Rect2(40, 1060, 860, 126)
	run_limit = 10.0

func _spot_pos(i: int) -> Vector2:
	return BRIDGE_GOAL if i == 0 else SEESAW_GOAL

func _spot_rot(i: int) -> float:
	return 0.0 if i == 0 else SEESAW_TILT

func seesaw() -> DraggablePart:
	return spot_piece[1]

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(960, 532, 26, GROUND_Y - 532))
	shelf(START_SHELF[0], START_SHELF[1])
	shelf(MIDDLE_SHELF[0], MIDDLE_SHELF[1])
	rock(ROCK.x, ROCK.y, ROCK.z)

	for i in 2:
		var p := add_piece(preload("res://parts/plank.tscn"), PLANK_TRAYS[i], _spot_pos(i), SNAP_DISTANCE, false)
		p.goal_rot = _spot_rot(i)
		planks.append(p)
	# attach_helpers ran inside add_piece before goal_rot was set: tilt the seesaw's outline
	planks[1].target.rotation = SEESAW_TILT
	for p in planks:
		ghosts.append(p.target)

	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_GROUND)
	for p in planks:
		add_child(p)
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 400), Vector2(260, 220))
	for p in planks:
		p.add_sparkles_to(self)

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

## Pip's cue tip meets the ball's left side.
func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.8, 1.15))
	return PIP_SHOT

# ---------- two identical planks, two spots ----------

## The held plank aims for the free spot nearest to it.
func _assign_spot(piece: DraggablePart, at: Vector2) -> void:
	var best := -1
	for i in 2:
		if spot_piece[i] != null and spot_piece[i] != piece:
			continue
		if best < 0 or at.distance_to(_spot_pos(i)) < at.distance_to(_spot_pos(best)):
			best = i
	if best < 0:
		return
	piece.goal_pos = _spot_pos(best)
	piece.goal_rot = _spot_rot(best)
	if piece.target != ghosts[best]:
		piece.target.glow = 0.0
		piece.target = ghosts[best]

func pick_up(piece: DraggablePart, p: Vector2) -> void:
	var i := spot_piece.find(piece)
	if i >= 0:
		spot_piece[i] = null
		if i == 1:
			_pot_to(POT_GROUND, 0.0)   # the seesaw comes off: the pot hops back onto the grass
	super(piece, p)

func drop(at: Vector2) -> void:
	var piece := held
	if piece:
		_assign_spot(piece, at)
	super(at)

func _on_piece_placed(piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()
	var i := 0 if piece.goal_pos == BRIDGE_GOAL else 1
	spot_piece[i] = piece
	if i == 1:
		_pot_to(_on_plank(POT_ON_PLANK, SEESAW_TILT), SEESAW_TILT)   # hop onto the seesaw's end

## A point in the seesaw plank's own frame, in the level, with the plank at `tilt`.
func _on_plank(local: Vector2, tilt: float) -> Vector2:
	return SEESAW_GOAL + local.rotated(tilt)

## The pot hops to a new resting place (while the child builds).
func _pot_to(where: Vector2, rot: float) -> void:
	pot_start = where
	if _pot_tween:
		_pot_tween.kill()
	_pot_tween = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var mid := (pot.position + where) / 2.0 + Vector2(0, -60)
	_pot_tween.tween_property(pot, "position", mid, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_pot_tween.tween_property(pot, "rotation", rot, 0.28)
	_pot_tween.chain().tween_property(pot, "position", where, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_pot_tween.chain().tween_callback(Audio.play.bind("pot_clink", -6.0))

# ---------- the run ----------

func start_run() -> void:
	launched = false
	_thumping = false
	await super()
	if seesaw() != null and not launched:
		pot.freeze = true   # it waits on the seesaw's end until the thump

func _physics_process(delta: float) -> void:
	super(delta)
	if state != State.RUNNING or seesaw() == null or _thumping or ball.freeze:
		return
	# steer the falling ball onto the seesaw's raised left end
	var contact := _on_plank(THUMP_ON_PLANK, SEESAW_TILT)
	var v := ball.linear_velocity
	if ball.position.x < MIDDLE_SHELF[1].x - 10.0 or v.y < 150.0 or ball.position.y > contact.y:
		return
	var dy := contact.y - ball.position.y
	var g := float(ProjectSettings.get_setting("physics/2d/default_gravity"))
	var t := (-v.y + sqrt(v.y * v.y + 2.0 * g * dy)) / g
	ball.linear_velocity = Vector2((contact.x - ball.position.x) / maxf(t, delta), v.y)
	if ball.position.y + v.y * delta >= contact.y - 1.0:
		_thump()

## THUMP: the ball slams the left end down, the right end flicks up and flings the pot.
func _thump() -> void:
	_thumping = true
	var board := seesaw()
	ball.set_deferred("freeze", true)
	await get_tree().physics_frame
	pip_at_thump = pip.position
	Audio.play("seesaw_thump")
	squash_ball(Vector2(1.25, 0.75))
	pip.do_boing()   # he flinches at the thump, then cheers
	var t := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(board, "rotation", -SEESAW_TILT, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(ball, "position", _on_plank(THUMP_ON_PLANK, -SEESAW_TILT), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(pot, "position", _on_plank(POT_ON_PLANK, -SEESAW_TILT), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(pot, "rotation", -SEESAW_TILT, 0.12)
	await t.finished
	if state != State.RUNNING:
		return
	# fling: a fixed arc to the apex, then down into Moss's paws
	launched = true
	Audio.play("pot_launch")
	pot.add_collision_exception_with(board)
	pot.add_collision_exception_with(ball)
	var from := pot.position
	var vy := -sqrt(2.0 * g_pot() * (from.y - POT_APEX.y))
	var t_up := -vy / g_pot()
	LevelBase.unfreeze(pot)
	pot.linear_velocity = Vector2((POT_APEX.x - from.x) / t_up, vy)
	pot.angular_velocity = 2.5
	LevelBase.unfreeze(ball)
	ball.linear_velocity = LevelBase.fast(Vector2(-140, -240))
	moss.look_at_global(pot.global_position)

func g_pot() -> float:
	return float(ProjectSettings.get_setting("physics/2d/default_gravity")) * pot.gravity_scale

## A miss: the ball is down on the grass and the pot never flew, or the pot fell back down.
func _is_miss() -> bool:
	if launched:
		return pot.position.y > GROUND_Y - 100.0 and pot.linear_velocity.y > 0.0
	return ball.position.y > GROUND_Y - 120.0 and not _thumping

func _level_process(delta: float) -> void:
	if held:
		_assign_spot(held, held.position)
	if launched and state == State.RUNNING:
		moss.look_at_global(pot.global_position)
	_hint_process(delta)

## Ball and pot glide back, and the seesaw tips back so its right end is under the pot again.
func _reset_props() -> void:
	ball.set_deferred("freeze", true)
	pot.set_deferred("freeze", true)
	await get_tree().physics_frame
	var board := seesaw()
	if board:
		pot.remove_collision_exception_with(board)
	pot.remove_collision_exception_with(ball)
	var t := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(ball, "position", ball_start, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(ball, "rotation", 0.0, 0.9)
	t.tween_property(pot, "position", pot_start, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(pot, "rotation", SEESAW_TILT if board else 0.0, 0.9)
	if board:
		t.tween_property(board, "rotation", SEESAW_TILT, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Audio.play("piece_back", -4.0)
	await t.finished

func _on_reset() -> void:
	launched = false
	_thumping = false
	_since_progress = 0.0

# ---------- quiet sparkle hint ----------

func _hint_process(delta: float) -> void:
	if HINT_SPARKLE_AFTER <= 0.0 or state != State.EDIT or held != null or all_placed():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

## One soft blink where the first empty spot is (the bridge first), then quiet again.
func _blink_sparkle() -> void:
	var i := 0 if spot_piece[0] == null else 1
	_stop_sparkle()
	hint_sparkle.position = _spot_pos(i)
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
	return [[planks[0], BRIDGE_GOAL], [planks[1], SEESAW_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve3   (planks swapped, sloppy drops; expects a win)
# godot --headless --path game -- --autotest=fail3a   (bridge only: no win, automatic reset)
# godot --headless --path game -- --autotest=fail3b   (seesaw only: no win, automatic reset)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint hand, no outlines at the start", ghosts[0].glow == 0.0 and ghosts[1].glow == 0.0
		and hint_sparkle.modulate.a == 0.0])
	checks.append(["the pot waits on the grass", pot.position.distance_to(POT_GROUND) < 1.0])
	if mode == "solve3":
		press_go()
		checks.append(["Go does nothing with no planks", state == State.EDIT])
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the bridge spot after %d s" % HINT_SPARKLE_AFTER,
			hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == BRIDGE_GOAL])
		test_drop(planks[0], Vector2(1600, 300))   # far away
		await wait(0.7)
		checks.append(["far drop slides back to the tray", not planks[0].placed
			and planks[0].position.distance_to(PLANK_TRAYS[0]) < 2.0 and planks[0].rotation == 0.0])
		# the planks are the same: the second one goes on the rock, the first one bridges
		test_drop(planks[0], SEESAW_GOAL + Vector2(-90, -70))   # sloppy
		await wait(0.6)
		checks.append(["sloppy drop on the rock snaps in tilted", planks[0].placed
			and planks[0].position.distance_to(SEESAW_GOAL) < 1.0 and absf(planks[0].rotation - SEESAW_TILT) < 0.01])
		checks.append(["the pot hops onto the seesaw's end", pot.position.distance_to(_on_plank(POT_ON_PLANK, SEESAW_TILT)) < 1.0])
		test_drop(planks[1], SEESAW_GOAL)   # the taken spot
		await wait(0.7)
		checks.append(["a plank dropped on the taken spot goes back", not planks[1].placed])
		press_go()
		checks.append(["Go still waits for the bridge", state == State.EDIT])
		test_drop(planks[1], BRIDGE_GOAL + Vector2(80, 70))   # sloppy
		await wait(0.6)
		checks.append(["the other plank bridges the gap, flat", planks[1].placed
			and planks[1].position.distance_to(BRIDGE_GOAL) < 1.0 and planks[1].rotation == 0.0])
		checks.append(["Go lights up", go_button.enabled])
		press_go()
		await wait(0.5)
		checks.append(["the ball waits while Pip lines up his stick", ball.freeze])
		await wait(0.7)
		checks.append(["Pip strikes the ball within 1.2 s", not ball.freeze and ball.linear_velocity.x > 200])
	elif mode == "fail3a":
		test_drop(planks[0], BRIDGE_GOAL + Vector2(-60, 40))
		await wait(0.5)
		start_run()
	else:
		test_drop(planks[1], SEESAW_GOAL + Vector2(50, -60))
		await wait(0.6)
		start_run()
	var waited := await wait_for_run(14.0)
	var won := state == State.WON
	if mode == "solve3":
		checks.append(["the seesaw flung the pot while Pip stayed on his shelf", launched and pip_at_thump.distance_to(PIP_AT) < 1.0])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["next-level button shows, with the arrow", again_button.visible and again_button.icon == "next"])
		checks.append(["small home button shows", home_button.visible])
		check_sounds(checks, ["ui_denied", "hint_twinkle", "piece_pick", "piece_wrong", "piece_back", "piece_snap", "pot_clink",
			"ui_go", "pip_aim", "pip_strike", "ball_roll", "seesaw_thump", "pot_launch", "pip_eep", "hat_pop", "pot_fall",
			"moss_catch", "moss_gulp", "jingle_win"])
	else:
		var placed: DraggablePart = planks[0] if mode == "fail3a" else planks[1]
		checks.append(["level not won", not won])
		checks.append(["the pot never flew", not launched])
		await wait(3.6)
		checks.append(["ball and pot glide back by themselves", state == State.EDIT
			and ball.position.distance_to(BALL_START) < 2.0 and pot.position.distance_to(pot_start) < 2.0])
		checks.append(["placed plank stays put", placed.placed])
		checks.append(["Pip never left his shelf", pip.position.distance_to(PIP_AT) < 1.0])
		# the child adds the missing plank: the reset ball must still win
		var other: DraggablePart = planks[1] if mode == "fail3a" else planks[0]
		test_drop(other, (SEESAW_GOAL if mode == "fail3a" else BRIDGE_GOAL) + Vector2(40, -50))
		await wait(0.6)
		press_go()
		await wait_for_run(14.0)
		checks.append(["then adding the missing plank wins", state == State.WON and launched])
		await wait(2.2)   # Moss's gulps
		check_sounds(checks, ["jingle_fail", "moss_hmm", "seesaw_thump", "pot_launch", "moss_gulp"])
