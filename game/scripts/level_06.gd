extends LevelBase
## Level 06 - Slingshot Fling. The big version of level 05's idea: to go forward, first
## go BACK. Pip, turned round, sends the ball down a long ramp to the LEFT, away from
## Moss; the new slingshot catches it, stretches back and flings it in a huge arc over
## Pip's head onto the honey shelf, across the plank bridge, into the pot.
## No hint hand; one quiet sparkle after a while.

const HINT_SPARKLE_AFTER := 20.0

## Pip's little flat shelf, and the long ramp from it down to the grass on the left.
const PIP_SHELF := [Vector2(820, 720), Vector2(1120, 720)]
const RAMP := [Vector2(330, 1012), Vector2(820, 720)]
## Moss's honey shelf, high on the right, in two parts with a gap (1300 to 1620).
const HONEY_SLOPE := 0.0667
const HONEY_LEFT := [Vector2(1000, 300), Vector2(1300, 320)]
const HONEY_RIGHT := [Vector2(1620, 341.3), Vector2(1800, 353.3)]
const PIP_AT := Vector2(1030, 728)     # facing left
const BALL_START := Vector2(860, 676)
const PIP_SHOT := Vector2(-300, -10)
const POT_START := Vector2(1760, 294)
const MOSS_AT := Vector2(1790, GROUND_Y + 6)

const SLING_GOAL := Vector2(200, GROUND_Y - 120)
const SLING_TRAY := Vector2(660, 1122)
const PLANK_GOAL := Vector2(1460, 348.7)
const PLANK_TRAY := Vector2(280, 1122)
const SNAP_DISTANCE := 180.0
## Top of the slingshot's fling: high over Pip, coming down on the honey shelf's left part.
const FLING_APEX := Vector2(800, 80)

var sling: DraggablePart
var plank: DraggablePart
var hint_sparkle: Sprite2D

var _since_progress := 0.0
var _sparkle_tween: Tween
var _pip_turn: Tween
## For the checks.
var flung := false
var pip_turned := false

func _init() -> void:
	level_number = 6
	tray_rect = Rect2(40, 1060, 790, 126)
	run_limit = 14.0

func _build_level() -> void:
	post(Rect2(SLING_GOAL.x - 14, GROUND_Y - 34, 28, 34))   # the stake the slingshot stands on
	post(Rect2(870, 740, 26, GROUND_Y - 740))
	post(Rect2(1090, 740, 26, GROUND_Y - 740))
	post(Rect2(1262, 340, 26, GROUND_Y - 340))
	post(Rect2(1650, 362, 26, GROUND_Y - 362))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(RAMP[0], RAMP[1])
	shelf(HONEY_LEFT[0], HONEY_LEFT[1])
	shelf(HONEY_RIGHT[0], HONEY_RIGHT[1])

	plank = add_piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_GOAL, SNAP_DISTANCE, false)
	plank.goal_rot = atan(HONEY_SLOPE)
	sling = add_piece(preload("res://parts/slingshot.tscn"), SLING_TRAY, SLING_GOAL, SNAP_DISTANCE, false)
	sling.flung.connect(_on_flung)
	add_pip(PIP_AT, false)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_child(plank)
	add_child(sling)
	plank.target.rotation = plank.goal_rot
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 240), Vector2(420, 480))
	plank.add_sparkles_to(self)
	sling.add_sparkles_to(self)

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
	flung = false
	pip_turned = false
	if sling.placed:
		sling.arm(ball, FLING_APEX)

func _on_reset() -> void:
	sling.disarm()
	_since_progress = 0.0
	_turn_pip(false)

func _on_piece_placed(_piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()

## TWANG: the ball flies over Pip's head; he spins round to watch it go, and cheers.
func _on_flung() -> void:
	flung = true
	squash_ball(Vector2(0.75, 1.25))
	await Delay.on(self, 0.35)
	if state == State.RUNNING:
		_turn_pip(true)
		pip.do_cheer()

func _turn_pip(round_: bool) -> void:
	if _pip_turn:
		_pip_turn.kill()
	pip_turned = round_
	var sx := absf(pip.scale.x) * (-1.0 if round_ else 1.0)
	_pip_turn = create_tween()
	_pip_turn.tween_property(pip, "scale:x", sx, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Before the fling the ball is supposed to be down on the grass: a miss is only when
## it got all the way to the left edge (no slingshot there).
func _is_miss() -> bool:
	if not flung:
		return ball.position.x < 140.0 and not ball.freeze
	return super()

# ---------- quiet sparkle hint ----------

func _level_process(delta: float) -> void:
	if HINT_SPARKLE_AFTER <= 0.0 or state != State.EDIT or held != null or all_placed():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

## One soft blink where the first missing piece belongs (slingshot first).
func _blink_sparkle() -> void:
	var missing: DraggablePart = sling if not sling.placed else plank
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
	return [[sling, SLING_GOAL], [plank, PLANK_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve6   (sloppy drops of both pieces snap; expects a win)
# godot --headless --path game -- --autotest=fail6a   (plank only: the ball rolls to the left edge, reset)
# godot --headless --path game -- --autotest=fail6b   (slingshot only: flung, drops through the gap, reset)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint hand, no outlines at the start", sling.target.glow == 0.0 and plank.target.glow == 0.0
		and hint_sparkle.modulate.a == 0.0])
	checks.append(["Pip is turned round to face left", not pip.flip])
	if mode == "solve6":
		press_go()
		checks.append(["Go does nothing with no pieces", state == State.EDIT])
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the slingshot's spot after %d s" % HINT_SPARKLE_AFTER,
			hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == SLING_GOAL])
		test_drop(sling, Vector2(1500, 800))
		await wait(0.7)
		checks.append(["far drop slides back to the tray", not sling.placed and sling.position.distance_to(SLING_TRAY) < 2.0])
		test_drop(sling, PLANK_GOAL)
		await wait(0.7)
		checks.append(["slingshot dropped on the bridge's spot goes back", not sling.placed])
		test_drop(sling, SLING_GOAL + Vector2(90, -70))
		await wait(0.5)
		checks.append(["sloppy slingshot drop snaps onto the stake", sling.placed and sling.position.distance_to(SLING_GOAL) < 1.0])
		press_go()
		checks.append(["Go still waits for the plank", state == State.EDIT])
		test_drop(plank, PLANK_GOAL + Vector2(-100, 60))
		await wait(0.5)
		checks.append(["sloppy plank drop snaps into the gap", plank.placed and plank.position.distance_to(PLANK_GOAL) < 1.0])
		checks.append(["Go lights up", go_button.enabled])
		press_go()
		await wait(1.2)
		checks.append(["Pip strikes the ball to the LEFT", not ball.freeze and ball.linear_velocity.x < -100])
	elif mode == "fail6a":
		test_drop(plank, PLANK_GOAL + Vector2(50, 40))
		await wait(0.5)
		start_run()
	else:
		test_drop(sling, SLING_GOAL + Vector2(-40, 50))
		await wait(0.5)
		start_run()
	var waited := await wait_for_run(16.0)
	var won := state == State.WON
	if mode == "solve6":
		checks.append(["the slingshot flung the ball", flung])
		checks.append(["Pip spun round to watch it fly", pip_turned and pip.scale.x < 0.0])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["the big button shows (arrow on, or play again on the last level)", again_button.visible and again_button.icon == expected_again_icon()])
		checks.append(["small home button shows", home_button.visible])
		check_sounds(checks, ["ui_denied", "hint_twinkle", "piece_pick", "piece_wrong", "piece_back", "piece_snap", "ui_go",
			"pip_aim", "pip_strike", "ball_roll", "sling_stretch", "sling_twang", "pot_clink",
			"moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["level not won", not won])
		checks.append(["flung only with the slingshot", flung == (mode == "fail6b")])
		await wait(3.6)
		checks.append(["ball and pot glide back by themselves", state == State.EDIT
			and ball.position.distance_to(BALL_START) < 2.0 and pot.position.distance_to(POT_START) < 2.0])
		checks.append(["Pip faces left again", pip.scale.x > 0.0])
		checks.append(["placed piece stays put", (plank if mode == "fail6a" else sling).placed])
		test_drop(sling if mode == "fail6a" else plank, (SLING_GOAL if mode == "fail6a" else PLANK_GOAL) + Vector2(40, -50))
		await wait(0.5)
		press_go()
		await wait_for_run(16.0)
		checks.append(["then adding the missing piece wins", state == State.WON and flung])
		await wait(2.2)
		check_sounds(checks, ["jingle_fail", "moss_hmm", "sling_twang", "moss_gulp"])
