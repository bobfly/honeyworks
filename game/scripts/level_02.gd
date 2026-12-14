extends LevelBase
## Level 02 - Pip's Bouncy Tail. The child already knows how to drag a piece and press
## Go, so there is no hint hand: two pieces, a plank to bridge the gap and Pip's tail
## springboard to bounce the ball up to the honey shelf. If nothing is placed right for
## a while, one quiet sparkle blinks where a missing piece belongs.

## Seconds without a correct placement before the sparkle blinks (0 = never).
const HINT_SPARKLE_AFTER := 20.0

const START_SHELF := [Vector2(60, 380), Vector2(580, 420)]
const MIDDLE_SHELF := [Vector2(900, 470), Vector2(1060, 474)]
const HIGH_SHELF := [Vector2(1330, 326), Vector2(1620, 362)]
const BALL_START := Vector2(440, 363)
const POT_START := Vector2(1580, 300)
const PUSHER_AT := Vector2(310, 399)    # bottom-right of the pusher's block, on the start shelf
const PUSH := Vector2(560, -40)
const PIP_AT := Vector2(160, 394)       # on the start shelf, behind the spring box

const PLANK_GOAL := Vector2(740, 443)
const PLANK_TRAY := Vector2(250, 1124)
const SPRING_GOAL := Vector2(1200, GROUND_Y - 85)
const SPRING_TRAY := Vector2(640, 1124)
const SNAP_DISTANCE := 140.0
## Top of the bounce: just past the honey shelf's left end, high enough to clear it.
const LAUNCH_APEX := Vector2(1372, 120)

var plank: DraggablePart
var spring: DraggablePart
var pusher: Node2D
var hint_sparkle: Sprite2D

var _since_progress := 0.0
var _sparkle_tween: Tween
var bounced := false   # for the autotest: the ball went off Pip's tail
var pip_at_bounce := Vector2.ZERO

func _init() -> void:
	level_number = 2
	tray_rect = Rect2(40, 1060, 790, 126)
	run_limit = 12.0

func _after_win_level() -> int:
	return level_number   # no level 03 yet: play this one again

func _build_level() -> void:
	post(Rect2(90, 410, 26, GROUND_Y - 410))
	post(Rect2(1010, 490, 26, GROUND_Y - 490))
	post(Rect2(1460, 370, 26, GROUND_Y - 370))
	shelf(START_SHELF[0], START_SHELF[1])
	shelf(MIDDLE_SHELF[0], MIDDLE_SHELF[1])
	shelf(HIGH_SHELF[0], HIGH_SHELF[1])

	pusher = Node2D.new()
	pusher.set_script(preload("res://scripts/pusher.gd"))
	pusher.position = PUSHER_AT
	pusher.rotation = (START_SHELF[1] - START_SHELF[0]).angle()
	add_child(pusher)

	plank = add_piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_GOAL, SNAP_DISTANCE, false)
	spring = add_piece(preload("res://parts/pip-tail-spring.tscn"), SPRING_TRAY, SPRING_GOAL, SNAP_DISTANCE, false)
	spring.boinged.connect(_on_boing)
	add_pip(PIP_AT)
	add_moss(Vector2(1665, GROUND_Y + 6))
	add_ball(BALL_START)
	add_pot(POT_START)
	add_child(plank)
	add_child(spring)
	add_catch_area(Vector2(1680, GROUND_Y - 260), Vector2(440, 520))
	plank.add_sparkles_to(self)
	spring.add_sparkles_to(self)

	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

## Pip whacks the spring box with his stick; the box then knocks the ball.
func _pip_shot_target() -> Vector2:
	return pusher.to_global(Vector2(-50, -34))

func _on_pip_hit() -> Vector2:
	await pusher.push()
	return PUSH

func _on_run_started() -> void:
	_stop_sparkle()
	bounced = false
	if spring.placed:
		spring.arm(ball, LAUNCH_APEX)

func _on_reset() -> void:
	spring.disarm()
	_since_progress = 0.0

func _on_piece_placed(_piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()

## The ball lands on the tail springboard: Pip feels it from up on his shelf
## (it's his tail!) - boing, surprised face, hat pops off - then cheers.
func _on_boing() -> void:
	bounced = true
	pip_at_bounce = pip.position
	squash_ball(Vector2(1.25, 0.72))
	pip.do_boing()

# ---------- quiet sparkle hint ----------

func _level_process(delta: float) -> void:
	if HINT_SPARKLE_AFTER <= 0.0 or state != State.EDIT or held != null or all_placed():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

## One soft blink where the first missing piece belongs, then quiet again.
func _blink_sparkle() -> void:
	var missing: DraggablePart = plank if not plank.placed else spring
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
	return [[plank, PLANK_GOAL], [spring, SPRING_GOAL]]

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve2   (sloppy drops of both pieces snap; expects a win)
# godot --headless --path game -- --autotest=fail2a   (plank only: no win, automatic reset)
# godot --headless --path game -- --autotest=fail2b   (springboard only: no win, automatic reset)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	checks.append(["no hint hand, no outlines at the start", plank.target.glow == 0.0 and spring.target.glow == 0.0
		and hint_sparkle.modulate.a == 0.0])
	if mode == "solve2":
		press_go()
		checks.append(["Go does nothing with no pieces", state == State.EDIT])
		_since_progress = HINT_SPARKLE_AFTER - 0.2
		await wait(0.6)
		checks.append(["quiet sparkle blinks at the plank's spot after %d s" % HINT_SPARKLE_AFTER,
			hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == PLANK_GOAL])
		test_drop(spring, Vector2(1600, 500))   # far away
		await wait(0.7)
		checks.append(["far drop slides back to the tray", not spring.placed and spring.position.distance_to(SPRING_TRAY) < 2.0])
		test_drop(spring, PLANK_GOAL)           # the wrong spot
		await wait(0.7)
		checks.append(["springboard dropped on the plank's spot goes back", not spring.placed])
		test_drop(plank, PLANK_GOAL + Vector2(95, -85))   # sloppy
		await wait(0.5)
		checks.append(["sloppy plank drop snaps in", plank.placed and plank.position.distance_to(PLANK_GOAL) < 1.0])
		press_go()
		checks.append(["Go still waits for the springboard", state == State.EDIT])
		test_drop(spring, SPRING_GOAL + Vector2(-100, -80))   # sloppy
		await wait(0.5)
		checks.append(["sloppy springboard drop snaps in", spring.placed and spring.position.distance_to(SPRING_GOAL) < 1.0])
		checks.append(["Go lights up", go_button.enabled])
		press_go()
		await wait(0.5)
		checks.append(["the ball waits while Pip lines up his stick", ball.freeze])
		await wait(0.7)
		checks.append(["Pip whacks the box, the box knocks the ball, within 1.2 s", not ball.freeze and ball.linear_velocity.x > 200])
	elif mode == "fail2a":
		test_drop(plank, PLANK_GOAL + Vector2(-60, 40))
		await wait(0.5)
		start_run()
	else:
		test_drop(spring, SPRING_GOAL + Vector2(50, 60))
		await wait(0.5)
		start_run()
	var waited := await wait_for_run(16.0)
	var won := state == State.WON
	if mode == "solve2":
		checks.append(["ball bounced off Pip's tail while Pip stayed on the top shelf", bounced and pip_at_bounce.distance_to(PIP_AT) < 1.0])
		checks.append(["level won (%.1f s)" % waited, won])
		await wait(4.0)
		checks.append(["play-again button shows, with the retry arrow", again_button.visible and again_button.icon == "retry"])
		checks.append(["small home button shows", home_button.visible])
		check_sounds(checks, ["ui_denied", "hint_twinkle", "piece_pick", "piece_wrong", "piece_back", "piece_snap", "ui_go",
			"pip_aim", "pip_strike", "box_whack", "glove_boing", "ball_roll", "tail_boing", "pip_eep", "hat_pop", "pot_clink",
			"moss_catch", "moss_gulp", "jingle_win"])
	else:
		checks.append(["level not won", not won])
		checks.append(["no bounce", not bounced])
		await wait(3.6)
		checks.append(["ball and pot glide back by themselves", state == State.EDIT
			and ball.position.distance_to(BALL_START) < 2.0 and pot.position.distance_to(POT_START) < 2.0])
		checks.append(["placed piece stays put", (plank if mode == "fail2a" else spring).placed])
		checks.append(["Pip never left the top shelf", pip.position.distance_to(PIP_AT) < 1.0 and pip.scale.x < 0])
		# the child tries again with the missing piece: the reset ball must still win
		test_drop(spring if mode == "fail2a" else plank, (SPRING_GOAL if mode == "fail2a" else PLANK_GOAL) + Vector2(40, -60))
		await wait(0.5)
		press_go()
		await wait_for_run(16.0)
		checks.append(["then adding the missing piece wins", state == State.WON and bounced])
		await wait(2.2)   # Moss's gulps
		check_sounds(checks, ["box_whack", "glove_boing", "jingle_fail", "moss_hmm", "tail_boing", "moss_gulp"])
