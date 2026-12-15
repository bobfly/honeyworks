class_name Ball
extends CharacterBody2D
## The ball, with its own movement rules instead of Godot's general rigid-body physics.
## One ball rolling along wooden shelves is a simple thing, and doing it ourselves makes
## it the same on every run and on every device:
## - in the air it flies a clean arc (gravity, a whisper of air drag);
## - it spins, and friction turns sliding into rolling: on a shelf or plank it ROLLS,
##   speeding up downhill at 2/3 of what a sliding one would (a 2D disc), and slowing a
##   little as it goes (rolling drag);
## - a hard landing bounces (less each time), a soft one just settles and rolls on;
## - shelf ends and seams between a shelf and a plank are rolled over, not snagged on
##   (a seam lower than STEP_UP is stepped over instead of counted as a wall);
## - a belt (a static body with constant_linear_velocity) grips the ball and carries it;
## - a loose body it hits (a honey pot) gets a fair push.
## It keeps the names the levels use on a RigidBody2D (linear_velocity, freeze,
## body_entered, apply_central_impulse ...) so pieces and levels work unchanged.

signal body_entered(body: Node)

const RADIUS := 44.0
## Godot's damp modes, kept for the pieces that set them.
const DAMP_COMBINE := 0
const DAMP_REPLACE := 1
## Air drag when nothing else is asked for (what the levels were tuned with).
const AIR_DAMP := 0.1
## Extra slowing while rolling: a rolling disc in the old physics lost about a third of
## its speed a second on a flat shelf, and the levels' distances were tuned on that.
const ROLL_DAMP := 0.33
## A landing faster than this (towards the surface) bounces; slower ones settle.
const BOUNCE_MIN := 170.0
## How high a seam or a lip can be and still be rolled over.
const STEP_UP := 14.0
## Friction between the ball and wood (and belts).
const FRICTION := 0.8
## The most speed friction can change in a second while rolling (friction x gravity).
const GRIP := 2240.0
## Physics steps per frame: small steps keep fast flights exact.
const SUBSTEPS := 2

var linear_velocity := Vector2.ZERO
## Spin, for the picture (radians a second, clockwise positive).
var angular_velocity := 0.0
## Frozen: held still, moved only by tweens (Pip's shot waits, a reset glides home).
var freeze := true
var gravity_scale := 1.0
var linear_damp := 0.0
var linear_damp_mode := DAMP_COMBINE
var mass := 1.0
## How much of a hard landing comes back as a bounce.
var bounce := 0.3
## Old RigidBody2D settings the levels still assign; they mean nothing here.
var freeze_mode := 0
var contact_monitor := true
var max_contacts_reported := 4
var physics_material_override: PhysicsMaterial

## What the ball touches this step, and the ground under it (null in the air).
var _touching: Array[Object] = []
var _was_touching: Array[Object] = []
var ground: Object = null
var ground_normal := Vector2.UP

func _init() -> void:
	# move after every other node's physics step, as Godot's own bodies did: pieces
	# check where the ball is and how it moves before it takes its step
	process_physics_priority = 100
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	safe_margin = 0.5
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	add_child(shape)

## True if the ball touched `body` this step or the one before.
func touched(body: Object) -> bool:
	return body in _touching or body in _was_touching

func get_contact_count() -> int:
	return _touching.size()

func apply_central_impulse(impulse: Vector2) -> void:
	linear_velocity += impulse / mass

## Like a RigidBody2D's: the ball does what it is told by the next step.
func set_axis_velocity(v: Vector2) -> void:
	linear_velocity = v

func _physics_process(delta: float) -> void:
	_was_touching = _touching.duplicate()
	_touching.clear()
	if freeze:
		ground = null
		return
	var dt := delta / SUBSTEPS
	for i in SUBSTEPS:
		_step(dt)
	rotation += angular_velocity * delta
	for b in _touching:
		if b not in _was_touching:
			body_entered.emit(b)
			if b is RigidBody2D and b.has_signal("body_entered"):
				b.emit_signal("body_entered", self)   # the pot hears the ball, as before

## Where the ball will go, without moving it: a ghost ball takes the same steps through
## the same shelves, planks and belts (it does not know what the pieces do by script,
## like a springboard's boing). Returns the ghost's place after every physics step.
## For the level maker, and for drawing a path.
static func predict(level: Node, from: Vector2, velocity: Vector2, seconds: float, spin := 0.0) -> PackedVector2Array:
	var ghost := Ball.new()
	ghost.collision_layer = 0   # nothing bumps into the ghost
	ghost.visible = false
	ghost.set_physics_process(false)
	ghost.position = from
	level.add_child(ghost)
	for b in level.get_children():
		if b is Ball and b != ghost:
			ghost.add_collision_exception_with(b)
	ghost.freeze = false
	ghost.linear_velocity = velocity
	ghost.angular_velocity = spin
	var dt := 1.0 / Engine.physics_ticks_per_second
	var path := PackedVector2Array()
	for i in int(seconds / dt):
		ghost._touching.clear()
		for k in SUBSTEPS:
			ghost._step(dt / SUBSTEPS)
		path.append(ghost.position)
	level.remove_child(ghost)
	ghost.free()
	return path

func _gravity() -> float:
	return float(ProjectSettings.get_setting("physics/2d/default_gravity")) * gravity_scale

func _damp() -> float:
	return linear_damp if linear_damp_mode == DAMP_REPLACE else AIR_DAMP + linear_damp

func _surface_velocity(body: Object) -> Vector2:
	if body is StaticBody2D:
		return body.constant_linear_velocity
	if body is RigidBody2D or body is CharacterBody2D:
		var v = body.get("linear_velocity")
		return v if v != null else Vector2.ZERO
	return Vector2.ZERO

## Along a surface with normal n, to the right when it is flat.
static func _along(n: Vector2) -> Vector2:
	return Vector2(-n.y, n.x)

## Friction where the ball touches a surface: it works on the slip (the ball's speed
## along the surface, against the surface's own speed, minus what its spin carries),
## slowing the slide and speeding the spin until the ball rolls. For a disc the slip
## goes 3 times as fast as the slide changes, so a sliding ball ends up rolling at
## 2/3 of its speed, and a still ball on a belt is soon carried at the belt's speed.
## `limit` = the most speed friction can take this step.
func _friction(n: Vector2, sv: Vector2, limit: float) -> void:
	var t := _along(n)
	var slip := (linear_velocity - sv).dot(t) - angular_velocity * RADIUS
	var change := clampf(slip / 3.0, -limit, limit)
	linear_velocity -= t * change
	angular_velocity += 2.0 * change / RADIUS

func _step(dt: float) -> void:
	var rolling := ground != null
	linear_velocity.y += _gravity() * dt
	if rolling:
		# grip, and rolling drag: slows the roll (speed and spin together), never the
		# push into the shelf
		var sv := _surface_velocity(ground)
		_friction(ground_normal, sv, GRIP * dt)
		var damp := _damp() + (ROLL_DAMP if linear_damp_mode != DAMP_REPLACE else 0.0)
		if damp > 0.0:
			var t := _along(ground_normal)
			var k := maxf(0.0, 1.0 - damp * dt)
			var vt := (linear_velocity - sv).dot(t)
			linear_velocity += t * (vt * k - vt)
			angular_velocity *= k
	else:
		var damp := _damp()
		if damp > 0.0:
			linear_velocity *= maxf(0.0, 1.0 - damp * dt)
	ground = null
	var motion := linear_velocity * dt
	for k in 4:
		if motion.length_squared() < 0.0001:
			break
		var col := move_and_collide(motion)
		if col == null:
			break
		var n := col.get_normal()
		var other := col.get_collider()
		if rolling and n.y > -0.5 and n.y < 0.5 and _step_over(col.get_remainder(), n):
			# a seam or a lip: rolled over, the speed kept
			motion = Vector2.ZERO
			break
		if other not in _touching:
			_touching.append(other)
		_hit(other, n)
		if n.y < -0.5:
			ground = other
			ground_normal = n
		motion = col.get_remainder().slide(n)
	if ground == null and rolling:
		# still on the ground if it is right below (rolling over a gentle crest)
		var below := move_and_collide(-ground_normal * 2.0, true)
		if below and below.get_normal().y < -0.5:
			ground = below.get_collider()
			ground_normal = below.get_normal()
			if ground not in _touching:
				_touching.append(ground)

## Hits a surface with normal n: bounce or settle, friction, and push a loose body.
func _hit(other: Object, n: Vector2) -> void:
	if OS.has_environment("BALL_DEBUG"):
		print("HIT %s n=%s at %s v=%s" % [other.name if other is Node else other, n.snappedf(0.01), position.round(), linear_velocity.round()])
	var sv := _surface_velocity(other)
	var vn := (linear_velocity - sv).dot(n)
	if vn >= 0.0:
		return
	var e := bounce if -vn > BOUNCE_MIN else 0.0
	if other is PhysicsBody2D and other.physics_material_override and -vn > BOUNCE_MIN:
		e = maxf(e, other.physics_material_override.bounce)
	if other is RigidBody2D and not other.freeze:
		# a loose body (a pot): share the hit by weight
		var m2: float = other.mass
		var j := -(1.0 + e) * vn / (1.0 / mass + 1.0 / m2)
		other.apply_central_impulse(-n * j)
		linear_velocity += n * j / mass
		return
	linear_velocity -= n * vn * (1.0 + e)
	# friction during the hit grows with how hard it was
	_friction(n, sv, FRICTION * (1.0 + e) * -vn)

## Tries to roll over a small step in front of the ball; true if it could.
func _step_over(motion: Vector2, n: Vector2) -> bool:
	if motion.dot(n) >= 0.0:
		return false
	var up := -ground_normal * STEP_UP
	if test_move(global_transform, up):
		return false
	var lifted := global_transform.translated(up)
	if test_move(lifted, motion):
		return false
	global_position += up + motion
	var down := move_and_collide(-up * 1.5)
	if down:
		var dn := down.get_normal()
		if dn.y < -0.5:
			ground = down.get_collider()
			ground_normal = dn
			if ground not in _touching:
				_touching.append(ground)
	return true
