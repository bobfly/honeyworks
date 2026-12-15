extends LevelBase
## Level 05 - Zigzag Honey. A gentle first taste of "the ball can go AWAY from Moss
## and still come back": Pip, turned round, sends the ball to the LEFT down his
## shelf; it drops onto the long lower shelf, bonks the stop post at its left end and
## rolls back to the RIGHT, over the plank bridge, into the pot. One plank, nothing
## new to drag. No hint hand; one quiet sparkle after a while, like levels 02-04.

const HINT_SPARKLE_AFTER := 20.0

## Pip's shelf, sloping down to the LEFT.
const TOP_SHELF := [Vector2(600, 320), Vector2(1460, 234)]
## The long lower shelf, sloping down to the RIGHT, with a gap from x 800 to 1120.
const LOW_LEFT := [Vector2(350, 485), Vector2(800, 530)]
const LOW_RIGHT := [Vector2(1120, 562), Vector2(1600, 610)]
const LOW_SLOPE := 0.1
## The stop post at the lower shelf's left end sticks up above it.
const STOP := Rect2(318, 400, 32, 84)
const PIP_AT := Vector2(1380, 250)     # at the top right, facing left
const BALL_START := Vector2(1210, 215)
const PIP_SHOT := Vector2(-480, -10)
## How the stop post sends the ball back (to the right, toward Moss).
const BONK_BACK := Vector2(330, -60)
const POT_START := Vector2(1560, 549)

const PLANK_GOAL := Vector2(960, 564)
const PLANK_TRAY := Vector2(300, 1122)
const SNAP_DISTANCE := 200.0

var plank: DraggablePart
var hint_sparkle: Sprite2D

var _since_progress := 0.0
var _sparkle_tween: Tween
var _went_back := false
## For the checks.
var bonked := false
var went_left := false

func _init() -> void:
	level_number = 5
	tray_rect = Rect2(40, 1060, 560, 126)
	run_limit = 14.0

func _build_level() -> void:
	post(Rect2(STOP.position.x, STOP.position.y, STOP.size.x, GROUND_Y - STOP.position.y))
	post(Rect2(760, 540, 26, GROUND_Y - 540))
	post(Rect2(1150, 575, 26, GROUND_Y - 575))
	post(Rect2(1440, 604, 26, GROUND_Y - 604))
	post(Rect2(640, 342, 26, 172))      # Pip's shelf stands on the lower one
	post(Rect2(1300, 255, 26, 325))
	shelf(TOP_SHELF[0], TOP_SHELF[1])
	shelf(LOW_LEFT[0], LOW_LEFT[1])
	shelf(LOW_RIGHT[0], LOW_RIGHT[1])
	var stop := static_poly(PackedVector2Array([STOP.position, STOP.position + Vector2(STOP.size.x, 0),
		STOP.end, STOP.position + Vector2(0, STOP.size.y)]), Color(0, 0, 0, 0))
	stop.physics_material_override = material(0.5, 0.35)
	stop.set_meta("stop", true)

	plank = add_piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_GOAL, SNAP_DISTANCE, false)
	plank.goal_rot = atan(LOW_SLOPE)
	add_pip(PIP_AT, false)
	add_moss(Vector2(1665, GROUND_Y + 6))
	add_ball(BALL_START)
	add_pot(POT_START)
	add_child(plank)
	plank.target.rotation = plank.goal_rot
	add_catch_area(Vector2(1680, GROUND_Y - 200), Vector2(440, 400))
	plank.add_sparkles_to(self)

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

## Pip is turned round: his cue meets the ball's right side.
func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	_stop_sparkle()
	bonked = false
	went_left = false
	_went_back = false

func _on_reset() -> void:
	_since_progress = 0.0
	moss.clear_look()

func _on_piece_placed(_piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()

## Tok: the ball bonks the stop post and turns round.
func _on_ball_hit(body: Node) -> void:
	super(body)
	if state == State.RUNNING and body.has_meta("stop") and not bonked:
		bonked = true
		Audio.play("stop_tok")
		squash_ball(Vector2(0.7, 1.2))
		# the post is springy: it sends the ball back the way it came, briskly
		await get_tree().physics_frame
		if state == State.RUNNING:
			ball.linear_velocity = LevelBase.fast(BONK_BACK)

func _physics_process(delta: float) -> void:
	super(delta)
	if state != State.RUNNING or ball.freeze:
		return
	# Moss watches the ball go the wrong way, puzzled; when it comes back he perks up
	if not _went_back:
		if ball.linear_velocity.x < -60.0:
			went_left = true
			moss.look_at_global(ball.global_position)
		elif bonked and ball.linear_velocity.x > 60.0:
			_went_back = true
			moss.clear_look()
			moss.react("glance", true)

# ---------- quiet sparkle hint ----------

func _level_process(delta: float) -> void:
	if HINT_SPARKLE_AFTER <= 0.0 or state != State.EDIT or held != null or all_placed():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

func _blink_sparkle() -> void:
	_stop_sparkle()
	hint_sparkle.position = plank.goal_pos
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
	return [[plank, PLANK_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve5   (sloppy plank drop snaps; expects a win)
# godot --headless --path game -- --autotest=fail5    (no plank: through the gap, reset, then add it and win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint hand, no outline at the start", plank.target.glow == 0.0 and hint_sparkle.modulate.a == 0.0])
	checks.append(["Pip is turned round to face left", not pip.flip])
	if mode == "solve5":
		press_go()
		checks.append(["Go does nothing with no plank", state == State.EDIT])
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the bridge after %d s" % HINT_SPARKLE_AFTER,
			hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == PLANK_GOAL])
		test_drop(plank, Vector2(1500, 900))
		await wait(0.7)
		checks.append(["far drop slides back to the tray", not plank.placed and plank.position.distance_to(PLANK_TRAY) < 2.0])
		test_drop(plank, PLANK_GOAL + Vector2(-110, 80))
		await wait(0.6)
		checks.append(["sloppy drop snaps into the gap, tilted with the shelf", plank.placed
			and plank.position.distance_to(PLANK_GOAL) < 1.0 and absf(plank.rotation - atan(LOW_SLOPE)) < 0.01])
		checks.append(["Go lights up", go_button.enabled])
		press_go()
		await wait(1.2)
		checks.append(["Pip strikes the ball to the LEFT", not ball.freeze and ball.linear_velocity.x < -100])
	else:
		start_run()
	var waited := await wait_for_run(16.0)
	var won := state == State.WON
	checks.append(["the ball went left first", went_left])
	checks.append(["it bonked the stop post and came back", bonked])
	if mode == "solve5":
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["next-level button shows, with the arrow", again_button.visible and again_button.icon == "next"])
		check_sounds(checks, ["ui_denied", "hint_twinkle", "piece_pick", "piece_back", "piece_snap", "ui_go",
			"pip_aim", "pip_strike", "ball_roll", "stop_tok", "pot_clink", "moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["level not won", not won])
		await wait(3.6)
		checks.append(["ball and pot glide back by themselves", state == State.EDIT
			and ball.position.distance_to(BALL_START) < 2.0 and pot.position.distance_to(POT_START) < 2.0])
		test_drop(plank, PLANK_GOAL + Vector2(60, -70))
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["then adding the plank wins", state == State.WON])
		await wait(2.2)
		check_sounds(checks, ["jingle_fail", "moss_hmm", "stop_tok", "moss_gulp"])
