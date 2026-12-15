extends Node2D
class_name WoodArt
## Draws a level's shelves, posts, pegs and seesaw rocks in the game itself, in the
## look of the baked backgrounds (_tools/art/background.py): warm wood with grain, a
## light top edge, nails, metal plates where a post meets its shelf, a soft shadow and
## the thick dark outline. Used by the levels made from data files, which share one
## meadow backdrop instead of each having its own baked picture.

const INK := Color("2b1a12")
const WOOD := Color("c98d4e")
const WOOD_DARK := Color("9c6433")
const WOOD_LIGHT := Color("e6b77c")
const POST := Color("9c6433")
const POST_DARK := Color("7a4c26")
const GRAIN := Color("7d4e27")
const METAL := Color("a2adb5")
const METAL_DARK := Color("6f7b85")
const METAL_LIGHT := Color("e8eef2")
const STONE := Color("b9b1a4")
const STONE_DARK := Color("8e8578")
const STONE_LIGHT := Color("dcd6cb")

var ground_y := 1040.0
## [x0, y0, x1, y1, thickness] (top edge, left to right)
var shelves: Array = []
## [x, y, w, h]
var posts: Array = []
## [post_x, y, tip_x]
var pegs: Array = []
## [centre_x, half_width, height]
var rocks: Array = []

func _init() -> void:
	z_index = -9   # just above the backdrop, under everything else

func _draw() -> void:
	for p in posts:
		_post(p[0], p[1], p[2], p[3])
	for s in shelves:
		_shelf(s[0], s[1], s[2], s[3], s[4])
	for g in pegs:
		_peg(g[0], g[1], g[2])
	for r in rocks:
		_rock(r[0], r[1], r[2])
	for p in posts:
		var mid: float = p[0] + p[2] / 2.0
		for s in shelves:
			if s[0] <= mid and mid <= s[2]:
				var top: float = s[1] + (mid - s[0]) * (s[3] - s[1]) / (s[2] - s[0]) + s[4]
				if absf(top - p[1]) < 40.0:
					_bracket(p[0], top - 2.0, p[2])

# ---------- pieces of wood ----------

func _post(x: float, y: float, w: float, h: float) -> void:
	_soft_shadow(Vector2(x + w / 2 + 4, ground_y + 4), Vector2(w * 2.2, 9), 0.3)
	var pts := _rect(x, y, w, h)
	draw_colored_polygon(pts, POST)
	draw_colored_polygon(_rect(x, y, w * 0.32, h), POST_DARK)   # the shady side
	draw_line(Vector2(x + w - 5, y + 6), Vector2(x + w - 5, y + h - 6), Color(WOOD, 0.8), 3.0)
	_grain([Vector2(x + w * 0.35, y + 30), Vector2(x + w * 0.4, y + h * 0.4), Vector2(x + w * 0.32, y + h * 0.7)], 2.6, 0.8)
	_grain([Vector2(x + w * 0.7, y + h * 0.45), Vector2(x + w * 0.66, y + h - 30)], 2.4, 0.7)
	_ink(pts, 6.0)

func _shelf(x0: float, y0: float, x1: float, y1: float, d: float) -> void:
	var slope := (y1 - y0) / (x1 - x0)
	var at := func(x: float, dy: float) -> Vector2: return Vector2(x, y0 + (x - x0) * slope + dy)
	draw_colored_polygon(PackedVector2Array([at.call(x0 + 10, d), at.call(x1 - 6, d), at.call(x1 - 6, d + 16),
		at.call(x0 + 10, d + 16)]), Color(INK, 0.13))
	var board := PackedVector2Array([Vector2(x0, y0), Vector2(x1, y1), Vector2(x1, y1 + d), Vector2(x0, y0 + d)])
	draw_colored_polygon(board, WOOD)
	draw_colored_polygon(PackedVector2Array([at.call(x0, d - 7), at.call(x1, d - 7), at.call(x1, d), at.call(x0, d)]),
		Color(WOOD_DARK, 0.55))
	draw_colored_polygon(PackedVector2Array([at.call(x0, 0), at.call(x1, 0), at.call(x1, 9), at.call(x0, 9)]),
		Color(WOOD_LIGHT, 0.8))
	draw_line(at.call(x0 + 4, 9), at.call(x1 - 4, 9), Color(WOOD_DARK, 0.7), 2.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x0 * 7 + y0)
	var x := x0 + 30
	while x < x1 - 80:
		var ln := rng.randf_range(50, 120)
		var dy := rng.randf_range(14, d - 6)
		_grain([at.call(x, dy), at.call(x + ln * 0.5, dy - 1.5), at.call(x + ln, dy)], 2.8, 0.85)
		x += ln + rng.randf_range(30, 90)
	_ink(board, 8.0)
	var nails := [x0 + 16, x1 - 16]
	for p in posts:
		var mid: float = p[0] + p[2] / 2.0
		if x0 < mid and mid < x1:
			nails.append(mid)
	for nx in nails:
		_nail(at.call(nx, d * 0.6), 4.5)

func _bracket(x: float, y: float, w: float) -> void:
	var plate := _rect(x - 8, y - 2, w + 16, 28)
	draw_colored_polygon(plate, METAL)
	draw_colored_polygon(_rect(x - 8, y + 18, w + 16, 8), METAL_DARK)
	draw_line(Vector2(x - 4, y + 3), Vector2(x + w + 4, y + 3), METAL_LIGHT, 2.5)
	_ink(plate, 4.5)
	_nail(Vector2(x + 2, y + 12), 3.2)
	_nail(Vector2(x + w - 2, y + 12), 3.2)

func _peg(post_x: float, y: float, tip_x: float) -> void:
	var a := minf(post_x, tip_x)
	var b := maxf(post_x, tip_x)
	var arm := _rect(a, y - 9, b - a, 18)
	draw_colored_polygon(arm, WOOD)
	draw_colored_polygon(_rect(a, y + 3, b - a, 6), Color(WOOD_DARK, 0.6))
	_grain([Vector2(a + 10, y - 2), Vector2(b - 10, y - 3)], 2.4, 0.7)
	_ink(arm, 6.0)
	draw_circle(Vector2(tip_x, y), 16, WOOD)
	draw_circle(Vector2(tip_x - 3, y + 4), 11, Color(WOOD_DARK, 0.5))
	draw_circle(Vector2(tip_x + 4, y - 5), 5, Color(WOOD_LIGHT, 0.7))
	draw_arc(Vector2(tip_x, y), 16, 0, TAU, 32, INK, 6.0, true)
	_nail(Vector2(post_x + (13.0 if tip_x > post_x else -13.0), y), 4.5)

func _rock(cx: float, hw: float, h: float) -> void:
	_soft_shadow(Vector2(cx + 6, ground_y + 4), Vector2(hw * 1.15, 10), 0.3)
	var pts := PackedVector2Array()
	for i in 17:
		var a := PI * i / 16.0
		var k := 1.0 + 0.04 * sin(i * 1.7)
		pts.append(Vector2(cx - cos(a) * hw * k, ground_y + 4 - pow(sin(a), 0.8) * (h + 4)))
	draw_colored_polygon(pts, STONE)
	var shade := PackedVector2Array()
	for p in pts:
		if p.x < cx - hw * 0.25:
			shade.append(p)
	shade.append(Vector2(cx - hw * 0.25, ground_y + 4))
	if shade.size() >= 3:
		draw_colored_polygon(shade, Color(STONE_DARK, 0.6))
	draw_circle(Vector2(cx + hw * 0.3, ground_y - h * 0.6), hw * 0.18, Color(STONE_LIGHT, 0.7))
	_grain([Vector2(cx - hw * 0.45, ground_y - h * 0.35), Vector2(cx - hw * 0.2, ground_y - h * 0.5),
		Vector2(cx + hw * 0.05, ground_y - h * 0.42)], 2.8, 0.8, STONE_DARK)
	_ink(pts, 8.0)

# ---------- drawing helpers ----------

func _rect(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])

## The thick dark outline every shape in the game has.
func _ink(pts: PackedVector2Array, width: float) -> void:
	var closed := pts.duplicate()
	closed.append(pts[0])
	closed.append(pts[1])   # overlap the first corner so it joins cleanly
	draw_polyline(closed, INK, width, true)
	for p in pts:
		draw_circle(p, width * 0.5, INK)

func _grain(pts: Array, width: float, alpha: float, color := GRAIN) -> void:
	draw_polyline(PackedVector2Array(pts), Color(color, alpha), width, true)

func _nail(at: Vector2, r: float) -> void:
	draw_circle(at, r + 1.6, INK)
	draw_circle(at, r, METAL)
	draw_circle(at + Vector2(r * 0.3, -r * 0.3), r * 0.45, METAL_LIGHT)

## A soft shadow on the grass: a few stacked ellipses, darkest in the middle.
func _soft_shadow(c: Vector2, r: Vector2, opacity: float) -> void:
	for i in 4:
		var k := 1.0 - i * 0.22
		var pts := PackedVector2Array()
		for j in 24:
			var a := TAU * j / 24.0
			pts.append(c + Vector2(cos(a) * r.x * k, sin(a) * r.y * k))
		draw_colored_polygon(pts, Color(INK, opacity * 0.3))
