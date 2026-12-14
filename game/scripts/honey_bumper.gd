extends DraggablePart
## The honey bumper (parts/honey-bumper.md): a round honey drum in a red rubber ring
## that hangs on a peg. When armed for a run, a ball that reaches it is pinged away
## along a fixed, tuned arc to `kick_apex` (scripted, like Pip's tail springboard, so
## the same placement always wins). On a hit it squashes toward the ball, its ring
## flashes and the bee light on top blinks twice.

signal pinged

const BALL_RADIUS := 44.0
## The bumper's radius (the rubber ring's outside).
@export var radius := 70.0
## Highest point of the arc the ball leaves on, in level coordinates. The level sets it.
@export var kick_apex := Vector2(1150, 170)

var ball: RigidBody2D
var armed := false
var face: Node2D
var flash: Sprite2D
var bee: Sprite2D
var _busy := false
var _hit_tween: Tween

func _make_art() -> Node2D:
	var root := Node2D.new()
	var body := _sprite("bumper")
	root.add_child(body)
	var b := _sprite("bee")
	b.position = Vector2(0, -radius - 6)
	root.add_child(b)
	return root

func _build_extra() -> void:
	# the drawn copy (not the shadow) is the one that squashes and lights up
	face = look.get_child(1)
	face.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	bee = face.get_child(1)
	flash = _sprite("flash")
	flash.modulate.a = 0.0
	face.add_child(flash)

func _sprite(name_: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://art/bumper/%s.svg" % name_)
	s.scale = Vector2.ONE * art_scale * 0.5   # imported at 2x
	return s

func arm(the_ball: RigidBody2D, apex: Vector2) -> void:
	ball = the_ball
	kick_apex = apex
	armed = true
	_busy = false

func disarm() -> void:
	armed = false

func _physics_process(delta: float) -> void:
	if not armed or _busy or ball == null or ball.freeze:
		return
	var next := ball.position + ball.linear_velocity * delta
	var reach := radius + BALL_RADIUS
	if ball.position.distance_to(global_position) <= reach or next.distance_to(global_position) <= reach:
		_ping()

func _ping() -> void:
	_busy = true
	armed = false
	var g := float(ProjectSettings.get_setting("physics/2d/default_gravity")) * ball.gravity_scale
	var from := ball.position
	# keep the ball just outside the ring so it leaves cleanly
	var away := (from - global_position).normalized()
	if away == Vector2.ZERO:
		away = Vector2.DOWN
	from = global_position + away * (radius + BALL_RADIUS + 2.0)
	ball.position = from
	var vy := -sqrt(2.0 * g * maxf(from.y - kick_apex.y, 10.0))
	var t_up := -vy / g
	ball.linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	ball.linear_damp = 0.0
	ball.angular_velocity = 0.0
	ball.linear_velocity = Vector2((kick_apex.x - from.x) / t_up, vy)
	Audio.play("bumper_ding")
	pinged.emit()
	_hit_look(away)

## Squash toward the ball, flash the ring, blink the bee twice, wobble back.
func _hit_look(away: Vector2) -> void:
	if _hit_tween:
		_hit_tween.kill()
	face.rotation = away.angle() - PI / 2.0
	bee.rotation = -face.rotation
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_hit_tween = t
	t.set_parallel()
	t.tween_property(face, "scale", Vector2(1.14, 0.8), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(flash, "modulate:a", 1.0, 0.04)
	t.tween_property(bee, "modulate", Color(1.6, 1.5, 1.0), 0.04)
	t.chain().tween_property(face, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_property(flash, "modulate:a", 0.0, 0.35)
	t.tween_property(bee, "modulate", Color.WHITE, 0.12)
	t.chain().tween_property(bee, "modulate", Color(1.6, 1.5, 1.0), 0.08)
	t.chain().tween_property(bee, "modulate", Color.WHITE, 0.2)
	t.chain().tween_callback(func(): face.rotation = 0.0; bee.rotation = 0.0)
