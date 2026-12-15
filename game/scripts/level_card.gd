extends Node2D
## One level on the level picker (screens/levels.md): a picture of the level in a
## cream frame, its number in a honey badge, a gold star once it was won, a padlock
## while it can't be played yet. The picked one (where Continue goes) has a thick green
## frame and pulses.

const SIZE := Vector2(300, 212)
## The picker shrinks every card a little once there are more than three rows.
var base_scale := 1.0
const INK := Color("2b1a12")
const CREAM := Color("fffaf0")
const HONEY := Color("f4a531")
const GREEN := Color("3fbf4f")
const STAR := preload("res://art/ui/star.svg")

var number := 1
var thumb: Texture2D
var won := false
var locked := false
var picked := false:
	set(v):
		picked = v
		queue_redraw()
		_set_pulse(v)

var _pulse: Tween
var _wiggle: Tween
var _font: Font

func _ready() -> void:
	_font = load(ProjectSettings.get_setting("gui/theme/custom_font"))
	_set_pulse(picked)

func _draw() -> void:
	var r := Rect2(-SIZE / 2.0, SIZE)
	# shadow, frame
	var sh := StyleBoxFlat.new()
	sh.bg_color = Color(INK, 0.28)
	sh.set_corner_radius_all(28)
	draw_style_box(sh, Rect2(r.position + Vector2(7, 10), r.size))
	var frame := StyleBoxFlat.new()
	frame.bg_color = CREAM
	frame.border_color = GREEN if picked else INK
	frame.set_border_width_all(12 if picked else 6)
	frame.set_corner_radius_all(28)
	draw_style_box(frame, r)
	# the level's picture
	var inner := r.grow(-18)
	if thumb:
		draw_texture_rect(thumb, inner, false, Color(0.55, 0.56, 0.62) if locked else Color.WHITE)
	draw_rect(inner, INK, false, 4.0)
	if locked:
		_draw_padlock(Vector2(0, -6))
	# the number badge, bottom left (made levels in the dice meadow have none)
	if number > 0:
		var c := Vector2(r.position.x + 34, r.end.y - 30)
		draw_circle(c, 40, INK)
		draw_circle(c, 34, Color(0.75, 0.73, 0.7) if locked else HONEY)
		var txt := str(number)
		var fs := 46
		var w := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var base := c + Vector2(-w / 2.0, fs * 0.36)
		draw_string_outline(_font, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, INK)
		draw_string(_font, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, CREAM)
	# won: a gold star on the top right corner
	if won:
		var k := 92.0 / STAR.get_width()
		draw_set_transform(Vector2(r.end.x - 26, r.position.y + 22), 0.0, Vector2.ONE * k)
		draw_texture(STAR, -STAR.get_size() / 2.0)
		draw_set_transform(Vector2.ZERO)

func _draw_padlock(at: Vector2) -> void:
	# shackle, then the body with a keyhole
	draw_arc(at + Vector2(0, -12), 24, PI, TAU, 20, INK, 17.0)
	draw_arc(at + Vector2(0, -12), 24, PI, TAU, 20, Color("a2adb5"), 8.0)
	var body := StyleBoxFlat.new()
	body.bg_color = HONEY
	body.border_color = INK
	body.set_border_width_all(6)
	body.set_corner_radius_all(12)
	draw_style_box(body, Rect2(at + Vector2(-38, -14), Vector2(76, 60)))
	draw_circle(at + Vector2(0, 10), 8, INK)
	draw_rect(Rect2(at + Vector2(-3.5, 12), Vector2(7, 18)), INK)

## Generous: the whole card plus a margin.
func hit(p: Vector2) -> bool:
	var l := to_local(p)
	return absf(l.x) <= SIZE.x / 2.0 + 12 and absf(l.y) <= SIZE.y / 2.0 + 12

func _set_pulse(on: bool) -> void:
	if not is_inside_tree():
		return
	if _pulse:
		_pulse.kill()
		_pulse = null
	scale = Vector2.ONE * base_scale
	if on:
		_pulse = create_tween().set_loops()
		_pulse.tween_property(self, "scale", Vector2.ONE * 1.07 * base_scale, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_pulse.tween_property(self, "scale", Vector2.ONE * base_scale, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Pressed: a quick squash.
func press() -> void:
	if _pulse:
		_pulse.kill()
		_pulse = null
	var t := create_tween()
	t.tween_property(self, "scale", Vector2(1.1, 0.9) * base_scale, 0.07)
	t.tween_property(self, "scale", Vector2.ONE * base_scale, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

## "Not yet": a little shake (a locked level).
func wiggle() -> void:
	if _wiggle:
		_wiggle.kill()
	_wiggle = create_tween()
	for a in [0.08, -0.07, 0.05, -0.03, 0.0]:
		_wiggle.tween_property(self, "rotation", a, 0.07).set_trans(Tween.TRANS_SINE)
