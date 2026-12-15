extends DraggablePart
## Pip's tail springboard (parts/pip-tail-spring.md): Pip's flat tail on a coiled
## spring with a wooden base. When armed for a run, a ball dropping onto it is
## guided onto the middle of the tail, squashes it, and is launched along a fixed,
## tuned arc to `launch_apex`. Scripted on purpose: the same placement must win
## every time (a 5-year-old needs a consistent result more than realism).

signal boinged

## Top of the tail, in the part's own coordinates (the part is 170 tall, centred).
const TAIL_TOP := -82.0
const BALL_RADIUS := 44.0
## A falling ball this far to either side still gets guided onto the tail...
@export var catch_half_width := 230.0
## ...once it is less than this far above it (below the shelf it fell from).
@export var catch_height := 300.0
## Highest point of the launch arc, in level coordinates. The level sets it.
@export var launch_apex := Vector2(1372, 120)
## How deep the tail squashes when the ball lands.
@export var squash_depth := 22.0

var ball   # the ball (a Ball), or in level 13 the honey pot (a RigidBody2D)
var armed := false
var tail: Node2D
var coil: Node2D
var _busy := false
var _wobble: Tween

func _make_art() -> Node2D:
	var root := Node2D.new()
	var base := _part("base", Vector2(0, 63))
	root.add_child(base)
	coil = Node2D.new()                   # pivots on the base so it squashes downward
	coil.position = Vector2(0, 46)
	var c := _part("coil", Vector2(0, -44))
	coil.add_child(c)
	root.add_child(coil)
	tail = Node2D.new()
	tail.position = Vector2(0, -48)
	tail.add_child(_part("tail", Vector2.ZERO))
	root.add_child(tail)
	# the boing squash and wobble run on physics ticks (in step with the ball), so
	# these two are interpolated like the ball to stay smooth on 90/120 Hz screens
	coil.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	tail.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	return root

## A springboard that can turn (medium levels) shows where it will throw: its tail
## tilts up toward that side, like a little ramp.
const TURN_TILT := 0.2
func _apply_facing() -> void:
	super()
	if turnable and tail:
		tail.rotation = -TURN_TILT   # the art is mirrored with `facing`

func _part(name_: String, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://art/tail-spring/%s.svg" % name_)
	s.scale = Vector2.ONE * 0.5   # imported at 2x
	s.position = at
	return s

func arm(the_ball: PhysicsBody2D, apex: Vector2) -> void:
	ball = the_ball
	launch_apex = apex
	armed = true
	_busy = false

func disarm() -> void:
	armed = false

func _contact_point() -> Vector2:
	return global_position + Vector2(0, TAIL_TOP - BALL_RADIUS)

func _gravity() -> float:
	return float(ProjectSettings.get_setting("physics/2d/default_gravity")) * ball.gravity_scale

func _physics_process(delta: float) -> void:
	if not armed or _busy or ball == null or ball.freeze:
		return
	var v: Vector2 = ball.linear_velocity
	var contact := _contact_point()
	if v.y < 250.0 or ball.position.y > contact.y + 2.0:
		return   # rolling, rising, or already beside the spring
	var dy: float = contact.y - ball.position.y
	if absf(ball.position.x - contact.x) > catch_half_width or dy > catch_height:
		return
	# aim the rest of the fall at the middle of the tail
	var g := _gravity()
	var t := (-v.y + sqrt(v.y * v.y + 2.0 * g * dy)) / g
	ball.linear_velocity = Vector2((contact.x - ball.position.x) / maxf(t, delta), v.y)
	# a little early: the ball's shape meets the tail's top edge just before its centre
	# reaches the contact point, and a slow fall would stop on the edge without a boing
	if ball.position.y + v.y * delta >= contact.y - 12.0:
		_boing()

func _boing() -> void:
	_busy = true
	ball.set_deferred("freeze", true)
	await get_tree().physics_frame
	var contact := _contact_point()
	if _wobble:
		_wobble.kill()
	var t := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	# squash: tail and ball go down together, the coil bunches up
	# (+10: the ball squashes flat about its middle, so it sits a bit lower to touch the tail)
	t.tween_property(ball, "position", contact + Vector2(0, squash_depth + 10.0), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(tail, "position:y", -48.0 + squash_depth, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(coil, "scale", Vector2(1.12, 0.62), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(tail, "scale", Vector2(1.08, 0.86), 0.1)
	Audio.play("tail_boing")
	boinged.emit()
	await t.finished
	# release: the tail flicks up past its rest and the ball flies
	var up := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	up.tween_property(ball, "position", contact, 0.05)
	up.tween_property(tail, "position:y", -48.0, 0.05)
	up.tween_property(coil, "scale", Vector2.ONE, 0.05)
	await up.finished
	_launch_ball(contact)
	_wobble = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_wobble.set_parallel()
	_wobble.tween_property(tail, "scale", Vector2(0.94, 1.1), 0.08)
	_wobble.tween_property(coil, "scale", Vector2(0.92, 1.18), 0.08)
	_wobble.tween_property(tail, "position:y", -60.0, 0.08)
	_wobble.chain().tween_property(tail, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_wobble.tween_property(coil, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_wobble.tween_property(tail, "position:y", -48.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	armed = false

## Fixed arc from the tail to the apex: same start, same speed, same landing.
func _launch_ball(from: Vector2) -> void:
	var g := _gravity()
	var vy := -sqrt(2.0 * g * (from.y - launch_apex.y))
	var t_up := -vy / g
	ball.linear_damp_mode = Ball.DAMP_REPLACE
	ball.linear_damp = 0.0
	ball.angular_velocity = 0.0
	LevelBase.unfreeze(ball)
	ball.linear_velocity = Vector2((launch_apex.x - from.x) / t_up, vy)
