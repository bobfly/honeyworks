extends Node2D
## Level 02's spring box: a little wooden block with a spring and a red pad. When Pip
## whacks it with his stick, the pad snaps forward and knocks the ball on its way.
## Sits on the shelf with its origin at the block's bottom-right corner.

const INK := Color("2a160a")
const PAD_REST := 36.0

## How far the pad sits from the block (local x).
var extend := PAD_REST:
	set(v):
		extend = v
		queue_redraw()

const CRATE := preload("res://art/crate.svg")      # drawn at 4x
const PAD := preload("res://art/glove-pad.svg")    # drawn at 4x
const METAL := Color("a2adb5")
const METAL_DARK := Color("6f7b85")

func _draw() -> void:
	# spring: soft zigzags that stretch with the pad, behind the crate and the glove
	var pts := PackedVector2Array()
	var n := 8
	for i in n + 1:
		var x := lerpf(-4.0, extend, float(i) / n)
		var y := -36.0 + (0.0 if i == 0 or i == n else (-15.0 if i % 2 == 1 else 15.0))
		pts.append(Vector2(x, y))
	draw_polyline(pts, Color("2b1a12"), 15.0, true)
	draw_polyline(pts, METAL_DARK, 9.0, true)
	draw_polyline(pts, METAL, 5.0, true)
	draw_set_transform(Vector2(-27, -35), 0.0, Vector2.ONE * 0.25)
	draw_texture(CRATE, -CRATE.get_size() / 2)
	draw_set_transform(Vector2(extend + 20, -36), 0.0, Vector2.ONE * 0.25)
	draw_texture(PAD, -PAD.get_size() / 2)
	draw_set_transform(Vector2.ZERO)

## Pip's stick hits the box: it jolts, the spring bunches up for a blink, then the
## pad shoots out. Returns at the moment the pad hits the ball.
func push() -> void:
	Audio.play("box_whack")
	var jolt := create_tween()
	jolt.tween_property(self, "scale", Vector2(0.9, 1.08), 0.05)
	jolt.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var t := create_tween()
	t.tween_property(self, "extend", 20.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "extend", 58.0, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	Audio.play("glove_boing")
	var back := create_tween()
	back.tween_interval(0.15)
	back.tween_property(self, "extend", PAD_REST, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
