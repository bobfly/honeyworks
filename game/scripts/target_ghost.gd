extends Node2D
## Soft dashed outline showing where a piece goes. Breathes gently, glows brighter
## (`glow` 0..1) as the dragged piece gets closer.
## With `always_shown` off (levels without helpers) it is invisible until a piece
## is dragged near, and fades in with `glow`.

var size := Vector2(392, 42)
var always_shown := true
## Hard levels: shown only faintly until its piece comes near, then it lights up.
var faint := false
## Colour blocks (level 52): the outline takes the colour of the block that fits.
var tint := Color(0, 0, 0, 0)
## A round outline (for round pieces like the bumper) instead of a box.
var round := false
var glow := 0.0:
	set(v):
		if is_equal_approx(v, glow):
			return
		glow = v
		queue_redraw()
var _t := 0.0

func _ready() -> void:
	_update_process()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_update_process()

## Only breathe (redraw every frame) while the outline is on screen; a hidden or
## faded-out outline costs nothing.
func _update_process() -> void:
	set_process(is_visible_in_tree())

func _process(delta: float) -> void:
	_t += delta
	if always_shown or faint or glow > 0.0:
		queue_redraw()

func _draw() -> void:
	var breathe := 0.5 + 0.5 * sin(_t * 3.0)
	var g := clampf(glow, 0.0, 1.0)
	var fade := 1.0 if always_shown else smoothstep(0.0, 0.45, g)
	if faint:
		fade = 0.28 + 0.72 * smoothstep(0.0, 0.6, g)
		if tint.a > 0.0:
			fade = maxf(fade, 0.75)
	if fade <= 0.0:
		return
	if round:
		_draw_round(g, breathe, fade)
		return
	var r := Rect2(-size / 2, size)
	# outer glow
	for i in 3:
		var grow := 8.0 + i * 9.0 + 6.0 * g
		draw_rect(r.grow(grow), Color(1, 0.95, 0.5, (0.08 + 0.12 * g) * (1.0 - i * 0.3) * fade), false, 9.0)
	draw_rect(r, Color(1, 1, 1, (0.18 + 0.12 * breathe + 0.3 * g) * fade))
	var c := Color(1, 1, 1, 0.75 + 0.25 * g).lerp(Color("ffd23f"), g)
	if tint.a > 0.0:
		c = Color(tint, 0.85 + 0.15 * g)
		draw_rect(r, Color(tint, (0.4 + 0.15 * breathe) * fade))
	c.a *= fade
	var w := 6.0 + 3.0 * g
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		draw_dashed_line(pts[i], pts[(i + 1) % 4], c, w, 18.0, true, true)

func _draw_round(g: float, breathe: float, fade: float) -> void:
	var rad := size.x / 2.0
	for i in 3:
		var grow := 8.0 + i * 9.0 + 6.0 * g
		draw_arc(Vector2.ZERO, rad + grow, 0.0, TAU, 48, Color(1, 0.95, 0.5, (0.08 + 0.12 * g) * (1.0 - i * 0.3) * fade), 9.0, true)
	draw_circle(Vector2.ZERO, rad, Color(1, 1, 1, (0.18 + 0.12 * breathe + 0.3 * g) * fade))
	var c := Color(1, 1, 1, 0.75 + 0.25 * g).lerp(Color("ffd23f"), g)
	c.a *= fade
	var w := 6.0 + 3.0 * g
	var dashes := 16
	for i in dashes:
		var a0 := TAU * i / dashes
		draw_arc(Vector2.ZERO, rad, a0, a0 + TAU / dashes * 0.55, 6, c, w, true)
