extends Node2D
## Big round button for small fingers: a play triangle or a "play again" circular arrow.
## Grey and still while it can't be used; gently pulses when it wants to be pressed.

@export var radius := 100.0
var icon := "play":
	set(v):
		icon = v
		queue_redraw()
var color := Color("3fbf4f"):
	set(v):
		color = v
		queue_redraw()
## Face colour by name ("green", "orange", "red", "teal", "purple"); empty = from `color`.
var tone := "":
	set(v):
		tone = v
		queue_redraw()
## Mirror the icon (a "next" arrow pointing back).
var flip_icon := false:
	set(v):
		flip_icon = v
		queue_redraw()
var enabled := true:
	set(v):
		enabled = v
		queue_redraw()
		_set_pulse(v)

var _pulse: Tween
var _wiggle: Tween
var _face: Sprite2D
var _icon: Sprite2D

const FACES := {"green": preload("res://art/ui/button-green.svg"), "orange": preload("res://art/ui/button-orange.svg"),
	"grey": preload("res://art/ui/button-grey.svg"), "red": preload("res://art/ui/button-red.svg"),
	"teal": preload("res://art/ui/button-teal.svg"), "purple": preload("res://art/ui/button-purple.svg")}
const ICONS := {"play": preload("res://art/ui/icon-play.svg"), "next": preload("res://art/ui/icon-next.svg"),
	"retry": preload("res://art/ui/icon-retry.svg"), "home": preload("res://art/ui/icon-home.svg"),
	"check": preload("res://art/ui/icon-check.svg"), "cross": preload("res://art/ui/icon-cross.svg"),
	"back": preload("res://art/ui/icon-back.svg"), "gear": preload("res://art/ui/icon-gear.svg"),
	"door": preload("res://art/ui/icon-door.svg"), "hint": preload("res://art/ui/icon-hint.svg"),
	"dice": preload("res://art/ui/icon-dice.svg")}

func _ready() -> void:
	_face = Sprite2D.new()
	_face.offset = Vector2(5, 10)          # the button picture has its shadow below right
	add_child(_face)
	_icon = Sprite2D.new()
	add_child(_icon)
	_refresh()

func _draw() -> void:
	_refresh()

func _refresh() -> void:
	if _face == null:
		return
	var k := radius / 100.0
	var face := "grey"
	if enabled:
		face = tone if tone != "" else ("orange" if color.h < 0.15 else "green")
	_face.texture = FACES[face]
	_face.scale = Vector2.ONE * k
	var name := icon if ICONS.has(icon) else "retry"
	_icon.texture = ICONS[name]
	_icon.centered = false
	_icon.offset = IconFit.origin(name)
	_icon.scale = Vector2.ONE * k * IconFit.scale_for(name, IconFit.INNER_100)
	if flip_icon:
		_icon.scale.x = -_icon.scale.x
	_icon.modulate = Color.WHITE if enabled else Color(0.93, 0.92, 0.9)

func hit(p: Vector2) -> bool:
	return visible and to_local(p).length() <= radius + 20

func _set_pulse(on: bool) -> void:
	if _pulse:
		_pulse.kill()
		_pulse = null
	if on:
		_pulse = create_tween().set_loops()
		_pulse.tween_property(self, "scale", Vector2.ONE * 1.1, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_pulse.tween_property(self, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.2)

## A little "not yet" shake when pressed while grey.
func wiggle() -> void:
	if _wiggle:
		_wiggle.kill()
	_wiggle = create_tween()
	for a in [0.18, -0.15, 0.1, -0.06, 0.0]:
		_wiggle.tween_property(self, "rotation", a, 0.07).set_trans(Tween.TRANS_SINE)

## Pops in from nothing.
func pop_in() -> void:
	Audio.play("ui_pop")
	visible = true
	scale = Vector2.ZERO
	var t := create_tween()
	t.tween_property(self, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(_set_pulse.bind(enabled))

func hide_away() -> void:
	_set_pulse(false)
	var t := create_tween()
	t.tween_property(self, "scale", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(hide)
