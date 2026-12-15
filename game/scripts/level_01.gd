extends LevelBase
## Level 01 - Honey for Moss. Built in code so positions match the layout one to one.
## Made for a 5-year-old who can't read: a hand shows what to do, the plank snaps in
## when dropped near the gap, the Go button only lights up when it can be pressed,
## and a failed try resets itself. Shared pieces live in level_base.gd.

const PLANK_GOAL := Vector2(740, 463)   # center of the plank when it bridges the gap
const PLANK_TRAY := Vector2(270, 1122)
const SNAP_DISTANCE := 230.0            # forgiving: any drop this close snaps in
const BALL_START := Vector2(440, 383)
const POT_START := Vector2(1284, 470)
const PIP_AT := Vector2(270, 423)       # on the left shelf, cue lined up behind the ball
const HINT_AFTER := 3.0                 # seconds without a touch before the hand helps

var plank: DraggablePart
var hand: Node2D
var hint_plank: Sprite2D

var _idle := 0.0
var _hint_tween: Tween
var _hinting := false

func _init() -> void:
	level_number = 1

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(940, 528, 26, GROUND_Y - 528))
	shelf(Vector2(60, 400), Vector2(580, 440))
	shelf(Vector2(900, 500), Vector2(1330, 520))
	plank = add_piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_GOAL, SNAP_DISTANCE)
	add_pip(PIP_AT)
	add_moss(Vector2(1560, GROUND_Y + 6))
	add_ball(BALL_START)
	add_pot(POT_START)
	add_child(plank)
	add_catch_area(Vector2(1540, GROUND_Y - 200), Vector2(480, 420))
	plank.add_sparkles_to(self)

func _build_ui() -> void:
	super()
	hint_plank = sprite("res://art/plank.svg", 0.98)
	hint_plank.modulate = Color(1, 1, 1, 0)
	add_child(hint_plank)

	hand = Node2D.new()
	var hs := sprite("res://art/hand.svg", 1.3)
	hs.centered = false
	hs.offset = -Vector2(71, 6) * 2.0   # the fingertip is the hand's origin
	hand.add_child(hs)
	hand.rotation = deg_to_rad(155)     # finger points down, hand hangs above what it shows
	hand.visible = false
	add_child(hand)

## Pip's cue tip meets the ball's left side.
func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.8, 1.15))
	return Vector2(780, -40)

# ---------- hint hand ----------

func _on_touch() -> void:
	_idle = 0.0
	_stop_hint()

func _on_hint_pressed() -> void:
	_stop_hint()
	_show_hint()

func _on_go_denied() -> void:
	_idle = HINT_AFTER   # show the child what to do right away

func _on_run_started() -> void:
	_stop_hint()

func _on_reset() -> void:
	_idle = 0.0

func _level_process(delta: float) -> void:
	if state == State.EDIT and held == null and not _hinting:
		_idle += delta
		if _idle >= HINT_AFTER:
			_show_hint()

func _show_hint() -> void:
	_hinting = true
	hand.visible = true
	hand.modulate.a = 0.0
	hand.scale = Vector2.ONE
	var t := create_tween()
	_hint_tween = t
	if not plank.placed:
		# pick up a ghost of the plank and carry it along an arc to the gap
		var from := plank.position
		hand.position = from + Vector2(120, -160)
		t.tween_property(hand, "modulate:a", 1.0, 0.25)
		t.parallel().tween_property(hand, "position", from, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.tween_property(hand, "scale", Vector2.ONE * 0.86, 0.12)
		t.tween_callback(Audio.play.bind("hint_tap"))
		t.tween_callback(func():
			hint_plank.position = from
			hint_plank.modulate.a = 0.65)
		t.tween_method(func(f: float):
			var mid := (from + PLANK_GOAL) / 2 + Vector2(0, -180)
			var p := from.lerp(mid, f).lerp(mid.lerp(PLANK_GOAL, f), f)
			hand.position = p
			hint_plank.position = p, 0.0, 1.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(hand, "scale", Vector2.ONE, 0.12)
		t.tween_property(hint_plank, "modulate:a", 0.0, 0.5)
		t.parallel().tween_property(hand, "modulate:a", 0.0, 0.4).set_delay(0.3)
	else:
		# point at the Go button and tap it twice
		hand.position = GO_POS + Vector2(-60, -200)
		t.tween_property(hand, "modulate:a", 1.0, 0.25)
		t.parallel().tween_property(hand, "position", GO_POS + Vector2(-10, -50), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		for i in 2:
			t.tween_property(hand, "scale", Vector2.ONE * 0.86, 0.15)
			t.tween_callback(Audio.play.bind("hint_tap"))
			t.tween_property(hand, "scale", Vector2.ONE, 0.2)
			t.tween_interval(0.2)
		t.tween_property(hand, "modulate:a", 0.0, 0.4)
	t.tween_callback(_hint_done)

func _hint_done() -> void:
	hand.visible = false
	_hinting = false
	_idle = HINT_AFTER - 2.5   # show it again after a short rest (about every 6 s)

func _stop_hint() -> void:
	if _hint_tween:
		_hint_tween.kill()
	_hinting = false
	hand.visible = false
	hint_plank.modulate.a = 0.0

func soak_pieces() -> Array:
	return [[plank, PLANK_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve   (wrong drop returns, good drop snaps, expects a win)
# godot --headless --path game -- --autotest=fail    (no plank: expects no win, then an automatic reset)

func _autotest(mode: String, checks: Array) -> void:
	await wait(HINT_AFTER + 0.8)
	checks.append(["hint hand shows after 3 s", hand.visible])
	if mode == "solve":
		_on_touch()
		press_go()
		checks.append(["Go does nothing without the plank", state == State.EDIT])
		press_hint()
		await wait(0.3)
		checks.append(["the hint button shows the hand right away", hand.visible])
		_on_touch()
		test_drop(plank, Vector2(1500, 300))   # far from the gap
		await wait(0.7)
		checks.append(["far drop slides back to the tray", plank.position.distance_to(PLANK_TRAY) < 2.0])
		test_drop(plank, PLANK_GOAL + Vector2(120, -90))   # a sloppy drop near the gap
		await wait(0.5)
		checks.append(["near drop snaps in", plank.placed and plank.position.distance_to(PLANK_GOAL) < 1.0])
		press_go()
		await wait(0.5)
		checks.append(["the ball waits while Pip lines up his cue", ball.freeze])
		await wait(0.7)
		checks.append(["Pip's cue shot sets the ball rolling within 1.2 s", not ball.freeze and ball.linear_velocity.x > 200])
	else:
		_on_touch()
		start_run()
	var waited := await wait_for_run()
	var won := state == State.WON
	checks.append(["level won (%.1f s)" % waited if mode == "solve" else "level not won", won == (mode == "solve")])
	if mode == "solve":
		await wait(4.0)
		checks.append(["next-level button shows, with an arrow", again_button.visible and again_button.icon == "next"])
		checks.append(["no home button on level 1", not home_button.visible])
		checks.append(["level 2 unlocked", Game.unlocked == 2])
		check_sounds(checks, ["hint_tap", "ui_denied", "piece_pick", "piece_lift", "piece_wrong", "piece_back", "piece_snap",
			"pip_cheer", "ui_go", "pip_aim", "pip_strike", "ball_squeak", "ball_roll", "ball_bounce", "pot_clink", "pot_fall",
			"moss_catch", "honey_glug", "moss_gulp", "moss_pat", "jingle_win", "ui_pop"])
	else:
		await wait(3.6)
		checks.append(["ball and pot glide back by themselves", state == State.EDIT
			and ball.position.distance_to(BALL_START) < 2.0 and pot.position.distance_to(POT_START) < 2.0])
		# the child tries again with the plank: the reset ball must still win
		test_drop(plank, PLANK_GOAL + Vector2(-80, 60))
		await wait(0.5)
		press_go()
		await wait_for_run()
		checks.append(["then a try with the plank wins", state == State.WON])
		await wait(2.2)   # Moss's gulps
		check_sounds(checks, ["ui_go", "pip_strike", "ball_roll", "jingle_fail", "moss_hmm", "piece_back", "ui_pop", "moss_gulp"])
