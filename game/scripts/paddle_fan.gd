extends DraggablePart
## The paddle fan (parts/paddle-fan.md): a paddle wheel on a stand, belted to a little
## fan on top. When armed for a run, a ball that drops onto the paddles spins the wheel
## (clack-clack) and is slowed and let through; while the wheel spins the fan whirrs
## and blows curly wind lines to the right (to the left once it is turned round, in the
## medium levels: `facing`). The level moves what the wind pushes.

signal blow_started
signal blow_stopped

## Axles, in the part's own coordinates (the stand is 200 x 280, centred).
## (at art_scale 1; the scene draws it bigger, see _at())
const WHEEL_AT := Vector2(0, 60)
const FAN_AT := Vector2(0, -78)
const WHEEL_RADIUS := 76.0
const BALL_RADIUS := 44.0
## How long the fan blows, in seconds.
@export var blow_time := 2.6
## How the ball leaves the paddles (slow, dropping through). A level can send it the
## other way, so it doesn't land somewhere it would get stuck.
var drop_velocity := Vector2(70, 120)

var ball: RigidBody2D
var armed := false
var blowing := false
var face: Node2D
var wind: CPUParticles2D
var _spin := 0.0      # radians a second, both wheels
var _busy := false
var _token := 0

func _make_art() -> Node2D:
	var root := Node2D.new()
	root.add_child(_sprite("stand", Vector2.ZERO))
	root.add_child(_sprite("wheel", WHEEL_AT * art_scale))
	root.add_child(_sprite("blades", FAN_AT * art_scale))
	return root

func _build_extra() -> void:
	face = look.get_child(1)
	wind = CPUParticles2D.new()
	wind.position = FAN_AT * art_scale + Vector2(90, 0)
	wind.texture = load("res://art/fan/wind.svg")
	wind.emitting = false
	wind.amount = 7
	wind.lifetime = 1.3
	wind.direction = Vector2.RIGHT
	wind.spread = 6.0
	wind.gravity = Vector2.ZERO
	wind.initial_velocity_min = 420.0
	wind.initial_velocity_max = 520.0
	wind.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	wind.emission_rect_extents = Vector2(10, 46)
	wind.scale_amount_min = 0.35
	wind.scale_amount_max = 0.5
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	wind.color_ramp = fade
	add_child(wind)

## Turned round, the fan blows the other way.
func _apply_facing() -> void:
	super()
	if wind:
		wind.position = FAN_AT * art_scale + Vector2(90 * facing, 0)
		wind.direction = Vector2(facing, 0)

## Which way the wind blows: 1 right, -1 left.
func wind_dir() -> float:
	return float(facing)

func _sprite(name_: String, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://art/fan/%s.svg" % name_)
	s.scale = Vector2.ONE * art_scale * 0.5   # imported at 2x
	s.position = at
	return s

func arm(the_ball: RigidBody2D) -> void:
	ball = the_ball
	armed = true
	_busy = false

func disarm() -> void:
	armed = false
	_busy = false
	_token += 1
	_stop_blowing()
	_spin = 0.0

func _process(delta: float) -> void:
	if _spin == 0.0:
		return
	for copy in [look.get_child(0), face]:
		copy.get_child(1).rotation += _spin * delta
		copy.get_child(2).rotation += _spin * 2.2 * delta

func _physics_process(delta: float) -> void:
	if blowing:
		return
	if _spin != 0.0:
		_spin = move_toward(_spin, 0.0, 6.0 * delta)
	if not armed or _busy or ball == null or ball.freeze:
		return
	var d := ball.position - to_global(WHEEL_AT * art_scale)
	if d.length() < WHEEL_RADIUS * art_scale + BALL_RADIUS and ball.linear_velocity.y > 0.0:
		_hit()

func _hit() -> void:
	# the paddles take the ball's speed and let it drop through, slowly
	ball.linear_velocity = LevelBase.fast(drop_velocity)
	ball.angular_velocity = 4.0
	kick()

## Something hit the paddles (the ball, or a falling block in level 14): spin and blow.
func kick() -> void:
	_busy = true
	armed = false
	Audio.play("fan_clack")
	Audio.play("fan_whirr")
	_spin = 14.0
	blowing = true
	wind.emitting = true
	blow_started.emit()
	_token += 1
	var token := _token
	await Delay.on(self, blow_time)
	if blowing and token == _token:
		_stop_blowing()

func _stop_blowing() -> void:
	if not blowing:
		return
	blowing = false
	wind.emitting = false
	blow_stopped.emit()
