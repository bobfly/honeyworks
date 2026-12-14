extends AnimatableBody2D
class_name LeafBoat
## The little leaf boat (levels 07, 09, 11, 14): a moving body the honey pot rides on
## (a deck and two end walls), with a twig mast and a cloth sail. sail() glides it to
## `end_pos` when a paddle fan blows, then tips it so the pot slides off the front;
## go_home() brings it back for the next try.

const SAIL_TIME := 2.4
## Where the pot sits on the deck, from the deck's centre.
const POT_ON_BOAT := Vector2(50, -56)

var start_pos := Vector2.ZERO
var end_pos := Vector2.ZERO
var sail_sprite: Sprite2D
var _front_wall: CollisionShape2D
var _tween: Tween

func setup(level: LevelBase, start: Vector2, end: Vector2) -> void:
	start_pos = start
	end_pos = end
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
	var hull := level.sprite("res://art/boat/hull.svg", 1.4)
	hull.position = Vector2(0, -16 * 1.4)
	add_child(hull)

func pot_spot() -> Vector2:
	return start_pos + POT_ON_BOAT

## Whoosh: the sail puffs out, the boat glides along and tips the pot off the front.
## `flutter` (Pip's hat, Moss's leaf...) wave in the wind while it goes.
func sail(flutter: Array = []) -> void:
	var sx := sail_sprite.scale.x
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween = t
	t.tween_property(sail_sprite, "scale:x", sx * 1.18, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "position", end_pos, SAIL_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in flutter.size():
		var n: Node2D = flutter[i]
		t.parallel().tween_property(n, "rotation", -0.25 if i % 2 == 0 else 0.5, 0.4).set_delay(0.5 * i).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func(): _front_wall.set_deferred("disabled", true))
	t.tween_property(self, "rotation", 0.75, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(sail_sprite, "scale:x", sx, 0.4)
	for n: Node2D in flutter:
		t.parallel().tween_property(n, "rotation", 0.0, 0.5)

func go_home() -> void:
	if _tween:
		_tween.kill()
	sail_sprite.scale.x = absf(sail_sprite.scale.y)
	var t := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(self, "position", start_pos, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "rotation", 0.0, 0.9)
	_front_wall.set_deferred("disabled", false)
