extends AnimatableBody2D
class_name LeafBoat
## The sail cart (levels 07, 09, 11, 14; it was a leaf boat until Bob pointed out boats
## don't sail on wood): a little wooden cart on two wheels with a twig mast and a cloth
## sail, and a moving body the honey pot rides in (a deck and two end walls). sail()
## rolls it to `end_pos` when a paddle fan blows (the wheels turn), faster and faster,
## until it bumps into the wooden stopper at the end of its shelf: BONK, the cart jolts
## and the pot flies on out of it into Moss's paws (`paws`), like anything riding in a
## cart that stops short. go_home() rolls it back for the next try.

signal bumped

const SAIL_TIME := 2.4
const WHEEL_R := 29.0
const WHEEL_XS := [-112.0, 112.0]
## Where the pot sits on the deck, from the deck's centre.
const POT_ON_BOAT := Vector2(50, -56)

var start_pos := Vector2.ZERO
var end_pos := Vector2.ZERO
var sail_sprite: Sprite2D
var _front_wall: CollisionShape2D
var _tween: Tween
var _wheels: Array[Sprite2D] = []
var _level: LevelBase
## Where the pot flies to when the cart bumps the stopper (Moss's paws).
var paws := Vector2.INF
## false: an empty cart (level 36), the bump flings nothing
var carries_pot := true
## The stopper's left (bumper) face: the cart's front edge stops there.
const FRONT := 172.0
## From the stopper's bumper face to the shelf end it stands on.
const STOPPER_W := 50.0

## `end` is where the cart stops: its front touches the stopper, which stands at the
## shelf's right end (so the shelf ends at end.x + FRONT + STOPPER_W).
func setup(level: LevelBase, start: Vector2, end: Vector2, paws_at: Vector2) -> void:
	_level = level
	start_pos = start
	end_pos = end
	paws = paws_at
	var stopper := level.sprite("res://art/cart/stopper.svg", 1.0)
	stopper.position = Vector2(end.x + FRONT - 4.0 + 30.0, end.y + 59.0 - 42.0)
	level.add_child(stopper)
	sync_to_physics = true
	position = start
	physics_material_override = level.material(0.9, 0.0)
	for r: Rect2 in [Rect2(-170, 0, 340, 16), Rect2(-195, -40, 25, 56), Rect2(170, -40, 25, 56)]:
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = r.size
		cs.shape = rect
		cs.position = r.get_center()
		add_child(cs)
		_front_wall = cs
	sail_sprite = level.sprite("res://art/boat/sail.svg", 1.3)
	sail_sprite.position = Vector2(-90, 4) + Vector2(40, -96) * 1.3
	add_child(sail_sprite)
	var body := level.sprite("res://art/cart/body.svg", 1.0)
	body.position = Vector2(0, -6)
	add_child(body)
	for x: float in WHEEL_XS:
		var w := level.sprite("res://art/cart/wheel.svg", WHEEL_R * 2.0 / 72.0)
		w.position = Vector2(x, 59.0 - WHEEL_R)
		add_child(w)
		_wheels.append(w)

## The wheels turn as the cart rolls (from its x).
func _roll_wheels() -> void:
	for w in _wheels:
		w.rotation = (position.x - start_pos.x) / WHEEL_R

func _physics_process(_delta: float) -> void:
	_roll_wheels()

func pot_spot() -> Vector2:
	return start_pos + POT_ON_BOAT

## Whoosh: the sail puffs out, the boat glides along and tips the pot off the front.
## `flutter` (Pip's hat, Moss's leaf...) wave in the wind while it goes.
func sail(flutter: Array = []) -> void:
	var sx := sail_sprite.scale.x
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween = t
	t.tween_property(sail_sprite, "scale:x", sx * 1.18, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "position", end_pos, SAIL_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for i in flutter.size():
		var n: Node2D = flutter[i]
		t.parallel().tween_property(n, "rotation", -0.25 if i % 2 == 0 else 0.5, 0.4).set_delay(0.5 * i).set_trans(Tween.TRANS_SINE)
	# BONK: it hits the stopper, jolts back a little, and the pot flies on
	t.tween_callback(_bump)
	t.tween_property(self, "position", end_pos + Vector2(-16, 0), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "position", end_pos + Vector2(-6, 0), 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(sail_sprite, "scale:x", sx, 0.4)
	for n: Node2D in flutter:
		t.parallel().tween_property(n, "rotation", 0.0, 0.5)

## The bump: the front wall lets go and the pot keeps going, up and over to the paws.
func _bump() -> void:
	Audio.play("box_whack")
	bumped.emit()
	if not carries_pot:
		return
	_front_wall.set_deferred("disabled", true)
	var pot := _level.pot
	var g := float(ProjectSettings.get_setting("physics/2d/default_gravity")) * pot.gravity_scale
	var from := pot.position
	var apex_y := minf(from.y, paws.y) - 90.0
	var vy := -sqrt(2.0 * g * (from.y - apex_y))
	var t_air := -vy / g + sqrt(2.0 * (paws.y - apex_y) / g)
	pot.linear_velocity = Vector2((paws.x - from.x) / t_air, vy)
	pot.angular_velocity = 2.5

## A second stopper behind the cart (medium levels, where the fan can blow the wrong
## way): the cart starts `gap` px in front of it.
const BACK_GAP := 40.0
func add_back_stop() -> void:
	var stopper := _level.sprite("res://art/cart/stopper.svg", 1.0)
	stopper.flip_h = true
	stopper.position = Vector2(start_pos.x - FRONT + 4.0 - 30.0 - BACK_GAP, start_pos.y + 59.0 - 42.0)
	_level.add_child(stopper)

## The wind blows the wrong way: the sail puffs out backwards, the cart rolls back into
## the stopper behind it, tok, and just sits there.
func sail_back(flutter: Array = []) -> void:
	var sx := sail_sprite.scale.x
	var back := start_pos - Vector2(BACK_GAP, 0)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween = t
	t.tween_property(sail_sprite, "scale:x", -sx * 0.9, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "position", back, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for i in flutter.size():
		var n: Node2D = flutter[i]
		t.parallel().tween_property(n, "rotation", 0.25 if i % 2 == 0 else -0.5, 0.4).set_delay(0.3 * i).set_trans(Tween.TRANS_SINE)
	t.tween_callback(Audio.play.bind("stop_tok"))
	t.tween_property(self, "position", back + Vector2(8, 0), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "position", back + Vector2(2, 0), 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_interval(1.2)
	t.tween_property(sail_sprite, "scale:x", sx, 0.4)
	for n: Node2D in flutter:
		t.parallel().tween_property(n, "rotation", 0.0, 0.5)

func go_home() -> void:
	if _tween:
		_tween.kill()
	sail_sprite.scale.x = absf(sail_sprite.scale.y)
	var t := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(self, "position", start_pos, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_front_wall.set_deferred("disabled", false)
