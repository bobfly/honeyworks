class_name DraggablePart
extends StaticBody2D
## A piece the child drags from the tray into the machine. It lifts (bigger, with a
## shadow) while held, snaps in with a pop and sparkles when dropped near its spot,
## and slides back to the tray from anywhere else. The level owns the touches and
## calls lift(), snap() and send_back(); the piece owns how that looks.
## The part's own scene (game/parts/<slug>.tscn) sets the numbers below.

@export var art := "res://art/plank.svg"
@export var art_scale := 0.98
## Collision box, centred on the piece.
@export var shape_size := Vector2(392, 36)
## How far from the centre a finger still grabs it (generous for small fingers).
@export var grab_extents := Vector2(230, 80)
## Size of the dashed outline that shows where it goes.
@export var ghost_size := Vector2(392, 42)
## Round outline instead of a box (round pieces).
@export var ghost_round := false
@export var sparkle_extents := Vector2(190, 18)
## Drawn this much smaller while it waits in the tray.
@export var tray_scale := 1.0
@export var friction := 0.9
@export var bounce := 0.05

var tray_pos := Vector2.ZERO
var goal_pos := Vector2.ZERO
## The angle it snaps in at (a plank laid over a rock is tilted). In the tray and in the
## hand it is level.
var goal_rot := 0.0
var snap_distance := 230.0
## The outline brightens when the held piece is closer than this.
var ghost_range := 700.0
var placed := false

var look: Node2D       # art + shadow; scaled for lift and squash
var shadow: Node2D
var target: Node2D     # target_ghost.gd, added to the level under the piece
var sparkles: CPUParticles2D
## The running look/move tweens: a new gesture kills the old one so they never fight
## (grabbing a piece mid slide-back used to tug it toward the tray for a moment).
var _look_tween: Tween
var _move_tween: Tween

func _ready() -> void:
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = friction
	physics_material_override.bounce = bounce
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = shape_size
	cs.shape = rect
	add_child(cs)
	look = Node2D.new()
	add_child(look)
	shadow = _make_art()
	shadow.modulate = Color(0, 0, 0, 0)
	shadow.position = Vector2(12, 20)
	look.add_child(shadow)
	look.add_child(_make_art())
	look.scale = Vector2.ONE * tray_scale
	position = tray_pos
	_build_extra()

## The picture of the piece. Parts made of several moving bits override this.
func _make_art() -> Node2D:
	var s := Sprite2D.new()
	s.texture = load(art)
	s.scale = Vector2.ONE * art_scale * 0.5   # props import at 2x for crisp edges
	return s

func _build_extra() -> void:
	pass

## Builds the outline and sparkles; `level` is the node they live in.
func attach_helpers(level: Node2D, ghost_always_shown: bool) -> void:
	target = Node2D.new()
	target.set_script(preload("res://scripts/target_ghost.gd"))
	target.size = ghost_size
	target.round = ghost_round
	target.always_shown = ghost_always_shown
	target.position = goal_pos
	target.rotation = goal_rot
	level.add_child(target)
	sparkles = CPUParticles2D.new()
	sparkles.position = goal_pos
	sparkles.emitting = false
	sparkles.one_shot = true
	sparkles.amount = 26
	sparkles.lifetime = 0.8
	sparkles.explosiveness = 1.0
	sparkles.texture = load("res://art/sparkle.svg")
	sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparkles.emission_rect_extents = sparkle_extents
	sparkles.direction = Vector2(0, -1)
	sparkles.spread = 180
	sparkles.initial_velocity_min = 180
	sparkles.initial_velocity_max = 380
	sparkles.gravity = Vector2(0, 300)
	sparkles.angular_velocity_min = -300
	sparkles.angular_velocity_max = 300
	sparkles.scale_amount_min = 0.25
	sparkles.scale_amount_max = 0.55
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	sparkles.color_ramp = fade
	sparkles.z_index = 2

func add_sparkles_to(level: Node2D) -> void:
	level.add_child(sparkles)

func contains(p: Vector2) -> bool:
	var local := to_local(p)
	return absf(local.x) < grab_extents.x and absf(local.y) < grab_extents.y

func is_near_goal(at: Vector2) -> bool:
	return at.distance_to(goal_pos) < snap_distance

## Picked up: comes off its spot if it was placed.
func lift() -> void:
	if placed:
		placed = false
		target.visible = true
	_kill_tweens()
	_look_tween = create_tween().set_parallel()
	_look_tween.tween_property(look, "scale", Vector2.ONE * 1.08, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_look_tween.tween_property(shadow, "modulate:a", 0.25, 0.15)
	if rotation != 0.0:
		_look_tween.tween_property(self, "rotation", 0.0, 0.15)

## Glides into its spot with a squash-and-stretch pop and a burst of sparkles.
func snap() -> void:
	placed = true
	_kill_tweens()
	_move_tween = create_tween().set_parallel()
	_move_tween.tween_property(self, "position", goal_pos, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_move_tween.tween_property(self, "rotation", goal_rot, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	sparkles.position = goal_pos
	sparkles.rotation = goal_rot
	_look_tween = create_tween()
	_look_tween.parallel().tween_property(shadow, "modulate:a", 0.0, 0.15)
	_look_tween.parallel().tween_property(look, "scale", Vector2(1.16, 0.78), 0.1)
	_look_tween.tween_property(look, "scale", Vector2(0.94, 1.1), 0.1)
	_look_tween.tween_property(look, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_look_tween.parallel().tween_callback(sparkles.restart)
	target.visible = false
	_on_snapped()

func _on_snapped() -> void:
	pass

## Slides back to the tray.
func send_back() -> void:
	_kill_tweens()
	_look_tween = create_tween().set_parallel()
	_look_tween.tween_property(shadow, "modulate:a", 0.0, 0.15)
	_look_tween.tween_property(look, "scale", Vector2.ONE * tray_scale, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_move_tween = create_tween().set_parallel()
	_move_tween.tween_property(self, "position", tray_pos, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_move_tween.tween_property(self, "rotation", 0.0, 0.3)

func _kill_tweens() -> void:
	for t: Tween in [_look_tween, _move_tween]:
		if t and t.is_valid():
			t.kill()
	_look_tween = null
	_move_tween = null
