extends Node2D
## The pulley (parts/pulley.md): a grooved wooden wheel on a hook, fixed to the beam
## from the start. The level runs the rope over it and turns it (turn_to()) while one
## bucket sinks and the other rises. Its position is the wheel's axle.

const RADIUS := 80.0

var _wheel: Sprite2D

func _ready() -> void:
	var hook := Sprite2D.new()
	hook.texture = load("res://art/pulley/hook.svg")
	hook.scale = Vector2.ONE * 0.5
	hook.position = Vector2(0, -52)
	add_child(hook)
	_wheel = Sprite2D.new()
	_wheel.texture = load("res://art/pulley/wheel.svg")
	_wheel.scale = Vector2.ONE * 0.5 * (RADIUS + 6.0) / 84.0
	add_child(_wheel)

## Turns the wheel by `angle` (radians), as the rope runs over it.
func turn_to(angle: float) -> void:
	_wheel.rotation = angle
