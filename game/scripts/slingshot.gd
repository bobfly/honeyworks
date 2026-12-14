extends DraggablePart
## The slingshot (parts/slingshot.md): a Y-shaped branch with a stretchy band and a
## leather pouch. When armed for a run, a ball that rolls up to it hops into the pouch;
## the band stretches back (creak), then TWANG: the ball is flung along a fixed, tuned
## arc to `fling_apex` (scripted, like the springboard and the bumper, so the same
## placement always wins). The band snaps forward and wobbles.

signal flung

## Where the band ties on, and where the pouch rests, in the part's own coordinates.
const TIP_L := Vector2(-53, -89)
const TIP_R := Vector2(53, -89)
const POUCH_REST := Vector2(0, -52)
## How far back the band stretches (back = toward the left, away from where it flings).
const POUCH_PULLED := Vector2(-88, -20)
## The ball counts as arrived when it is this close, on the right-hand side.
const REACH := 125.0

## Highest point of the fling, in level coordinates. The level sets it.
@export var fling_apex := Vector2(800, 80)

var ball: RigidBody2D
var armed := false
var face: Node2D
var _busy := false
var _tween: Tween

func _make_art() -> Node2D:
	var root := Node2D.new()
	var branch := _sprite("branch")
	branch.position = Vector2(5, 1)   # the art's box is 210 x 262, centred on the branch
	root.add_child(branch)
	for w in [[17.0, Color("2b1a12")], [9.0, Color("b8232f")]]:
		var band := Line2D.new()
		band.width = w[0]
		band.default_color = w[1]
		band.joint_mode = Line2D.LINE_JOINT_ROUND
		band.begin_cap_mode = Line2D.LINE_CAP_ROUND
		band.end_cap_mode = Line2D.LINE_CAP_ROUND
		band.points = PackedVector2Array([TIP_L, POUCH_REST, TIP_R])
		root.add_child(band)
	var pouch := _sprite("pouch")
	pouch.position = POUCH_REST
	root.add_child(pouch)
	return root

func _build_extra() -> void:
	face = look.get_child(1)

func _sprite(name_: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://art/slingshot/%s.svg" % name_)
	s.scale = Vector2.ONE * art_scale * 0.5   # imported at 2x
	return s

## Moves the pouch (and the band with it), in the part's own coordinates.
func _set_pouch(p: Vector2) -> void:
	for copy in [look.get_child(0), face]:
		copy.get_child(1).points = PackedVector2Array([TIP_L, p, TIP_R])
		copy.get_child(2).points = PackedVector2Array([TIP_L, p, TIP_R])
		copy.get_child(3).position = p

func arm(the_ball: RigidBody2D, apex: Vector2) -> void:
	ball = the_ball
	fling_apex = apex
	armed = true
	_busy = false

func disarm() -> void:
	armed = false
	_busy = false
	if _tween:
		_tween.kill()
		_tween = null
	_set_pouch(POUCH_REST)

func _physics_process(_delta: float) -> void:
	if not armed or _busy or ball == null or ball.freeze:
		return
	var d := ball.position - global_position
	if d.x < REACH and d.x > -40.0 and d.y > -40.0:
		_catch()

func _catch() -> void:
	_busy = true
	armed = false
	ball.set_deferred("freeze", true)
	await get_tree().physics_frame
	var rest := global_position + POUCH_REST
	var pulled := global_position + POUCH_PULLED
	var from := ball.position
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween = t
	# a little hop up into the pouch
	t.tween_method(func(f: float):
		var mid := (from + rest) / 2.0 + Vector2(0, -60)
		ball.position = from.lerp(mid, f).lerp(mid.lerp(rest, f), f), 0.0, 1.0, 0.28).set_trans(Tween.TRANS_SINE)
	t.tween_callback(Audio.play.bind("sling_stretch"))
	# the band stretches way back, the ball with it
	t.tween_method(func(f: float):
		var p := POUCH_REST.lerp(POUCH_PULLED, f)
		_set_pouch(p)
		ball.position = global_position + p, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.15)
	await t.finished
	if not _busy:
		return   # disarmed meanwhile (the level was reset)
	_fling(pulled)

func _fling(from: Vector2) -> void:
	var g := float(ProjectSettings.get_setting("physics/2d/default_gravity")) * ball.gravity_scale
	ball.position = from
	var vy := -sqrt(2.0 * g * maxf(from.y - fling_apex.y, 10.0))
	var t_up := -vy / g
	ball.linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	ball.linear_damp = 0.0
	LevelBase.unfreeze(ball)
	ball.angular_velocity = 0.0
	ball.linear_velocity = Vector2((fling_apex.x - from.x) / t_up, vy)
	Audio.play("sling_twang")
	flung.emit()
	_busy = false
	# the band snaps forward past its rest, then wobbles still
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween = t
	t.tween_method(_set_pouch, POUCH_PULLED, POUCH_REST + Vector2(30, -14), 0.06)
	t.tween_method(_set_pouch, POUCH_REST + Vector2(30, -14), POUCH_REST, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
