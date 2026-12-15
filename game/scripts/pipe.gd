extends DraggablePart
## The pipe (parts/pipe.md): a fat bent wooden pipe, a U on its side. When armed for a
## run, a ball that comes to its top mouth disappears inside (drawn behind the pipe),
## rides round the bend with a hollow rumble and pops out of the bottom mouth, rolling
## the other way at `exit_speed`. Scripted on purpose: the same placement always works.
## `mirror` turns it to face left (mouths on the left).

signal swallowed
signal popped

## Mouth and bend centres in the art's own pixels, from its middle (see props.py pipe()).
const TOP_MOUTH := Vector2(131, -106)
const BOTTOM_MOUTH := Vector2(131, 104)
const BEND := Vector2(10, -1)
const BEND_R := 105.0
const RIDE_TIME := 0.9
## A ball this close to the top mouth gets swallowed.
const CATCH := 80.0

@export var mirror := false
@export var exit_speed := 420.0

var ball: RigidBody2D
var armed := false
var riding := false
var _ride: Tween

func _make_art() -> Node2D:
	var s := super()
	(s as Sprite2D).flip_h = mirror
	return s

func _side() -> float:
	return -1.0 if mirror else 1.0

## Level coordinates of a point given in the art's pixels.
func _at(p: Vector2) -> Vector2:
	return global_position + Vector2(p.x * _side(), p.y)

func top_mouth() -> Vector2:
	return _at(TOP_MOUTH)

func bottom_mouth() -> Vector2:
	return _at(BOTTOM_MOUTH)

func arm(the_ball: RigidBody2D) -> void:
	ball = the_ball
	armed = true
	riding = false

func disarm() -> void:
	armed = false
	riding = false
	if _ride:
		_ride.kill()
	if ball:
		ball.z_index = 0

func _physics_process(_delta: float) -> void:
	if not armed or riding or ball == null or ball.freeze:
		return
	if ball.position.distance_to(top_mouth()) < CATCH:
		_swallow()

func _swallow() -> void:
	riding = true
	ball.set_deferred("freeze", true)
	ball.z_index = -1          # behind the pipe: gone inside
	Audio.play("pipe_rumble")
	swallowed.emit()
	var from := ball.position
	_ride = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_ride.tween_method(_ride_step.bind(from), 0.0, 1.0, RIDE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# the pipe bulges a little as the ball goes round
	var wob := create_tween()
	for i in 3:
		wob.tween_property(look, "scale", Vector2(1.04, 0.97), RIDE_TIME / 6.0)
		wob.tween_property(look, "scale", Vector2.ONE, RIDE_TIME / 6.0)
	await _ride.finished
	if not armed:
		return
	_pop()

## The path: into the top mouth, along the top arm, round the bend, out along the bottom arm.
func _ride_step(f: float, from: Vector2) -> void:
	var s := _side()
	var arm_len := absf(TOP_MOUTH.x - BEND.x)
	var bend_len := PI * BEND_R
	var total := arm_len * 2.0 + bend_len
	var d := f * total
	var p: Vector2
	if d < arm_len:
		p = TOP_MOUTH.lerp(Vector2(BEND.x, TOP_MOUTH.y), d / arm_len)
		p = Vector2(p.x * s, p.y)
		if f < 0.08:   # ease in from wherever the ball met the mouth
			p = (from - global_position).lerp(p, f / 0.08)
	elif d < arm_len + bend_len:
		var a := -PI / 2.0 - PI * (d - arm_len) / bend_len
		p = BEND + Vector2(cos(a), sin(a)) * BEND_R
		p = Vector2(p.x * s, p.y)
	else:
		p = Vector2(BEND.x, BOTTOM_MOUTH.y).lerp(BOTTOM_MOUTH, (d - arm_len - bend_len) / arm_len)
		p = Vector2(p.x * s, p.y)
	ball.position = global_position + p
	ball.rotation -= 0.25 * s

func _pop() -> void:
	riding = false
	armed = false
	ball.z_index = 0
	Audio.play("pipe_pop")
	popped.emit()
	LevelBase.unfreeze(ball)
	ball.linear_velocity = Vector2(LevelBase.fast(Vector2(exit_speed, 0)).x * _side(), 0)
	ball.angular_velocity = 6.0 * _side()
	var t := create_tween()
	t.tween_property(look, "scale", Vector2(0.94, 1.06), 0.08)
	t.tween_property(look, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
