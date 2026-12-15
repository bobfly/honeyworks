extends Node2D
class_name Puddle
## A muddy puddle on the grass (level 22 and later). Anything that rolls into it stops
## with a SPLASH: brown drops fly up and the puddle ripples. Picture only: the level
## watches the ball and calls splash().

const INK := Color("2b1a12")
const MUD := Color("7a5232")
const MUD_LIGHT := Color("9c7048")
const SHINE := Color(1, 1, 1, 0.35)

@export var width := 300.0
var _drops: CPUParticles2D
var _ripple := 0.0

func _ready() -> void:
	z_index = 1
	_drops = CPUParticles2D.new()
	_drops.emitting = false
	_drops.one_shot = true
	_drops.amount = 30
	_drops.lifetime = 0.9
	_drops.explosiveness = 0.95
	_drops.direction = Vector2(0, -1)
	_drops.spread = 50
	_drops.gravity = Vector2(0, 1800)
	_drops.initial_velocity_min = 380
	_drops.initial_velocity_max = 720
	_drops.scale_amount_min = 12
	_drops.scale_amount_max = 22
	_drops.color = MUD
	_drops.z_index = 3
	add_child(_drops)

func has_point(p: Vector2) -> bool:
	var l := to_local(p)
	return absf(l.x) < width * 0.45 and l.y > -90.0

## SPLASH at x (level coordinates).
func splash(at_x: float) -> void:
	_drops.position = Vector2(to_local(Vector2(at_x, 0)).x, -6)
	_drops.restart()
	_ripple = 1.0
	var t := create_tween()
	t.tween_property(self, "_ripple", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	Audio.play("puddle_splash")

func _process(_delta: float) -> void:
	if _ripple > 0.0:
		queue_redraw()

func _draw() -> void:
	var w := width / 2.0
	var squash := 1.0 + 0.08 * sin(_ripple * 18.0) * _ripple
	_ellipse(Vector2.ZERO, Vector2(w + 6, 30) * Vector2(squash, 1), INK)
	_ellipse(Vector2.ZERO, Vector2(w, 24) * Vector2(squash, 1), MUD)
	_ellipse(Vector2(-w * 0.15, -5), Vector2(w * 0.6, 10), MUD_LIGHT)
	_ellipse(Vector2(-w * 0.35, -8), Vector2(w * 0.18, 4), SHINE)
	if _ripple > 0.0:
		var r := (1.0 - _ripple)
		_ring(Vector2(w * 0.6 * r + 20, 12 * r + 4), Color(1, 1, 1, 0.5 * _ripple))

func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)

func _ring(r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 41:
		var a := TAU * i / 40.0
		pts.append(Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_polyline(pts, col, 3.0, true)
