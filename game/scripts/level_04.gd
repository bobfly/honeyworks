extends LevelBase
## Level 04 - Bumper Bounce. Pip's tail springboard (known from level 02) bounces the
## ball straight UP; the new honey bumper, hung on the peg, pings it SIDEWAYS onto the
## high honey shelf. No hint hand; one quiet sparkle after a while, like levels 02-03.
## With the springboard alone the ball boings up and down, lower each time, and settles.

## Seconds without a correct placement before the sparkle blinks (0 = never).
const HINT_SPARKLE_AFTER := 20.0

const START_SHELF := [Vector2(60, 400), Vector2(560, 436)]
const HIGH_SHELF := [Vector2(1330, 326), Vector2(1620, 362)]
const BALL_START := Vector2(440, 383)
const POT_START := Vector2(1580, 300)
const PIP_AT := Vector2(270, 423)       # on the start shelf, cue lined up behind the ball
const PIP_SHOT := Vector2(430, -20)     # a gentle tap: the ball just rolls off the shelf's end
const PEG_POST_X := 500.0

const SPRING_GOAL := Vector2(720, GROUND_Y - 85)
const SPRING_TRAY := Vector2(250, 1124)
const BUMPER_GOAL := Vector2(690, 200)
const BUMPER_TRAY := Vector2(640, 1118)
const SNAP_DISTANCE := 150.0
## The springboard throws the ball almost straight up (into the bumper, if it's there).
const BOUNCE_APEX := Vector2(705, 60)
## The bumper's ping: top of the arc that drops the ball onto the honey shelf.
const KICK_APEX := Vector2(1080, 120)
## Without the bumper the ball comes back down on the tail and boings again, lower each
## time: the tops of those smaller bounces.
const FALLBACK_BOUNCES := [Vector2(718, 420), Vector2(720, 640)]

var spring: DraggablePart
var bumper: DraggablePart
var hint_sparkle: Sprite2D

var _since_progress := 0.0
var _sparkle_tween: Tween
## For the checks.
var bounces := 0
var pinged := false
var pip_at_bounce := Vector2.ZERO

func _init() -> void:
	level_number = 4
	tray_rect = Rect2(40, 1060, 790, 126)
	run_limit = 12.0

func _build_level() -> void:
	post(Rect2(90, 430, 26, GROUND_Y - 430))
	post(Rect2(PEG_POST_X, BUMPER_GOAL.y - 24, 26, GROUND_Y - BUMPER_GOAL.y + 24))
	post(Rect2(1460, 370, 26, GROUND_Y - 370))
	peg(PEG_POST_X + 13, BUMPER_GOAL.y, BUMPER_GOAL.x)
	shelf(START_SHELF[0], START_SHELF[1])
	shelf(HIGH_SHELF[0], HIGH_SHELF[1])

	spring = add_piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL, SNAP_DISTANCE, false)
	bumper = add_piece(preload("res://parts/honey-bumper.tscn"), BUMPER_TRAY, BUMPER_GOAL, SNAP_DISTANCE, false)
	spring.boinged.connect(_on_boing)
	bumper.pinged.connect(_on_ping)
	add_pip(PIP_AT)
	add_moss(Vector2(1665, GROUND_Y + 6))
	add_ball(BALL_START)
	add_pot(POT_START)
	add_child(spring)
	add_child(bumper)
	add_catch_area(Vector2(1680, GROUND_Y - 260), Vector2(440, 520))
	spring.add_sparkles_to(self)
	bumper.add_sparkles_to(self)

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

## Pip's cue tip meets the ball's left side.
func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	_stop_sparkle()
	bounces = 0
	pinged = false
	if spring.placed:
		spring.arm(ball, BOUNCE_APEX)
	if bumper.placed:
		bumper.arm(ball, KICK_APEX)

func _on_reset() -> void:
	spring.disarm()
	bumper.disarm()
	_since_progress = 0.0

func _on_piece_placed(_piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()

## BOING: up on his shelf Pip feels it (it's his tail) - eep, hat pops, cheer.
func _on_boing() -> void:
	bounces += 1
	if bounces == 1:
		pip_at_bounce = pip.position
		pip.do_boing()
	squash_ball(Vector2(1.25, 0.72))
	if pinged or bounces > FALLBACK_BOUNCES.size():
		return
	# no bumper caught it: once the ball is on its way back down, the tail is ready
	# again for a smaller boing (boing... boing.. boing.)
	await Delay.on(self, 0.3)
	while state == State.RUNNING and not pinged and ball.linear_velocity.y < 0.0:
		await get_tree().physics_frame
	if state == State.RUNNING and not pinged:
		spring.arm(ball, FALLBACK_BOUNCES[bounces - 1])

## DING: the bumper pings the ball sideways toward the honey shelf.
func _on_ping() -> void:
	pinged = true
	spring.disarm()
	squash_ball(Vector2(0.78, 1.2))

## A miss: the ball is down by the grass, or it has bounced itself out on the tail.
func _is_miss() -> bool:
	if super():
		return true
	# slow at the top of a bounce doesn't count: it must be lying on something
	var resting := not ball.freeze and ball.get_contact_count() > 0 and ball.linear_velocity.length() < 40.0
	return bounces > 0 and not pinged and resting and _run_time > 2.0

# ---------- quiet sparkle hint ----------

func _level_process(delta: float) -> void:
	if HINT_SPARKLE_AFTER <= 0.0 or state != State.EDIT or held != null or all_placed():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

## One soft blink where the first missing piece belongs (springboard first), then quiet again.
func _blink_sparkle() -> void:
	var missing: DraggablePart = spring if not spring.placed else bumper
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
	return [[spring, SPRING_GOAL], [bumper, BUMPER_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve4   (sloppy drops of both pieces snap; expects a win)
# godot --headless --path game -- --autotest=fail4a   (springboard only: boings out, no win, automatic reset)
# godot --headless --path game -- --autotest=fail4b   (bumper only: no win, automatic reset)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint hand, no outlines at the start", spring.target.glow == 0.0 and bumper.target.glow == 0.0
		and hint_sparkle.modulate.a == 0.0])
	if mode == "solve4":
		press_go()
		checks.append(["Go does nothing with no pieces", state == State.EDIT])
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the springboard's spot after %d s" % HINT_SPARKLE_AFTER,
			hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == SPRING_GOAL])
		test_drop(bumper, Vector2(1500, 700))   # far away
		await wait(0.7)
		checks.append(["far drop slides back to the tray", not bumper.placed and bumper.position.distance_to(BUMPER_TRAY) < 2.0])
		test_drop(bumper, SPRING_GOAL)          # the wrong spot
		await wait(0.7)
		checks.append(["bumper dropped on the springboard's spot goes back", not bumper.placed])
		test_drop(bumper, BUMPER_GOAL + Vector2(90, 70))   # sloppy
		await wait(0.5)
		checks.append(["sloppy bumper drop snaps onto the peg", bumper.placed and bumper.position.distance_to(BUMPER_GOAL) < 1.0])
		press_go()
		checks.append(["Go still waits for the springboard", state == State.EDIT])
		test_drop(spring, SPRING_GOAL + Vector2(-90, -80))   # sloppy
		await wait(0.5)
		checks.append(["sloppy springboard drop snaps in", spring.placed and spring.position.distance_to(SPRING_GOAL) < 1.0])
		checks.append(["Go lights up", go_button.enabled])
		press_go()
		await wait(0.5)
		checks.append(["the ball waits while Pip lines up his stick", ball.freeze])
		await wait(0.7)
		checks.append(["Pip strikes the ball within 1.2 s", not ball.freeze and ball.linear_velocity.x > 100])
	elif mode == "fail4a":
		test_drop(spring, SPRING_GOAL + Vector2(-60, 40))
		await wait(0.5)
		start_run()
	else:
		test_drop(bumper, BUMPER_GOAL + Vector2(50, 60))
		await wait(0.5)
		start_run()
	var waited := await wait_for_run(16.0)
	var won := state == State.WON
	if mode == "solve4":
		checks.append(["boing off Pip's tail, then the bumper pinged the ball", bounces == 1 and pinged])
		checks.append(["Pip stayed on his shelf", pip_at_bounce.distance_to(PIP_AT) < 1.0])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["next-level button shows, with the arrow", again_button.visible and again_button.icon == "next"])
		checks.append(["small home button shows", home_button.visible])
		check_sounds(checks, ["ui_denied", "hint_twinkle", "piece_pick", "piece_wrong", "piece_back", "piece_snap", "ui_go",
			"pip_aim", "pip_strike", "ball_roll", "tail_boing", "pip_eep", "hat_pop", "bumper_ding", "pot_clink",
			"moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["level not won", not won])
		checks.append(["no ping", not pinged])
		if mode == "fail4a":
			checks.append(["boing... boing.. boing: three smaller bounces on the tail (%d)" % bounces, bounces == 3])
		await wait(3.6)
		checks.append(["ball and pot glide back by themselves", state == State.EDIT
			and ball.position.distance_to(BALL_START) < 2.0 and pot.position.distance_to(POT_START) < 2.0])
		checks.append(["placed piece stays put", (spring if mode == "fail4a" else bumper).placed])
		checks.append(["Pip never left his shelf", pip.position.distance_to(PIP_AT) < 1.0])
		# the child adds the missing piece: the reset ball must still win
		test_drop(bumper if mode == "fail4a" else spring, (BUMPER_GOAL if mode == "fail4a" else SPRING_GOAL) + Vector2(40, -50))
		await wait(0.5)
		press_go()
		await wait_for_run(16.0)
		checks.append(["then adding the missing piece wins", state == State.WON and pinged])
		await wait(2.2)   # Moss's gulps
		check_sounds(checks, ["jingle_fail", "moss_hmm", "tail_boing", "bumper_ding", "moss_gulp"])
