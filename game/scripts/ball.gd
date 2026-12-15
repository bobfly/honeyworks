class_name Ball
extends RigidBody2D
## The ball: a normal physics ball. The physics itself is Rapier 2D (addons/godot-rapier2d),
## an open-source engine that rolls, bounces and rests steadily and gives the same
## result on every device.

const RADIUS := 44.0
const DAMP_COMBINE := RigidBody2D.DAMP_MODE_COMBINE
const DAMP_REPLACE := RigidBody2D.DAMP_MODE_REPLACE

func _init() -> void:
	mass = 1.0
	var m := PhysicsMaterial.new()
	m.friction = 0.8
	m.bounce = 0.3
	physics_material_override = m
	freeze = true
	freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	contact_monitor = true
	max_contacts_reported = 4
	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	cs.shape = circle
	add_child(cs)

## The ball is touching `body` right now.
func touched(body: Node) -> bool:
	return contact_monitor and get_colliding_bodies().has(body)
