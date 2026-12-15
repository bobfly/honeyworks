class_name LevelBase
extends Node2D
## What every level shares: the sky and ground, the ball and the honey pot, Moss and
## Pip, pieces dragged from the tray, the Go button, the funny fail that resets itself,
## Moss's catch-and-chug win and the big button after it, and the --autotest harness.
## A level script extends this, builds its own shelves and pieces in _build_level(),
## and says how its chain starts in _launch().

const INK := Color("2a160a")
const WOOD := Color("a0673a")
const WOOD_DARK := Color("7a4b28")
const GROUND_Y := 1040.0
const GO_POS := Vector2(1790, 1090)
const AGAIN_POS := Vector2(960, 720)

enum State { EDIT, RUNNING, WON, FAILED }
var state := State.EDIT

## Set by each level.
var level_number := 1
var tray_rect := Rect2(40, 1066, 560, 116)
## The level's still picture (sky, hills, ground, shelves, posts, tray) is one baked
## texture made by _tools/art/background.py from the shapes recorded here.
var _art_shelves: Array = []
var _art_posts: Array = []
var _art_rocks: Array = []
var _art_pegs: Array = []
var ball_start := Vector2.ZERO
var pot_start := Vector2.ZERO
## Seconds a run may take before it counts as a miss.
var run_limit := 10.0

var ball: Ball
var ball_squash: Node2D
var ball_sprite: Sprite2D
var pot: RigidBody2D
var pot_wobble: Node2D
var moss: CharacterRig
var pip: CharacterRig
var catch_area: Area2D
var pieces: Array[DraggablePart] = []
var go_button: Node2D
var again_button: Node2D
var home_button: Node2D
## The small house in the top-right corner (next to the speaker): back to the title.
var corner_home: Node2D
## Top left: shows where a piece goes, right away.
var hint_button: Node2D
var hints_asked := 0
var star: Node2D

var held: DraggablePart
var _drag_offset := Vector2.ZERO
var _drag_target := Vector2.ZERO
## Medium levels: how many pieces Go needs (spare pieces stay in the tray); -1 = all.
var pieces_needed := -1
## Where the held piece sat when it was picked up, and where the finger went down
## (a tap that doesn't move turns a turnable piece instead of lifting it off).
var _held_from := Vector2.INF
var _press_at := Vector2.ZERO
var _run_time := 0.0
var _fail_timer := -1.0
var _pot_touched := false
var _pot_falling := false
## The ball's speed one physics step ago (bounce loudness comes from it).
var _ball_prev_speed := 0.0

func _ready() -> void:
	# Everything here moves in _process or by tweens; only the ball and pot use physics
	# interpolation, which keeps them smooth at any screen refresh rate.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_build_ground()
	_build_level()
	if Game.autotest_mode.begins_with("dump"):
		_dump_geometry()
		return
	_add_background()
	var shot_target := _pip_shot_target()
	assert(pip != null and shot_target != Vector2.INF, "every level puts Pip at the start and gives him a shot target")
	if pip and shot_target != Vector2.INF:
		pip.setup_shot(shot_target)
	else:
		push_error("Level %d: Pip must start the puzzle (add_pip + _pip_shot_target)" % level_number)
	_build_ui()
	_maybe_autotest()

# ---------- for each level to fill in ----------

## Shelves, characters, ball, pot, pieces and the catch area.
func _build_level() -> void:
	pass

## Pip starts every puzzle: on Go he hits this point with his stick like a pool cue
## (the ball, or a gadget that then moves the ball). Every level must return one.
func _pip_shot_target() -> Vector2:
	return Vector2.INF

## Called when Pip's stick hits the target. Returns the impulse given to the ball
## (await a gadget here if the stick sets one off first).
func _on_pip_hit() -> Vector2:
	return Vector2.ZERO

func _on_touch() -> void:
	pass

func _on_piece_placed(_piece: DraggablePart) -> void:
	pass

## A piece was tapped and turned round where it sits.
func _on_piece_turned(_piece: DraggablePart) -> void:
	pass

## A piece was bumped off its spot (another was put there) and went back to the tray.
func _on_piece_removed(_piece: DraggablePart) -> void:
	pass

func _on_go_denied() -> void:
	pass

func _on_run_started() -> void:
	pass

func _on_reset() -> void:
	pass

func _level_process(_delta: float) -> void:
	pass

## Pushes [name, passed] pairs onto `checks`. See _maybe_autotest().
func _autotest(_mode: String, _checks: Array) -> void:
	pass

## Where the big button after a win goes: the next level, or this one again.
func _after_win_level() -> int:
	return mini(level_number + 1, Game.LEVELS.size())

# ---------- world ----------

func _add_background() -> void:
	var bg := Sprite2D.new()
	bg.name = "Background"
	bg.texture = load("res://art/bg/level-%02d.svg" % level_number)
	bg.centered = false
	bg.z_index = -10
	add_child(bg)
	move_child(bg, 0)

## Prints the level's still shapes as JSON (for the background baker) and quits.
func _dump_geometry() -> void:
	var data := {"level": level_number, "ground_y": GROUND_Y, "go": [GO_POS.x, GO_POS.y],
		"tray": [tray_rect.position.x, tray_rect.position.y, tray_rect.size.x, tray_rect.size.y],
		"shelves": _art_shelves, "posts": _art_posts, "rocks": _art_rocks, "pegs": _art_pegs}
	print("GEOMETRY " + JSON.stringify(data))
	Game.quit(0)

func _build_ground() -> void:
	static_poly(PackedVector2Array([Vector2(-10, GROUND_Y), Vector2(1930, GROUND_Y), Vector2(1930, 1300), Vector2(-10, 1300)]), Color(0, 0, 0, 0))
	wall(Vector2(-20, 0), Vector2(-20, 1300))
	wall(Vector2(1940, 0), Vector2(1940, 1300))

## A wooden support post (picture only: it is part of the baked background).
func post(r: Rect2) -> void:
	_art_posts.append([r.position.x, r.position.y, r.size.x, r.size.y])

## A wooden shelf: four corners, top edge first (left to right).
func shelf(top_left: Vector2, top_right: Vector2, thickness := 30.0) -> StaticBody2D:
	var d := Vector2(0, thickness)
	_art_shelves.append([top_left.x, top_left.y, top_right.x, top_right.y, thickness])
	return static_poly(PackedVector2Array([top_left, top_right, top_right + d, top_left + d]), Color(0, 0, 0, 0))

## A wooden peg sticking out sideways from a post at height y, ending at tip_x
## (something hangs there). Picture only.
func peg(post_x: float, y: float, tip_x: float) -> void:
	_art_pegs.append([post_x, y, tip_x])

## A round rock sitting on the ground (a seesaw's pivot): a half oval, centre x, half
## width, height. Collision here, picture in the baked background.
func rock(center_x: float, half_width: float, height: float) -> StaticBody2D:
	_art_rocks.append([center_x, half_width, height])
	var pts := PackedVector2Array()
	for i in range(17):
		var a := PI * float(i) / 16.0
		pts.append(Vector2(center_x - cos(a) * half_width, GROUND_Y + 2.0 - sin(a) * (height + 2.0)))
	return static_poly(pts, Color(0, 0, 0, 0))

func static_poly(points: PackedVector2Array, color: Color) -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := CollisionPolygon2D.new()
	shape.polygon = points
	body.add_child(shape)
	body.physics_material_override = material(0.9, 0.1)
	if color.a > 0:
		var p := Polygon2D.new()
		p.polygon = points
		p.color = color
		body.add_child(p)
		outline(points, body, 8.0)
	add_child(body)
	return body

func wall(a: Vector2, b: Vector2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var seg := SegmentShape2D.new()
	seg.a = a
	seg.b = b
	shape.shape = seg
	body.add_child(shape)
	add_child(body)

func outline(points: PackedVector2Array, parent: Node, width: float) -> void:
	var l := Line2D.new()
	l.points = points
	l.closed = true
	l.width = width
	l.default_color = INK
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	parent.add_child(l)

func material(friction: float, bounce: float) -> PhysicsMaterial:
	var m := PhysicsMaterial.new()
	m.friction = friction
	m.bounce = bounce
	return m

## Props are imported at 2x for crisp edges, so their sprites are drawn at half scale.
func sprite(path: String, scale_by: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.scale = Vector2.ONE * scale_by * 0.5
	return s

# ---------- actors ----------

## Pip stands at the start of the chain. `facing_right` mirrors him so his stick
## points right and his tail sits behind him.
func add_pip(at: Vector2, facing_right := true) -> CharacterRig:
	pip = preload("res://characters/pip-beaver.tscn").instantiate()
	pip.flip = facing_right
	pip.position = at
	add_child(pip)
	return pip

func add_moss(at: Vector2) -> CharacterRig:
	moss = preload("res://characters/moss-bear.tscn").instantiate()
	moss.position = at
	add_child(moss)
	return moss

func add_ball(at: Vector2) -> Ball:
	ball_start = at
	ball = Ball.new()
	ball.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	ball.position = at
	ball_squash = Node2D.new()   # stays upright so the squash is always along the impact
	ball.add_child(ball_squash)
	ball_sprite = sprite("res://art/ball.svg", 0.92)
	ball_squash.add_child(ball_sprite)
	ball_squash.add_child(sprite("res://art/ball-shine.svg", 0.92))   # light and outline stay upright
	ball.body_entered.connect(_on_ball_hit)
	add_child(ball)
	return ball

func add_pot(at: Vector2) -> RigidBody2D:
	pot_start = at
	pot = RigidBody2D.new()
	pot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	pot.position = at
	pot.mass = 0.3
	pot.physics_material_override = material(0.6, 0.1)
	pot.freeze = true
	pot.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	pot.contact_monitor = true
	pot.max_contacts_reported = 4
	var ps := CollisionPolygon2D.new()
	ps.polygon = PackedVector2Array([Vector2(-50, -36), Vector2(50, -36), Vector2(42, 56), Vector2(-42, 56)])
	pot.add_child(ps)
	pot_wobble = Node2D.new()
	pot_wobble.position = Vector2(0, 56)   # wobble around the pot's bottom
	pot.add_child(pot_wobble)
	var pot_sprite := sprite("res://art/honey-pot.svg", 0.8)
	pot_sprite.position = Vector2(0, -60)
	pot_wobble.add_child(pot_sprite)
	pot.body_entered.connect(_on_pot_hit)
	add_child(pot)
	return pot

## Where the falling pot counts as caught by Moss.
func add_catch_area(center: Vector2, size: Vector2) -> void:
	catch_area = Area2D.new()
	var cs := CollisionShape2D.new()
	var cr := RectangleShape2D.new()
	cr.size = size
	cs.shape = cr
	catch_area.add_child(cs)
	catch_area.position = center
	catch_area.body_entered.connect(_on_catch)
	add_child(catch_area)

## Adds a draggable piece from its part scene. Call add_piece_sparkles() once the
## other actors are in, so the sparkles draw on top.
func add_piece(scene: PackedScene, tray: Vector2, goal: Vector2, snap_distance: float, ghost_always_shown := true) -> DraggablePart:
	var p: DraggablePart = scene.instantiate()
	p.tray_pos = tray
	p.goal_pos = goal
	p.snap_distance = snap_distance
	if not ghost_always_shown:
		p.ghost_range = 420.0
	p.attach_helpers(self, ghost_always_shown)
	pieces.append(p)
	return p

func all_placed() -> bool:
	return pieces.all(func(p: DraggablePart): return p.placed)

## Go lights up: every piece in, or (with spares) as many as the machine needs.
func ready_to_go() -> bool:
	if pieces_needed < 0:
		return all_placed()
	return pieces.filter(func(p: DraggablePart): return p.placed).size() >= pieces_needed

## Every needed piece on its own spot, facing the right way (medium levels' hints).
func all_right() -> bool:
	var right := pieces.filter(func(p: DraggablePart): return p.placed_right()).size()
	return right >= (pieces.size() if pieces_needed < 0 else pieces_needed)

func _build_ui() -> void:
	go_button = Node2D.new()
	go_button.set_script(preload("res://scripts/round_button.gd"))
	go_button.position = GO_POS
	add_child(go_button)
	go_button.enabled = false

	star = Node2D.new()
	star.set_script(preload("res://scripts/reward_star.gd"))
	star.position = Vector2(960, 360)
	star.visible = false
	add_child(star)

	again_button = Node2D.new()
	again_button.set_script(preload("res://scripts/round_button.gd"))
	again_button.radius = 120.0
	again_button.icon = "next" if _after_win_level() != level_number else "retry"
	again_button.position = AGAIN_POS
	again_button.visible = false
	add_child(again_button)

	corner_home = Node2D.new()
	corner_home.set_script(preload("res://scripts/round_button.gd"))
	corner_home.radius = 46.0
	corner_home.icon = "home"
	corner_home.tone = "orange"
	add_child(corner_home)
	# the hint button, top left: shows where a piece goes right away (no waiting)
	hint_button = Node2D.new()
	hint_button.set_script(preload("res://scripts/round_button.gd"))
	hint_button.radius = 56.0
	hint_button.icon = "hint"
	hint_button.tone = "teal"
	add_child(hint_button)
	_place_corner_home()
	Game.screen_fitted.connect(_place_corner_home)

	# small house button, only after a win on later levels: back to the title screen
	home_button = Node2D.new()
	home_button.set_script(preload("res://scripts/round_button.gd"))
	home_button.radius = 64.0
	home_button.icon = "home"
	home_button.color = Color("f2a23a")
	home_button.position = AGAIN_POS + Vector2(-260, 60)
	home_button.visible = false
	add_child(home_button)

## Next to the speaker button, in the top right corner of the real screen.
func _place_corner_home() -> void:
	corner_home.position = Vector2(1740 + Game.margin.x, 66 - Game.margin.y)
	hint_button.position = Vector2(80 - Game.margin.x, 76 - Game.margin.y)

# ---------- input ----------

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	if Game.busy:
		return
	var p := get_global_mouse_position()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_on_touch()
			if corner_home.hit(p):
				press_title(corner_home)
			elif hint_button.hit(p):
				press_hint()
			elif again_button.hit(p):
				press_again()
			elif home_button.hit(p):
				press_home()
			elif go_button.hit(p):
				press_go()
			elif state == State.EDIT and held == null:
				var piece := _piece_at(p)
				if piece:
					pick_up(piece, p)
		elif held:
			drop(_drag_target)
	elif event is InputEventMouseMotion and held:
		_drag_target = (p + _drag_offset).clamp(Vector2(200, 80), Vector2(1720, 1130))

## The hint button: blinks the sparkle at the next empty spot right now; with every
## piece in, it nudges the Go button instead. Only while building (not during a run).
func press_hint() -> void:
	hint_button.wiggle()
	if state != State.EDIT or held != null:
		Audio.play("ui_denied")
		return
	hints_asked += 1
	_on_hint_pressed()

## Levels with their own hint (level 01's hand) override this.
func _on_hint_pressed() -> void:
	if ready_to_go():
		Audio.play("hint_twinkle")
		go_button.wiggle()
	elif has_method("_blink_sparkle"):
		call("_blink_sparkle")

func press_again() -> void:
	if again_button.visible and not Game.busy:
		Audio.play("ui_again" if again_button.icon == "retry" else "ui_tap")
		Game.goto_level(_after_win_level(), again_button.position)

func press_home() -> void:
	if home_button.visible:
		press_title(home_button)

## A house button: back to the title screen (the music keeps playing).
func press_title(button: Node2D = null) -> void:
	if Game.busy:
		return
	Audio.play("ui_tap")
	Game.goto_title(button.position if button else Vector2(960, 600))

## The back gesture: to the title screen.
func go_back() -> void:
	press_title()

func _piece_at(p: Vector2) -> DraggablePart:
	for i in range(pieces.size() - 1, -1, -1):
		if pieces[i].contains(p):
			return pieces[i]
	return null

func pick_up(piece: DraggablePart, p: Vector2) -> void:
	held = piece
	_held_from = piece.spot
	_press_at = p
	_drag_offset = piece.position - p
	_drag_target = piece.position
	if piece.placed:
		go_button.enabled = false
	piece.lift()
	piece.z_index = 1
	Audio.play("piece_pick")
	Audio.play("piece_lift")

## Drops near the piece's spot snap in with a pop; anywhere else slides back to the tray.
func drop(at: Vector2) -> void:
	var piece := held
	held = null
	piece.z_index = 0
	moss.clear_look()
	pip.clear_look()
	# a tap on a placed piece that can turn: it turns round where it is
	if piece.turnable and _held_from != Vector2.INF and get_global_mouse_position().distance_to(_press_at) < 24.0:
		piece.snap(_held_from)
		piece.turn()
		Audio.play("piece_turn")
		go_button.enabled = ready_to_go()
		_on_piece_turned(piece)
		return
	var spot := piece.nearest_spot(at)
	if spot != Vector2.INF:
		# a spot holds one piece: one already there goes back to the tray
		for other in pieces:
			if other != piece and other.placed and other.spot == spot:
				other.placed = false
				other.target_for(spot).visible = true
				other.spot = Vector2.INF
				if other.turn_badge:
					other.turn_badge.visible = false
				other.send_back()
				Audio.play("piece_back", -4.0)
				_on_piece_removed(other)
		piece.snap(spot)
		Audio.play("piece_snap")
		pip.do_cheer()
		go_button.enabled = ready_to_go()
		_on_piece_placed(piece)
	else:
		# dropped out in the machine (not back in the tray): a little bonk first
		if not tray_rect.grow(40).has_point(at):
			Audio.play("piece_wrong")
		piece.send_back()
		Audio.play("piece_back")

func _process(delta: float) -> void:
	for piece in pieces:
		if piece == held:
			piece.position = piece.position.lerp(_drag_target, 1.0 - exp(-22.0 * delta))
			piece.target.glow = clampf(1.0 - piece.position.distance_to(piece.goal_pos) / piece.ghost_range, 0.0, 1.0)
			for i in piece.alt_spots.size():
				piece.alt_targets[i].glow = clampf(1.0 - piece.position.distance_to(piece.alt_spots[i]) / piece.ghost_range, 0.0, 1.0)
			moss.look_at_global(piece.global_position)
			pip.look_at_global(piece.global_position)
		else:
			for g in piece.all_targets():
				if g.glow > 0.0:
					g.glow = move_toward(g.glow, 0.0, delta * 2.0)
	_level_process(delta)

# ---------- play ----------

func press_go() -> void:
	if state != State.EDIT:
		return
	if not ready_to_go():
		go_button.wiggle()
		Audio.play("ui_denied")
		_on_go_denied()
		return
	Audio.play("ui_go")
	start_run()

func start_run() -> void:
	state = State.RUNNING
	_on_run_started()
	go_button.hide_away()
	_run_time = 0.0
	_fail_timer = -1.0
	_pot_touched = false
	_pot_falling = false
	moss.look_at_global(ball.global_position)
	await pip.do_shot()
	var impulse: Vector2 = await _on_pip_hit()
	moss.clear_look()
	ball.linear_velocity = Vector2.ZERO
	ball.angular_velocity = 0.0
	pot.linear_velocity = Vector2.ZERO
	pot.angular_velocity = 0.0
	unfreeze(ball)
	unfreeze(pot)
	ball.apply_central_impulse(fast(impulse))
	if OS.has_environment("BALL_PREDICT"):
		_predicted = Ball.predict(self, ball.position, ball.linear_velocity, 4.0)
		_predicted.insert(0, ball.position)   # the ball moves after this level's step
		_predict_i = 0



## The levels' throws and pushes were tuned at the old, floaty gravity (1400). Gravity
## is stronger now so falls look natural; a speed scaled by this keeps the same path,
## just quicker, like the real thing.
const TUNED_GRAVITY := 1400.0
static func fast(v: Vector2) -> Vector2:
	return v * sqrt(float(ProjectSettings.get_setting("physics/2d/default_gravity")) / TUNED_GRAVITY)

## A frozen body moved by a tween keeps its old place in the physics server, and
## jumps back there when unfrozen. Call this before unfreezing it.
static func sync_body(b: PhysicsBody2D) -> void:
	if b is Ball:
		return   # the ball goes where its node is
	PhysicsServer2D.body_set_state(b.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, b.global_transform)

## Unfreezes a body that a tween moved. Continuous collision is off for its first
## steps: it would sweep the shape from where the body was frozen to where it is now,
## and stop it on any shelf in between.
static func unfreeze(b: PhysicsBody2D) -> void:
	if b is Ball:
		b.freeze = false
		return
	var rb := b as RigidBody2D
	sync_body(rb)
	var ccd := rb.continuous_cd
	rb.continuous_cd = RigidBody2D.CCD_MODE_DISABLED
	rb.freeze = false
	if ccd != RigidBody2D.CCD_MODE_DISABLED:
		for i in 4:
			await rb.get_tree().physics_frame
		rb.continuous_cd = ccd

## --- BALL_PREDICT check: the predicted path against the real one, frame by frame.
var _predicted := PackedVector2Array()
var _predict_i := -1

func _check_prediction() -> void:
	if _predict_i < 0 or _predict_i >= _predicted.size():
		return
	var d := ball.position.distance_to(_predicted[_predict_i])
	if _predict_i % 15 == 0 or d > 3.0:
		print("predict step=%d real=%s predicted=%s off=%.1f" % [_predict_i, ball.position.round(), _predicted[_predict_i].round(), d])
	_predict_i = -1 if d > 3.0 else _predict_i + 1

func _physics_process(delta: float) -> void:
	_check_prediction()
	# keep the ball's squash upright while the picture rolls with the ball
	ball_squash.rotation = -ball.rotation
	ball_sprite.rotation = ball.rotation
	_ball_sound()
	if state != State.RUNNING:
		return
	_run_time += delta
	if not _pot_falling and not pot.freeze and pot.linear_velocity.y > 380.0:
		_pot_falling = true
		Audio.play("pot_fall")
	if Game.trace:
		_hang_watch(delta)
	if Game.trace and Engine.get_physics_frames() % 6 == 0:
		print("trace t=%.2f ball=%s v=%s pot=%s" % [_run_time, ball.position.round(), ball.linear_velocity.round(), pot.position.round()])
	if (_is_miss() or _run_time > run_limit) and _fail_timer < 0:
		_fail_timer = 1.2
	if _fail_timer >= 0:
		_fail_timer -= delta
		if _fail_timer < 0:
			_fail()

var _hang_t := 0.0
var _hang_kind := ""
## For --trace: reports each stretch where the ball stops in the air (frozen by a
## script, or free but still with nothing under it).
func _hang_watch(delta: float) -> void:
	var kind := ""
	if ball.freeze:
		kind = "frozen"
	elif ball.get_contact_count() == 0 and ball.linear_velocity.length() < 60.0:
		kind = "still-in-air"
	if kind == _hang_kind and kind != "":
		_hang_t += delta
		return
	if _hang_kind != "" and _hang_t > 0.12:
		print("HANG %s %.2fs ending t=%.2f at %s" % [_hang_kind, _hang_t, _run_time, ball.position.round()])
	_hang_kind = kind
	_hang_t = 0.0

## The ball is down on the ground while the pot never left its shelf, or the pot hit the ground.
func _is_miss() -> bool:
	var lost := ball.position.y > GROUND_Y - 120 and pot.position.y < pot_start.y + 130
	var pot_on_ground := pot.position.y > GROUND_Y - 80
	return lost or pot_on_ground

## The rolling sound: only while the ball touches something and moves; it gets higher
## and louder the faster it rolls.
func _ball_sound() -> void:
	var speed := 0.0 if ball.freeze else ball.linear_velocity.length()
	var touching := not ball.freeze and ball.get_contact_count() > 0
	var level := clampf((speed - 40.0) / 700.0, 0.0, 1.0) if touching else 0.0
	Audio.loop("ball_roll", level, 0.75 + 0.55 * clampf(speed / 1000.0, 0.0, 1.0))
	_ball_prev_speed = speed

func _exit_tree() -> void:
	Audio.stop_loop("ball_roll")

func _on_ball_hit(_body: Node) -> void:
	# loudness from how fast the ball was going just before it hit
	var hit := _ball_prev_speed
	if hit > 120.0:
		Audio.play("ball_bounce", linear_to_db(clampf(hit / 1100.0, 0.12, 1.0)))
	if ball.linear_velocity.length() < 200:
		return
	squash_ball(Vector2(1.2, 0.8))

## Squashes the ball; a hard squash squeaks.
func squash_ball(amount: Vector2) -> void:
	if absf(amount.x - 1.0) >= 0.18:
		Audio.play("ball_squeak")
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(ball_squash, "scale", amount, 0.06)
	t.tween_property(ball_squash, "scale", Vector2(0.92, 1.08), 0.08)
	t.tween_property(ball_squash, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _on_pot_hit(body: Node) -> void:
	if body != ball and _pot_falling:
		Audio.play("pot_clink", -4.0)   # the pot lands somewhere
		return
	if body != ball or _pot_touched:
		return
	_pot_touched = true
	Audio.play("pot_clink")
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for a in [0.14, -0.1, 0.06, 0.0]:
		t.tween_property(pot_wobble, "rotation", a, 0.08).set_trans(Tween.TRANS_SINE)

func _fail() -> void:
	state = State.FAILED
	Audio.jingle("fail")
	moss.do_shrug()
	await Delay.on(self, 2.0)
	await _reset_props()
	state = State.EDIT
	pip.resume()
	go_button.enabled = ready_to_go()
	go_button.pop_in()
	_on_reset()

## The ball reached `body`: its centre is within `reach`, or it touched it (the ball
## stops on the surface of what it hits, so a fast one may never get closer).
func ball_reached(body: Node2D, reach: float) -> bool:
	return ball.position.distance_to(body.position) < reach or ball.touched(body)

## Ball and pot glide back to where they started; placed pieces stay put.
func _reset_props() -> void:
	ball.set_deferred("freeze", true)
	pot.set_deferred("freeze", true)
	ball.linear_damp_mode = Ball.DAMP_COMBINE
	ball.linear_damp = 0.0
	await get_tree().physics_frame
	var t := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for b: Array in [[ball, ball_start], [pot, pot_start]]:
		t.tween_property(b[0], "position", b[1], 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(b[0], "rotation", 0.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Audio.play("piece_back", -4.0)
	await t.finished
	ball.linear_velocity = Vector2.ZERO
	ball.angular_velocity = 0.0
	sync_body(ball)
	sync_body(pot)

func _on_catch(body: Node) -> void:
	if body != pot or state != State.RUNNING:
		return
	state = State.WON
	pot.set_deferred("freeze", true)
	# the pot flies into Moss's paws, then his own animation takes over
	var t := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(pot, "position", moss.catch_point_global(), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(pot, "rotation", 0.0, 0.25)
	t.tween_property(pot_wobble, "scale", Vector2.ONE * 0.78, 0.25)
	t.chain().tween_callback(pot.hide)
	moss.catch_and_eat()
	pip.do_happy_dance()
	Game.mark_won(level_number)
	Game.unlock(level_number + 1)
	print("LEVEL_WON")
	await Delay.on(self, 3.6)
	Audio.jingle("win")
	star.bounce_in()
	again_button.pop_in()
	if level_number > 1:
		home_button.pop_in()
	_on_won()

## After the win's star and buttons are in: a level can add a bigger celebration.
func _on_won() -> void:
	pass

## For the soak test: each piece with the spot it goes in, as [piece, goal].
func soak_pieces() -> Array:
	return []

# ---------- automated check ----------
# godot --headless --path game -- --autotest=<mode>
# The level fills `checks` in _autotest(); this prints them and quits with 0 (pass) or 1.

func _maybe_autotest() -> void:
	var mode := Game.autotest_mode
	if mode in ["", "soak", "audio", "menu"] or mode.begins_with("shot"):   # these drive levels from Game (soak.gd, audio_check.gd, menu_check.gd)
		return
	var checks := []
	Audio.played.clear()
	if mode.begins_with("hint"):
		await _hint_check(checks)
	else:
		await _autotest(mode, checks)
	var ok := not checks.is_empty()
	for c in checks:
		print("  %s %s" % ["ok  " if c[1] else "FAIL", c[0]])
		ok = ok and c[1]
	var detail := "ball=%s pot=%s" % [ball.position.round(), pot.position.round()]
	print("AUTOTEST %s mode=%s won=%s %s" % ["PASS" if ok else "FAIL", mode, state == State.WON, detail])
	Game.quit(0 if ok else 1)

## hintN: the hint button, pressed at the start, shows the next spot right away.
func _hint_check(checks: Array) -> void:
	await wait(1.0)
	press_hint()
	await wait(0.5)
	var sparkle: Variant = get("hint_sparkle")
	var shown := false
	if sparkle != null:
		shown = sparkle.modulate.a > 0.2 and pieces.any(func(p: DraggablePart): return p.goal_pos.distance_to(sparkle.position) < 2.0)
	elif get("hand") != null:
		shown = get("hand").visible
	checks.append(["level %02d: the hint button shows where a piece goes, right away" % level_number, shown])
	checks.append(["it asked once", hints_asked == 1])

## Checks that each of these sounds played at least once since the test started.
## The icon the big button after a win should show: an arrow on to the next level,
## or "play again" on the last one.
func expected_again_icon() -> String:
	return "next" if level_number < Game.LEVELS.size() else "retry"

func check_sounds(checks: Array, ids: Array) -> void:
	var silent := ids.filter(func(id): return not Audio.played.has(id))
	checks.append(["every event made its sound %s" % [("- silent: %s" % [silent]) if silent else "(%d sounds)" % ids.size()], silent.is_empty()])

func wait(seconds: float) -> void:
	await Delay.on(self, seconds)

## Waits for a run to end (or `limit` seconds); returns the seconds waited.
func wait_for_run(limit := 13.0) -> float:
	var waited := 0.0
	while waited < limit and state == State.RUNNING:
		await wait(0.25)
		waited += 0.25
	return waited

## Drags `piece` and lets go at `at`, as a finger would.
func test_drop(piece: DraggablePart, at: Vector2, face := 0) -> void:
	_on_touch()
	pick_up(piece, piece.position)
	drop(at)
	if face != 0 and piece.placed and piece.facing != face:
		test_tap(piece)

## A tap on a placed piece (turns a turnable one round).
func test_tap(piece: DraggablePart) -> void:
	_on_touch()
	pick_up(piece, piece.position)
	_press_at = get_global_mouse_position()
	drop(piece.position)
