extends Node2D
## The dice meadow's tally: a big gold star and how many made levels were won.

const STAR := preload("res://art/ui/star.svg")
const INK := Color("2b1a12")
const CREAM := Color("fffaf0")
var count := 0:
	set(v):
		count = v
		queue_redraw()
var _font: Font

func _ready() -> void:
	_font = load(ProjectSettings.get_setting("gui/theme/custom_font"))

func _draw() -> void:
	var k := 130.0 / STAR.get_width()
	draw_set_transform(Vector2(-60, 0), 0.0, Vector2.ONE * k)
	draw_texture(STAR, -STAR.get_size() / 2.0)
	draw_set_transform(Vector2.ZERO)
	var txt := str(count)
	var fs := 84
	var base := Vector2(14, fs * 0.36)
	draw_string_outline(_font, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 16, INK)
	draw_string(_font, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, CREAM)
