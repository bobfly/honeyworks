extends DraggablePart
## The pulley (parts/pulley.md): a grooved wooden wheel on a hook. The level runs the
## rope over it and turns it (spin()) while one bucket sinks and the other rises.
## The part's position is the wheel's axle; the hook sticks up above it.

const RADIUS := 80.0

var _wheels: Array[Node2D] = []

func _make_art() -> Node2D:
	var root := Node2D.new()
	var hook := Sprite2D.new()
	hook.texture = load("res://art/pulley/hook.svg")
	hook.scale = Vector2.ONE * 0.5
	hook.position = Vector2(0, -52)
	root.add_child(hook)
	var w := Sprite2D.new()
	w.texture = load("res://art/pulley/wheel.svg")
	w.scale = Vector2.ONE * 0.5 * (RADIUS + 6.0) / 84.0
	root.add_child(w)
	_wheels.append(w)
	return root

## Turns the wheel by `angle` (radians), as the rope runs over it.
func turn_to(angle: float) -> void:
	for w in _wheels:
		w.rotation = angle
