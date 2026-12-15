extends DraggablePart
## The conveyor belt (parts/belt.md): a dark rubber belt round two metal rollers, on a
## wooden rail with a big yellow arrow showing which way it runs. During a run the belt
## moves: little light tread marks slide along its top, the rollers spin, and anything
## lying on it is carried the arrow's way (a StaticBody's constant_linear_velocity).
## `facing` 1 runs right, -1 left; on turnable levels a tap turns it round.

signal carried

## How fast the top of the belt moves (px/s).
var speed := 420.0
var running := false
var ball: RigidBody2D
var _offset := 0.0
var _treads: Array[Node2D] = []
var _rollers: Array[Node2D] = []
var _sang := false

const HALF := 172.0
const TOP := -21.0

func _make_art() -> Node2D:
	var root := Node2D.new()
	var s := Sprite2D.new()
	s.texture = load(art)
	s.scale = Vector2.ONE * 0.5
	s.position = Vector2(0, 19)
	root.add_child(s)
	var marks := Node2D.new()
	marks.draw.connect(_draw_treads.bind(marks))
	root.add_child(marks)
	_treads.append(marks)
	for x in [-150.0, 150.0]:
		var r := Node2D.new()
		r.position = Vector2(x, 0)
		r.draw.connect(func(): r.draw_line(Vector2(-10, 0), Vector2(10, 0), Color(0.17, 0.1, 0.07, 0.7), 3.0); r.draw_line(Vector2(0, -10), Vector2(0, 10), Color(0.17, 0.1, 0.07, 0.7), 3.0))
		root.add_child(r)
		_rollers.append(r)
	return root

## The tread marks: short light bars along the belt's top, sliding while it runs.
func _draw_treads(n: Node2D) -> void:
	var gap := 38.0
	var o := fposmod(_offset, gap)
	var x := -HALF + 22.0 + o
	while x < HALF - 22.0:
		n.draw_line(Vector2(x, TOP + 4), Vector2(x + 14, TOP + 4), Color(1, 1, 1, 0.28), 3.5, true)
		x += gap

func arm(the_ball: RigidBody2D) -> void:
	ball = the_ball
	running = true
	_sang = false
	constant_linear_velocity = LevelBase.fast(Vector2(speed * facing, 0)).rotated(global_rotation)

func disarm() -> void:
	running = false
	constant_linear_velocity = Vector2.ZERO

func _physics_process(delta: float) -> void:
	if not running:
		return
	# the art is mirrored when facing left, so the marks always slide the arrow's way
	_offset += speed * delta
	for t in _treads:
		t.queue_redraw()
	for r in _rollers:
		r.rotation += speed * delta / 16.0
	if ball and not ball.freeze and _touching(ball):
		# carry it the arrow's way along the belt (the static body's surface speed
		# alone lets a rolling ball slip on a slope)
		var dir := Vector2(facing, 0).rotated(global_rotation)
		var along := ball.linear_velocity.dot(dir)
		var want := LevelBase.fast(dir * speed).length()
		if along < want:
			ball.linear_velocity += dir * minf(want - along, want * 6.0 * delta)
		if not _sang:
			_sang = true
			Audio.play("belt_whirr")
			carried.emit()

## The ball sits on the belt's top.
func _touching(b: Node2D) -> bool:
	var local := to_local(b.global_position)
	return absf(local.x) < HALF + 10.0 and local.y < TOP and local.y > TOP - 60.0

## The turn badge sits under the rail's right end, out of the ball's way.
func turn_badge_at() -> Vector2:
	return Vector2(120, 82)
