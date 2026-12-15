extends Node2D
## One of the coloured dots at the top of the level picker: one per meadow (beginner
## green, medium orange, hard purple); the one showing is big, the others small.

const INK := Color("2b1a12")
var color := Color("6dbb4a")
var current := false:
	set(v):
		current = v
		var t := create_tween()
		t.tween_property(self, "scale", Vector2.ONE * (1.0 if v else 0.6), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		modulate.a = 1.0 if v else 0.7

func _ready() -> void:
	scale = Vector2.ONE * (1.0 if current else 0.6)

func _draw() -> void:
	draw_circle(Vector2(2, 4), 30.0, Color(0, 0, 0, 0.18))
	draw_circle(Vector2.ZERO, 30.0, INK)
	draw_circle(Vector2.ZERO, 24.0, color)
	draw_circle(Vector2(-8, -8), 7.0, Color(1, 1, 1, 0.45))
