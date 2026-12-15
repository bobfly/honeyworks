extends StaticBody2D
class_name Gate
## The little wooden gate (parts/lever.md): hangs from a hinge at its top and holds the
## honey pot back. A rope runs from it to a lever's spot; when the lever clicks down the
## rope pulls tight and the gate swings up and open (creak), and what it held rolls
## out. close() lets it swing back for the next try. Scenery: the level owns it.

## The hinge is the node's position; the gate hangs 158 px below it.
const HANG := 158.0
const OPEN := -1.7

var opened := false
var look: Sprite2D
var _shape: CollisionShape2D
var _rope: Line2D
var _rope_from := Vector2.INF
var _tight := 0.0

func _ready() -> void:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(60, HANG - 10)
	cs.shape = r
	cs.position = Vector2(0, HANG / 2.0 + 4)
	add_child(cs)
	_shape = cs
	look = Sprite2D.new()
	look.texture = load("res://art/lever/gate.svg")
	look.scale = Vector2.ONE * 0.5
	look.centered = false
	look.offset = Vector2(-45, -12) * 2.0
	add_child(look)

## A rope from `from` (level coordinates: the lever's foot) to the hinge's top, sagging
## until the lever pulls it tight. Drawn behind the gate.
func add_rope(level: Node2D, from: Vector2) -> void:
	_rope_from = from
	_rope = Line2D.new()
	_rope.width = 6.0
	_rope.default_color = Color("8a5a2b")
	_rope.joint_mode = Line2D.LINE_JOINT_ROUND
	_rope.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_rope.end_cap_mode = Line2D.LINE_CAP_ROUND
	_rope.z_index = -1
	level.add_child(_rope)
	_rope.visible = false
	_draw_rope()

## The rope shows only while the lever sits on its spot.
func show_rope(on: bool) -> void:
	if _rope:
		_rope.visible = on

func _draw_rope() -> void:
	if _rope == null:
		return
	var a := _rope_from
	var b := global_position + Vector2(0, -6)
	var pts := PackedVector2Array()
	var sag := lerpf(90.0, 6.0, _tight)
	for i in 21:
		var t := i / 20.0
		pts.append(a.lerp(b, t) + Vector2(0, sin(t * PI) * sag))
	_rope.points = pts

func _process(_delta: float) -> void:
	if _rope and _rope.visible:
		_draw_rope()

## The rope pulls tight and the gate swings up.
func open() -> void:
	if opened:
		return
	opened = true
	Audio.play("gate_creak")
	var t := create_tween()
	t.tween_property(self, "_tight", 1.0, 0.12)
	t.tween_property(self, "rotation", OPEN, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_shape.set_deferred("disabled", true)

func close() -> void:
	opened = false
	_shape.set_deferred("disabled", false)
	var t := create_tween()
	t.tween_property(self, "rotation", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(self, "_tight", 0.0, 0.5)
