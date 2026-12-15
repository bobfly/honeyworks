extends DraggablePart
## The lever (parts/lever.md): a little wooden lever on a low foot, its arm sticking up
## with a red knob on the end. Placed on a shelf, it stands at the back, behind the
## ball's road. When armed for a run, the ball rolling past the knob pushes the arm
## down, CLICK, and it tugs the rope to the level's gate (`pressed`). Something else can
## press it too (a falling block, the sail cart): the level calls press().

signal pressed

## The arm's turn: up and ready, and pressed down flat.
const UP := -0.55
const DOWN := 0.12
## The pivot, in the part's own coordinates (the foot is 120 x 58, centred).
const PIVOT := Vector2(-30, -7)
const ARM_LEN := 128.0
## A ball this close to the knob presses it.
const REACH := 70.0

var ball: RigidBody2D
var armed := false
var is_down := false
var _arms: Array[Node2D] = []

func _make_art() -> Node2D:
	var root := Node2D.new()
	var arm := Node2D.new()
	arm.position = PIVOT
	arm.rotation = UP
	var a := Sprite2D.new()
	a.texture = load("res://art/lever/arm.svg")
	a.scale = Vector2.ONE * 0.5
	a.position = Vector2(86 - 22, 0)
	arm.add_child(a)
	root.add_child(arm)
	var base := Sprite2D.new()
	base.texture = load("res://art/lever/base.svg")
	base.scale = Vector2.ONE * 0.5
	root.add_child(base)
	_arms.append(arm)
	return root

## Picture only: the ball rolls in front of it.
func _build_extra() -> void:
	collision_layer = 0
	collision_mask = 0

## Where the knob is now (level coordinates).
func knob() -> Vector2:
	var a := UP if not is_down else DOWN
	return global_position + Vector2((PIVOT.x + cos(a) * ARM_LEN) * facing, PIVOT.y + sin(a) * ARM_LEN)

func arm(the_ball: RigidBody2D) -> void:
	ball = the_ball
	armed = true

func disarm() -> void:
	armed = false
	if is_down:
		is_down = false
		for a in _arms:
			var t := create_tween()
			t.tween_property(a, "rotation", UP, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _physics_process(_delta: float) -> void:
	if not armed or is_down or ball == null or ball.freeze or not ball.visible:
		return
	if ball.position.distance_to(knob()) < REACH:
		press()

## CLICK: the arm goes down flat and stays down.
func press() -> void:
	if is_down:
		return
	is_down = true
	armed = false
	Audio.play("lever_click")
	for a in _arms:
		var t := create_tween()
		t.tween_property(a, "rotation", DOWN, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(a, "rotation", DOWN - 0.06, 0.05)
		t.tween_property(a, "rotation", DOWN, 0.12)
	pressed.emit()
