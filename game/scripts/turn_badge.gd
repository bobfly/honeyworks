extends Node2D
## The little round badge on a placed piece that can be turned round (medium levels):
## a cream disc with a curved two-way arrow. Tapping the piece turns it; the badge
## spins once. It breathes gently so a child notices it.

const R := 34.0
const INK := Color("2b1a12")
const CREAM := Color("fff4dc")
const TEAL := Color("1f9e8f")

var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	var s := 1.0 + 0.06 * sin(_t * 3.0)
	scale = Vector2(s, s)

func _draw() -> void:
	draw_circle(Vector2(3, 5), R + 4.0, Color(0, 0, 0, 0.18))
	draw_circle(Vector2.ZERO, R + 4.0, INK)
	draw_circle(Vector2.ZERO, R, CREAM)
	# a curved arrow over the top, heads at both ends: "turn round"
	var r := R * 0.58
	draw_arc(Vector2(0, 6), r, PI * 1.12, PI * 1.88, 16, TEAL, 8.0, true)
	for side: float in [-1.0, 1.0]:
		var a := PI * (1.5 + side * 0.38)
		var tip := Vector2(0, 6) + Vector2(cos(a), sin(a)) * r
		var d := Vector2(side * 0.35, 1.0).normalized()
		var n := Vector2(-d.y, d.x)
		draw_colored_polygon(PackedVector2Array([tip + d * 12.0, tip + n * 11.0 - d * 2.0, tip - n * 11.0 - d * 2.0]), TEAL)
	draw_line(Vector2(-12, 16), Vector2(12, 16), Color(TEAL, 0.5), 5.0, true)

func spin() -> void:
	var t := create_tween()
	t.tween_property(self, "rotation", TAU, 0.35).from(0.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
