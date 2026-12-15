extends HardLevel
## Level 51 - Little Maze. Three shelves like stairs, and at each end something turns
## the ball back. Pip's ball rolls right along the top shelf into the pipe, which turns
## it round onto the middle shelf going left; off that shelf's end it hits the honey
## bumper, DING, which sends it back right onto the bottom shelf, over the plank bridge
## and into the honey pot, which tips down to Moss.

const PIP_SHELF := [Vector2(60, 275), Vector2(1100, 315)]
const MID_SHELF := [Vector2(380, 560), Vector2(1080, 525)]
const LOW_A := [Vector2(330, 860), Vector2(700, 872)]
const LOW_B := [Vector2(1090, 872), Vector2(1500, 884)]
const BALL_START := Vector2(440, 248)
const PIP_AT := Vector2(270, 283)
const PIP_SHOT := Vector2(560, -20)
const PIPE_GOAL := Vector2(1241, 377)
const BUMPER_GOAL := Vector2(250, 760)
const BUMPER_APEX := Vector2(380, 665)
const PLANK_GOAL := Vector2(895, 872)
const POT_START := Vector2(1440, 840)
const POT_KNOCK := Vector2(260, -220)
const MOSS_AT := Vector2(1760, GROUND_Y + 6)
const PIPE_TRAY := Vector2(1260, 1120)
const BUMPER_TRAY := Vector2(1470, 1122)
const PLANK_TRAY := Vector2(1680, 1122)

var pipe: DraggablePart
var bumper: DraggablePart
var plank: DraggablePart
## For the checks.
var piped := false
var pinged := false
var knocked := false

func _init() -> void:
	level_number = 51
	tray_rect = Rect2(1100, 1060, 780, 126)
	run_limit = 14.0

func _build_level() -> void:
	post(Rect2(90, 300, 26, GROUND_Y - 300))
	post(Rect2(1060, 335, 26, 525 - 335 - 40))
	post(Rect2(420, 580, 26, 860 - 580 - 20))
	post(Rect2(1040, 545, 26, GROUND_Y - 545))
	post(Rect2(120, BUMPER_GOAL.y - 24, 26, GROUND_Y - BUMPER_GOAL.y + 24))
	peg(133, BUMPER_GOAL.y, BUMPER_GOAL.x)
	post(Rect2(660, 895, 26, GROUND_Y - 895))
	post(Rect2(1130, 895, 26, GROUND_Y - 895))
	post(Rect2(1460, 905, 26, GROUND_Y - 905))
	shelf(PIP_SHELF[0], PIP_SHELF[1])
	shelf(MID_SHELF[0], MID_SHELF[1])
	shelf(LOW_A[0], LOW_A[1])
	shelf(LOW_B[0], LOW_B[1])
	pipe = piece(preload("res://parts/pipe.tscn"), PIPE_TRAY, PIPE_GOAL)
	pipe.facing = -1
	pipe.right_facing = -1
	pipe.swallowed.connect(func(): pip.look_at_global(pipe.top_mouth()))
	pipe.popped.connect(func(): piped = true; pip.clear_look(); pip.do_boing(); squash_ball(Vector2(1.2, 0.8)))
	bumper = piece(preload("res://parts/honey-bumper.tscn"), BUMPER_TRAY, BUMPER_GOAL)
	bumper.pinged.connect(func(): pinged = true; moss.look_at_global(POT_START))
	plank = piece(preload("res://parts/plank.tscn"), PLANK_TRAY, PLANK_GOAL)
	add_pip(PIP_AT)
	add_moss(MOSS_AT)
	add_ball(BALL_START)
	add_pot(POT_START)
	add_pieces()
	add_catch_area(Vector2(MOSS_AT.x, GROUND_Y - 220), Vector2(300, 400))

func _pip_shot_target() -> Vector2:
	return BALL_START + Vector2(-44, 0)

func _on_pip_hit() -> Vector2:
	squash_ball(Vector2(0.85, 1.12))
	return PIP_SHOT

func _on_run_started() -> void:
	super()
	piped = false
	pinged = false
	knocked = false
	if pipe.placed:
		pipe.arm(ball)
	if bumper.placed:
		bumper.arm(ball, BUMPER_APEX)

func _on_reset() -> void:
	super()
	pipe.disarm()
	bumper.disarm()
	moss.clear_look()

func _medium_process(_delta: float) -> void:
	if state == State.RUNNING and pinged and not knocked and not ball.freeze \
			and ball.position.distance_to(pot.position) < 100.0:
		knocked = true
		Audio.play("pot_clink")
		pot.linear_velocity = LevelBase.fast(POT_KNOCK)
		pot.angular_velocity = 3.0
		ball.linear_velocity = LevelBase.fast(Vector2(-100, -40))

# ---------- automated check ----------
# godot --headless --path game -- --autotest=solve51    (pipe, bumper, plank: right, left, right, into the pot)
# godot --headless --path game -- --autotest=fail51     (no plank: Go waits; hint at the plank's spot; add it; win)

func _autotest(mode: String, checks: Array) -> void:
	await wait(1.0)
	if mode == "solve51":
		await check_quiet_sparkle(checks)
		await place_all_right()
		checks.append(["pipe, bumper and plank in", all_right() and go_button.enabled])
		press_go()
		await wait_for_run(16.0)
		checks.append(["right, pipe, left, ding, right, into the pot: won", piped and pinged and knocked and state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["piece_snap", "ui_go", "pipe_pop", "bumper_ding", "pot_clink", "moss_gulp", "jingle_win"])
	else:
		test_drop(pipe, PIPE_GOAL)
		test_drop(bumper, BUMPER_GOAL)
		await wait(0.6)
		press_go()
		await wait(0.3)
		checks.append(["no plank: Go waits", state == State.EDIT])
		press_hint()
		await wait(0.4)
		checks.append(["the hint points at the plank's spot", hint_sparkle.modulate.a > 0.2 and hint_sparkle.position == PLANK_GOAL])
		test_drop(plank, PLANK_GOAL)
		await wait(0.6)
		press_go()
		await wait_for_run(16.0)
		checks.append(["with the plank it wins", state == State.WON])
		await wait(4.0)
		check_sounds(checks, ["ui_denied", "bumper_ding", "moss_gulp"])
