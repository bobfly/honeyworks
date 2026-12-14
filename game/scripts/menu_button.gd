extends Node2D
## A big glossy menu button for the title screen: the icon first (the player can't read),
## a short label beside it for grown-ups, and optional dots (Continue shows how far the
## child has got: one dot per level, the reached ones filled). Pill-shaped, 600 x 176 px.

const FACES := {"green": preload("res://art/ui/pill-green.svg"), "orange": preload("res://art/ui/pill-orange.svg"),
	"teal": preload("res://art/ui/pill-teal.svg"), "red": preload("res://art/ui/pill-red.svg")}
const ICONS := {"play": preload("res://art/ui/icon-play.svg"), "continue": preload("res://art/ui/icon-continue.svg"),
	"gear": preload("res://art/ui/icon-gear.svg"), "door": preload("res://art/ui/icon-door.svg")}
const SIZE := Vector2(600, 176)
const INK := Color("2b1a12")
const DOT := Color("ffd23f")

var tone := "green"
var icon := "play"
var text := ""
## Size relative to the full 600 x 176 button.
var size := 1.0
## Continue: how many levels there are, and how many the child has reached.
var dots := 0
var dots_filled := 0

var _label: Label
var _pulse: Tween
var _press: Tween

func _ready() -> void:
	_label = Label.new()
	var ls := LabelSettings.new()
	ls.font_size = 58
	ls.font_color = Color("fffaf0")
	ls.outline_size = 16
	ls.outline_color = INK
	ls.shadow_size = 0
	_label.label_settings = ls
	_label.text = text
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.position = Vector2(-SIZE.x / 2 + 196, -SIZE.y / 2 - (14 if dots > 0 else 6))
	_label.size = Vector2(SIZE.x - 220, SIZE.y)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	scale = Vector2.ONE * size

func _draw() -> void:
	var face: Texture2D = FACES[tone]
	# the face picture has its shadow below right: its pill starts at (10, 10)
	draw_texture(face, -SIZE / 2 - Vector2(10, 10))
	var ic: Texture2D = ICONS[icon]
	# the icon sits in the round well at the pill's left end (inner diameter about 132 px)
	draw_set_transform(Vector2(-SIZE.x / 2 + SIZE.y / 2 + 4, -6), 0.0, Vector2.ONE * IconFit.scale_for(icon, 132.0))
	draw_texture(ic, IconFit.origin(icon))
	draw_set_transform(Vector2.ZERO)
	# one row of dots for up to 8 levels; past that, two rows of smaller dots
	var per_row := dots if dots <= 8 else ceili(dots / 2.0)
	var two := dots > 8
	var step := 46.0 if not two else 32.0
	for i in dots:
		var row := i / per_row
		var col := i % per_row
		var c := Vector2(-SIZE.x / 2 + 214 + col * step, (44.0 if not two else 42.0 + row * 30.0))
		draw_circle(c, 17 if not two else 12, INK)
		draw_circle(c, 11 if not two else 8, DOT if i < dots_filled else Color(1, 1, 1, 0.35))

## Generous: the whole pill plus a margin.
func hit(p: Vector2) -> bool:
	if not is_visible_in_tree():
		return false
	var l := to_local(p)
	return absf(l.x) <= SIZE.x / 2 + 16 and absf(l.y) <= SIZE.y / 2 + 16

## A gentle "press me" pulse (the main choice).
func pulse(on: bool) -> void:
	if _pulse:
		_pulse.kill()
		_pulse = null
	scale = Vector2.ONE * size
	if on:
		_pulse = create_tween().set_loops()
		_pulse.tween_property(self, "scale", Vector2.ONE * size * 1.05, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_pulse.tween_property(self, "scale", Vector2.ONE * size, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Squash when pressed.
func press() -> void:
	if _press:
		_press.kill()
	var was := _pulse != null
	pulse(false)
	_press = create_tween()
	_press.tween_property(self, "scale", Vector2(1.08, 0.88) * size, 0.07)
	_press.tween_property(self, "scale", Vector2.ONE * size, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if was:
		_press.tween_callback(pulse.bind(true))
