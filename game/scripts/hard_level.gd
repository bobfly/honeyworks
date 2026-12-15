extends MediumLevel
class_name HardLevel
## Shared by the hard levels (41 to 60). Made gentle for toddlers (Bob, 2026-12-15): at
## most four pieces and one spare, one new thing at a time, no timing. Everything the
## medium levels do, and every spot shows as a faint outline from the start, lighting
## up as its piece comes near.

func add_pieces() -> void:
	super()
	for p in pieces:
		for g in p.all_targets():
			g.faint = true

## Call after add_spot() too, so extra spots are faint as well.
func faint_all() -> void:
	for p in pieces:
		for g in p.all_targets():
			g.faint = true

# ---------- a second honey pot (two-pot levels) ----------
## The first pot of a two-pot level: the same pot picture, its own body. Moss eats it
## when it reaches him; the level is won when the usual pot (`pot`) arrives after it.
var pot2: RigidBody2D
var pot2_start := Vector2.ZERO
var pot2_eaten := false

func add_pot2(at: Vector2) -> RigidBody2D:
	pot2_start = at
	pot2 = RigidBody2D.new()
	pot2.position = at
	pot2.mass = 0.3
	pot2.physics_material_override = material(0.6, 0.1)
	pot2.freeze = true
	pot2.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	var ps := CollisionPolygon2D.new()
	ps.polygon = PackedVector2Array([Vector2(-50, -36), Vector2(50, -36), Vector2(42, 56), Vector2(-42, 56)])
	pot2.add_child(ps)
	var wobble := Node2D.new()
	wobble.position = Vector2(0, 56)
	pot2.add_child(wobble)
	var s := sprite("res://art/honey-pot.svg", 0.8)
	s.position = Vector2(0, -60)
	wobble.add_child(s)
	add_child(pot2)
	return pot2

## Call after add_catch_area().
func catch_pot2() -> void:
	catch_area.body_entered.connect(_on_pot2_caught)

## Sends the first pot on its way.
func launch_pot2(v: Vector2, spin := 2.0) -> void:
	LevelBase.unfreeze(pot2)
	pot2.linear_velocity = LevelBase.fast(v)
	pot2.angular_velocity = spin

func _on_pot2_caught(body: Node) -> void:
	if body != pot2 or state != State.RUNNING or pot2_eaten or pot2.position.y > GROUND_Y - 120.0:
		return
	pot2_eaten = true
	pot2.set_deferred("freeze", true)
	var t := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(pot2, "position", moss.catch_point_global(), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(pot2, "rotation", 0.0, 0.25)
	t.chain().tween_callback(pot2.hide)
	moss.catch_and_eat()

## The first pot fell on the grass.
func pot2_missed() -> bool:
	return pot2 != null and not pot2.freeze and not pot2_eaten and pot2.position.y > GROUND_Y - 90.0

func reset_pot2() -> void:
	pot2.set_deferred("freeze", true)
	await get_tree().physics_frame
	pot2.position = pot2_start
	pot2.rotation = 0.0
	pot2.linear_velocity = Vector2.ZERO
	pot2.angular_velocity = 0.0
	pot2.show()
	sync_body(pot2)
	pot2_eaten = false

# ---------- the big win (levels 50 and 60) ----------
var confetti_shown := 0

## A big golden star (call from _build_level), then at the win confetti and a dance.
func big_star() -> void:
	(func(): star.size = 1.5).call_deferred()

func confetti_win() -> void:
	confetti_shown += 1
	var colors := [Color("ffd23f"), Color("ff8fab"), Color("7bd389"), Color("6ec6ff"), Color("c9a0ff")]
	for i in colors.size():
		var c := CPUParticles2D.new()
		c.position = Vector2(960, -40)
		c.one_shot = true
		c.amount = 24
		c.lifetime = 3.2
		c.explosiveness = 0.15
		c.texture = load("res://art/sparkle.svg")
		c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		c.emission_rect_extents = Vector2(980, 10)
		c.direction = Vector2(0, 1)
		c.spread = 40
		c.initial_velocity_min = 120
		c.initial_velocity_max = 260
		c.gravity = Vector2(0, 260)
		c.angular_velocity_min = -280
		c.angular_velocity_max = 280
		c.scale_amount_min = 0.2
		c.scale_amount_max = 0.45
		c.color = colors[i]
		c.z_index = 50
		add_child(c)
		c.emitting = true
		c.finished.connect(c.queue_free)
	pip.do_happy_dance()
	var home := moss.position
	var d := create_tween()
	for i in 3:
		d.tween_property(moss, "position:y", home.y - 40, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		d.parallel().tween_property(moss, "rotation", 0.08 if i % 2 == 0 else -0.08, 0.18)
		d.tween_property(moss, "position:y", home.y, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	d.tween_property(moss, "rotation", 0.0, 0.15)
