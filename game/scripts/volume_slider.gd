extends Node2D
## A big volume slider for small fingers (and a mouse): an icon on the left, a fat
## rounded track that fills with honey as it goes up, and a large round knob.
## The owner (title.gd) passes touches in: grab(), drag_to(), release().

signal changed(value: float)     # while dragging
signal released(value: float)    # finger lifted

const ICONS := {"note": preload("res://art/ui/icon-note.svg"), "speaker": preload("res://art/ui/icon-sound-on.svg")}
const KNOB := preload("res://art/ui/button-orange.svg")
const INK := Color("2b1a12")
const TRACK := Color("ecd5a6")
const FILL := Color("ffb81f")
const FILL_LIGHT := Color("ffe27a")
const ICON_BG := Color("38b2c2")

## Track length and where it starts (after the icon), in local pixels.
const TRACK_X := 150.0
const TRACK_LEN := 560.0
const KNOB_R := 54.0

var icon := "note"
var value := 0.7:
	set(v):
		value = clampf(v, 0.0, 1.0)
		queue_redraw()
var dragging := false

func knob_pos() -> Vector2:
	return Vector2(TRACK_X + value * TRACK_LEN, 0)

func _draw() -> void:
	# icon in a round teal badge
	draw_circle(Vector2(0, 0), 66, INK)
	draw_circle(Vector2(0, 0), 58, ICON_BG)
	var ic: Texture2D = ICONS[icon]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 0.5)
	draw_texture(ic, -ic.get_size() / 2)
	draw_set_transform(Vector2.ZERO)
	# track
	var a := Vector2(TRACK_X, 0)
	var b := Vector2(TRACK_X + TRACK_LEN, 0)
	draw_line(a, b, INK, 62.0)
	draw_circle(a, 31, INK)
	draw_circle(b, 31, INK)
	draw_line(a, b, TRACK, 46.0)
	draw_circle(a, 23, TRACK)
	draw_circle(b, 23, TRACK)
	# honey fill up to the knob, a lighter stripe on top
	var k := knob_pos()
	if value > 0.0:
		draw_circle(a, 23, FILL)
		draw_line(a, k, FILL, 46.0)
		draw_line(a + Vector2(0, -10), k + Vector2(0, -10), FILL_LIGHT, 10.0)
	# loudness steps: little ink ticks get taller towards the right
	for i in 5:
		var x := TRACK_X + TRACK_LEN * (i + 0.5) / 5.0
		var h := 8.0 + i * 5.0
		draw_line(Vector2(x, 44), Vector2(x, 44 + h), Color(INK, 0.5), 6.0)
	# knob
	var s := 1.12 if dragging else 1.0
	draw_set_transform(k, 0.0, Vector2.ONE * KNOB_R / 100.0 * s)
	draw_texture(KNOB, -KNOB.get_size() / 2 + Vector2(5, 10))
	draw_set_transform(Vector2.ZERO)

## Touch on the knob or anywhere along the track (generous for small fingers).
func hit(p: Vector2) -> bool:
	if not is_visible_in_tree():
		return false
	var l := to_local(p)
	return l.x > TRACK_X - KNOB_R - 30 and l.x < TRACK_X + TRACK_LEN + KNOB_R + 30 and absf(l.y) < KNOB_R + 34

func grab(p: Vector2) -> void:
	dragging = true
	drag_to(p)

func drag_to(p: Vector2) -> void:
	var l := to_local(p)
	var v := clampf((l.x - TRACK_X) / TRACK_LEN, 0.0, 1.0)
	if v < 0.03:
		v = 0.0   # the left end is silent
	if not is_equal_approx(v, value):
		value = v
		changed.emit(value)
	queue_redraw()

func release() -> void:
	if dragging:
		dragging = false
		queue_redraw()
		released.emit(value)
