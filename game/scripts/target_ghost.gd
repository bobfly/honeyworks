extends Node2D
## Soft dashed outline showing where a piece goes. Breathes gently, glows brighter
## (`glow` 0..1) as the dragged piece gets closer.
## With `always_shown` off (levels without helpers) it is invisible until a piece
## is dragged near, and fades in with `glow`.

var size := Vector2(392, 42)
var always_shown := true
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
	if always_shown or glow > 0.0:
		queue_redraw()

func _draw() -> void:
	var breathe := 0.5 + 0.5 * sin(_t * 3.0)
	var g := clampf(glow, 0.0, 1.0)
	var fade := 1.0 if always_shown else smoothstep(0.0, 0.45, g)
	if fade <= 0.0:
		return
	var r := Rect2(-size / 2, size)
	# outer glow
	for i in 3:
		var grow := 8.0 + i * 9.0 + 6.0 * g
		draw_rect(r.grow(grow), Color(1, 0.95, 0.5, (0.08 + 0.12 * g) * (1.0 - i * 0.3) * fade), false, 9.0)
	draw_rect(r, Color(1, 1, 1, (0.18 + 0.12 * breathe + 0.3 * g) * fade))
	var c := Color(1, 1, 1, 0.75 + 0.25 * g).lerp(Color("ffd23f"), g)
	c.a *= fade
	var w := 6.0 + 3.0 * g
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		draw_dashed_line(pts[i], pts[(i + 1) % 4], c, w, 18.0, true, true)
