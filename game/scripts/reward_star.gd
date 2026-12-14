extends Node2D
## Big smiling star that bounces in on a win.

func _ready() -> void:
	var s := Sprite2D.new()
	s.texture = preload("res://art/ui/star.svg")
	add_child(s)

## How big the star bounces in (level 14's big win uses a bigger one).
var size := 1.0

func bounce_in() -> void:
	visible = true
	scale = Vector2.ZERO
	var y := position.y
	var t := create_tween()
	t.tween_property(self, "scale", Vector2.ONE * size, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var bob := create_tween().set_loops()
	bob.tween_property(self, "position:y", y - 24, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(self, "position:y", y, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var spin := create_tween().set_loops()
	spin.tween_property(self, "rotation", 0.08, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	spin.tween_property(self, "rotation", -0.08, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
