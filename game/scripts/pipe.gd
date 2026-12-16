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
const RIDE_TIME := 0.75
## In: the ball rolls into the mouth's dark hole, shrinking and going dark (0.15 s).
const GULP_TIME := 0.15
## Out: it comes out of the dark hole the same way, growing and lighting up (0.1 s).
const SPIT_TIME := 0.1
## A ball this close to the top mouth gets swallowed.
const CATCH := 80.0
## The lump that runs round the pipe while the ball is inside. The tube's half width is
## 56 (its ink line ends at ~60): the swelling sticks out past it by ~10 px.
const LUMP_R := 66.0
const LUMP_INK := 73.0
const WOOD := Color("c98d4e")
const WOOD_LIGHT := Color("e6b77c")
const INK := Color("2b1a12")

@export var mirror := false
@export var exit_speed := 420.0

var ball: Ball
var armed := false
var riding := false
var _ride: Tween
var _fx: Tween
var _lump: Node2D          # over the pipe: plain wood that hides the tube's own ink line
var _lump_back: Node2D     # under the pipe: the swelling's ink rim, seen only past the tube
var _puff: CPUParticles2D

func _make_art() -> Node2D:
	var s := super()
	(s as Sprite2D).flip_h = mirror
	return s

func _ready() -> void:
	super()
	_lump_back = Node2D.new()
	_lump_back.visible = false
	_lump_back.draw.connect(func():
		_lump_back.draw_circle(Vector2.ZERO, LUMP_INK, INK)
		_lump_back.draw_circle(Vector2.ZERO, LUMP_R, WOOD))
	add_child(_lump_back)
	move_child(_lump_back, 0)
	_lump = Node2D.new()
	_lump.visible = false
	_lump.draw.connect(_draw_lump)
	add_child(_lump)
	_puff = CPUParticles2D.new()
	_puff.emitting = false
	_puff.one_shot = true
	_puff.amount = 16
	_puff.lifetime = 0.5
	_puff.explosiveness = 1.0
	_puff.texture = load("res://art/sparkle.svg")
	_puff.direction = Vector2(_side(), -0.2)
	_puff.spread = 55
	_puff.initial_velocity_min = 220
	_puff.initial_velocity_max = 460
	_puff.damping_min = 300
	_puff.damping_max = 500
	_puff.gravity = Vector2(0, 200)
	_puff.angular_velocity_min = -300
	_puff.angular_velocity_max = 300
	_puff.scale_amount_min = 0.15
	_puff.scale_amount_max = 0.35
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 0.97, 0.85), Color(1, 1, 1, 0)])
	_puff.color_ramp = fade
	_puff.position = Vector2(BOTTOM_MOUTH.x * _side(), BOTTOM_MOUTH.y)
	add_child(_puff)

## The swelling's face, over the pipe: just a little shine on top, so
## the pipe's own wood and grain show through and it reads as the tube bulging.
func _draw_lump() -> void:
	_lump.draw_arc(Vector2(0, 6), LUMP_R - 16.0, PI * 1.3, PI * 1.62, 10, Color(WOOD_LIGHT, 0.6), 10.0, true)

func _set_lump(on: bool) -> void:
	_lump.visible = on
	_lump_back.visible = on

func _side() -> float:
	return (-1.0 if mirror else 1.0) * facing

## The ball pops out going the mouths' way.
func push_dir() -> float:
	return _side()

## Turned round (medium levels): the mouths swap sides and the puff follows.
func _apply_facing() -> void:
	super()
	if _puff:
		_puff.direction = Vector2(_side(), -0.2)

## Level coordinates of a point given in the art's pixels.
func _at(p: Vector2) -> Vector2:
	return global_position + Vector2(p.x * _side(), p.y)

func top_mouth() -> Vector2:
	return _at(TOP_MOUTH)

func bottom_mouth() -> Vector2:
	return _at(BOTTOM_MOUTH)

func arm(the_ball: Ball) -> void:
	ball = the_ball
	armed = true
	riding = false

func disarm() -> void:
	armed = false
	riding = false
	for t: Tween in [_ride, _fx]:
		if t:
			t.kill()
	_set_lump(false)
	look.position = Vector2.ZERO
	if placed:
		look.scale = Vector2.ONE
	if ball:
		_show_ball(1.0, Color.WHITE)
		ball.visible = true

## The ball's picture (it squashes upright: the level's ball_squash node).
func _ball_look() -> Node2D:
	for c in ball.get_children():
		if c is Node2D and not c is CollisionShape2D:
			return c
	return ball

func _show_ball(size: float, tint: Color) -> void:
	_ball_look().scale = Vector2.ONE * size
	ball.modulate = tint

func _physics_process(_delta: float) -> void:
	if not armed or riding or ball == null or ball.freeze:
		return
	if ball.position.distance_to(top_mouth()) < CATCH:
		_swallow()

## GULP: the ball rolls into the dark hole (smaller and darker as it goes in), the mouth
## swallows with a little swell, and a lump runs round the pipe with a hollow rumble.
## At the bottom the pipe swells, and POP: out it comes, lighting up, with a puff.
func _swallow() -> void:
	riding = true
	ball.set_deferred("freeze", true)
	Audio.play("pipe_rumble")
	swallowed.emit()
	var dark := Color(0.32, 0.24, 0.2)
	_fx = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_fx.tween_property(ball, "position", top_mouth(), GULP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_fx.tween_property(_ball_look(), "scale", Vector2.ONE * 0.45, GULP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_fx.tween_property(ball, "modulate", dark, GULP_TIME)
	await _fx.finished
	if not armed:
		return
	ball.visible = false
	_show_ball(1.0, Color.WHITE)
	_ride_step(0.0)
	_set_lump(true)
	_ride = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_ride.tween_method(_ride_step, 0.0, 1.0, RIDE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _ride.finished
	if not armed:
		return
	# out of the dark hole: small and dark, growing and lighting up as it comes
	_set_lump(false)
	var s := _side()
	ball.position = bottom_mouth() - Vector2(34 * s, 0)
	_show_ball(0.45, dark)
	ball.visible = true
	_fx = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_fx.tween_property(ball, "position", bottom_mouth(), SPIT_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fx.tween_property(_ball_look(), "scale", Vector2.ONE, SPIT_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_fx.tween_property(ball, "modulate", Color.WHITE, SPIT_TIME)
	await _fx.finished
	if not armed:
		return
	_pop()

## The lump runs in along the top arm, round the bend and out along the bottom arm,
## swelling as it goes, then bigger just before the end (the pipe gets ready to spit).
func _ride_step(f: float) -> void:
	var s := _side()
	var arm_len := absf(TOP_MOUTH.x - BEND.x)
	var bend_len := PI * BEND_R
	var total := arm_len * 2.0 + bend_len
	var d := f * total
	var p: Vector2
	if d < arm_len:
		p = TOP_MOUTH.lerp(Vector2(BEND.x, TOP_MOUTH.y), d / arm_len)
	elif d < arm_len + bend_len:
		var a := -PI / 2.0 - PI * (d - arm_len) / bend_len
		p = BEND + Vector2(cos(a), sin(a)) * BEND_R
	else:
		p = Vector2(BEND.x, BOTTOM_MOUTH.y).lerp(BOTTOM_MOUTH, (d - arm_len - bend_len) / arm_len)
	p = Vector2(p.x * s, p.y)
	# keep the lump inside the tube near the mouths (start a little in, stop short)
	var inset := 40.0 * (1.0 - smoothstep(0.0, 0.12, f)) + 50.0 * smoothstep(0.84, 1.0, f)
	var at := p - Vector2(s * inset, 0)
	var swell := 1.0 + 0.1 * smoothstep(0.6, 0.9, f)   # bigger near the end: ready to spit
	var a := smoothstep(0.0, 0.08, f) * (1.0 - smoothstep(0.92, 1.0, f))
	for n: Node2D in [_lump, _lump_back]:
		n.position = at
		n.scale = Vector2.ONE * swell
		n.modulate.a = a
	ball.position = global_position + p
	ball.rotation -= 0.25 * s

func _pop() -> void:
	riding = false
	armed = false
	Audio.play("pipe_pop")
	popped.emit()
	LevelBase.unfreeze(ball)
	ball.linear_velocity = Vector2(LevelBase.fast(Vector2(exit_speed, 0)).x * _side(), 0)
	ball.angular_velocity = 6.0 * _side()
	_puff.restart()
	# the pipe kicks back as it spits, and its bottom end flares
	var kick := Vector2(-14.0 * _side(), 0)
	var t := create_tween().set_parallel()
	_fx = t
	t.tween_property(look, "position", kick, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(look, "scale", Vector2(1.06, 0.95), 0.05)
	t.chain().tween_property(look, "position", Vector2.ZERO, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(look, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
