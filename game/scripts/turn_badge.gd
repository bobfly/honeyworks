extends Node2D
## The little round badge on a placed piece that can be turned round (medium levels):
## a cream disc with one big straight arrow pointing the way the piece sends things
## right now (its push_dir()). Tapping the piece turns it; the arrow flips to the
## other side. It breathes gently so a child notices it.

const R := 40.0
const INK := Color("2b1a12")
const CREAM := Color("fff4dc")
const TEAL := Color("1f9e8f")

var _t := 0.0
var _flip: Tween
## The arrow's own squash while it flips (1 normal, 0 edge on).
var _squash := 1.0

func _process(delta: float) -> void:
	_t += delta
	var s := 1.0 + 0.06 * sin(_t * 3.0)
	scale = Vector2(s, s)

func _dir() -> float:
	var p := get_parent()
	return p.push_dir() if p and p.has_method("push_dir") else 1.0

func _draw() -> void:
	draw_circle(Vector2(3, 5), R + 4.0, Color(0, 0, 0, 0.18))
	draw_circle(Vector2.ZERO, R + 4.0, INK)
	draw_circle(Vector2.ZERO, R, CREAM)
	# one arrow, pointing the way things go: a fat shaft and a big head
	var d := _dir() * _squash
	var pts := PackedVector2Array([Vector2(-25, -8), Vector2(2, -8), Vector2(2, -22), Vector2(27, 0),
		Vector2(2, 22), Vector2(2, 8), Vector2(-25, 8)])
	for i in pts.size():
		pts[i].x *= d
	if absf(d) > 0.05:
		draw_colored_polygon(pts, TEAL)
		pts.append(pts[0])
		draw_polyline(pts, INK, 3.0, true)

## The piece was turned: the arrow squashes edge-on and opens out the other way.
func flip() -> void:
	if _flip:
		_flip.kill()
	_flip = create_tween()
	_flip.tween_method(_set_squash, 1.0, 0.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_flip.tween_method(_set_squash, 0.0, 1.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _set_squash(v: float) -> void:
	_squash = v
	queue_redraw()

## The hint: a little bounce to draw the eye to the badge ("tap me to turn it").
func nudge() -> void:
	var t := create_tween()
	t.tween_property(self, "rotation", 0.25, 0.08).set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "rotation", -0.2, 0.12).set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "rotation", 0.0, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
