extends MediumLevel
class_name DataLevel
## A level built from a small data file (game/levels/data/*.json) instead of its own
## script: the shelves, posts and pegs, Pip and his shot, Moss, the ball, the pot, the
## pieces for the tray and how the honey gets to Moss. The level maker writes these
## files; every one is played on the Mac before it is kept.
##
## File layout (all positions in screen pixels, 1920 x 1200; y grows downwards):
##   background  "level-02": a baked picture in art/bg/, or "backdrop-1" to "backdrop-4":
##               a shared meadow, with the wood drawn by the game (WoodArt)
##   tray        [x, y, w, h]          run_limit  seconds before a run is a miss
##   posts       [[x, y, w, h], ...]   shelves    [[x0, y0, x1, y1], ...] (top edge)
##   pegs        [[post_x, y, tip_x]]  rocks      [[centre_x, half_width, height]]
##   pip         {at, facing_right, shot: [vx, vy], squash: [sx, sy]} or, with
##               "pusher": [x, y], Pip whacks a spring box on his shelf instead
##   moss, ball, pot   [x, y]          catch      [centre_x, centre_y, w, h]
##   pieces      [{kind, tray, goal, ...}]   kinds: plank (angle in degrees), springboard
##               (apex, fallback: lower top points when nothing catches it), fan, bumper (apex),
##               slingshot (apex: it flings the ball back over Pip), pipe (mirror: mouths on
##               the left), belt (angle, facing), block (fills a gap in the "blocks" row)
##   stops       [{rect: [x, y, w, h], back: [vx, vy]}]  stopper posts the ball bonks back off
##   walls       [[x, y, w, h], ...]   short posts on a shelf end the ball rolls back off
##   hedges      [{at: [x, y], size: [w, h]}]           bushes on the grass
##   ending      (see below) or {kind:"blocks", y, slots, gaps, push}: a row of tall blocks the ball
##               topples, the last one knocking the pot with `push`
##   ending      {kind: "knock"} (the ball hits the pot), with "push": [vx, vy] the pot is
##               tipped to Moss by that push when the ball reaches it, or
##               {kind: "cart", start, end, paws} (a fan sails the pot to Moss), or
##               {kind: "gate", hinge, out}: the pot waits behind a gate; the "lever" piece
##               (its rope ties on) opens it when the ball passes, and the pot slides out with `out`, or
##               {kind: "lift", wheel, high_y, tip}: a pulley wheel; the "bucket" piece hangs on its
##               left hook (wheel.x - 80, high_y); the ball drops in, sinks it and lifts the honey
##               bucket (on the grass under wheel.x + 80) up to high_y, where it tips the pot out

const DATA_DIR := "res://levels/data/"
const PIECE_SCENES := {
	"plank": preload("res://parts/plank.tscn"),
	"springboard": preload("res://parts/pip-tail-spring.tscn"),
	"fan": preload("res://parts/paddle-fan.tscn"),
	"bumper": preload("res://parts/honey-bumper.tscn"),
	"slingshot": preload("res://parts/slingshot.tscn"),
	"pipe": preload("res://parts/pipe.tscn"),
	"belt": preload("res://parts/belt.tscn"),
	"block": preload("res://parts/block.tscn"),
	"lever": preload("res://parts/lever.tscn"),
	"bucket": preload("res://parts/bucket.tscn"),
}
const LIFT_TIME := 2.4
const POT_IN_BUCKET := Vector2(0, -40)

var data: Dictionary
var pusher: Node2D
var cart: LeafBoat
## Each springboard with the top point it throws the ball to: [piece, apex].
var _springs: Array = []
var _fans: Array[DraggablePart] = []
## Each bumper with the point it knocks the ball to: [piece, apex].
var _bumpers: Array = []
## Each slingshot with the top point it flings the ball to: [piece, apex].
var _slings: Array = []
var flung := false
var _pip_turn: Tween
var _pipes: Array = []
var _belts: Array = []
## The "blocks" ending: a row of tall blocks the ball knocks over, the last one
## knocking the pot to Moss. The block pieces fill its gaps, any block in any gap.
var row: DominoRow
var _blocks: Array = []
## The "gate" ending: the levers' ropes open it.
var gate: Gate
var _levers: Array = []
var gate_opened := false
## The "lift" ending: a pulley, the hung bucket piece and the honey bucket on the grass.
var pulley: Node2D
var bucket_l: DraggablePart
var bucket_r: Sprite2D
var hook: Sprite2D
var rope: Line2D
var _lift: Tween
var _ball_in := false
var lifted := false
var _gap_slots: Array = []
var _gap_piece: Array = []
var _row_started := false
var piped := false
var _knocked := false
var pinged := false
var bonked := false
var _boings := 0
## For the checks: what happened on the last run.
var bounced := false
var sailed := false

static func v(a: Array) -> Vector2:
	return Vector2(a[0], a[1])

static func load_file(file_name: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(DATA_DIR + file_name + ".json")
	var parsed = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}

func _init() -> void:
	level_number = 0
	data = load_file(Game.data_level)
	assert(not data.is_empty(), "data level %s: missing or broken file" % Game.data_level)
	var t: Array = data.get("tray", [40, 1066, 560, 116])
	tray_rect = Rect2(t[0], t[1], t[2], t[3])
	run_limit = data.get("run_limit", 12.0)

func _build_level() -> void:
	for p in data.get("posts", []):
		post(Rect2(p[0], p[1], p[2], p[3]))
	for s in data.get("shelves", []):
		shelf(Vector2(s[0], s[1]), Vector2(s[2], s[3]))
	for g in data.get("pegs", []):
		peg(g[0], g[1], g[2])
	for r in data.get("rocks", []):
		rock(r[0], r[1], r[2])
	for st in data.get("stops", []):
		# a wooden stopper post: the ball bonks off it and rolls back the other way
		var r := Rect2(st["rect"][0], st["rect"][1], st["rect"][2], st["rect"][3])
		post(Rect2(r.position.x, r.position.y, r.size.x, GROUND_Y - r.position.y))
		var stop := static_poly(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end,
			r.position + Vector2(0, r.size.y)]), Color(0, 0, 0, 0))
		stop.physics_material_override = material(0.5, 0.35)
		stop.set_meta("stop", v(st["back"]))
	for w in data.get("walls", []):
		# a short wooden post standing on a shelf: the ball knocks into it and rolls back
		var wr := Rect2(w[0], w[1], w[2], w[3])
		post(wr)
		var wall := static_poly(PackedVector2Array([wr.position, wr.position + Vector2(wr.size.x, 0), wr.end,
			wr.position + Vector2(0, wr.size.y)]), Color(0, 0, 0, 0))
		wall.physics_material_override = material(0.4, 0.3)
	for h in data.get("hedges", []):
		_add_hedge(v(h["at"]), v(h.get("size", [200, 400])))

	var pd: Dictionary = data["pip"]
	if pd.has("pusher"):
		pusher = Node2D.new()
		pusher.set_script(preload("res://scripts/pusher.gd"))
		pusher.position = v(pd["pusher"])
		pusher.rotation = _shelf_angle_at(pusher.position)
		add_child(pusher)

	for d in data.get("pieces", []):
		var p := piece(PIECE_SCENES[d["kind"]], v(d["tray"]), v(d["goal"]), d.get("need", true))
		match d["kind"]:
			"springboard":
				_springs.append([p, v(d["apex"])])
				p.boinged.connect(_on_boing)
			"fan":
				_fans.append(p)
				p.blow_started.connect(_on_blow)
			"bumper":
				_bumpers.append([p, v(d["apex"])])
				p.pinged.connect(_on_ping)
			"slingshot":
				_slings.append([p, v(d["apex"])])
				p.flung.connect(_on_flung)
			"pipe":
				p.mirror = d.get("mirror", false)
				_pipes.append(p)
				p.swallowed.connect(func(): pip.look_at_global(p.top_mouth()))
				p.popped.connect(func(): piped = true; pip.clear_look(); pip.do_boing(); squash_ball(Vector2(1.2, 0.8)))
			"belt":
				p.facing = d.get("facing", 1)
				p.right_facing = p.facing
				_belts.append(p)
			"block":
				_blocks.append(p)
			"lever":
				_levers.append(p)
				p.pressed.connect(_on_lever)
			"bucket":
				bucket_l = p
		if d.has("angle"):
			p.goal_rot = deg_to_rad(d["angle"])
		if d.has("fallback"):
			p.set_meta("fallback", d["fallback"])

	var ending: Dictionary = data.get("ending", {"kind": "knock"})
	if ending["kind"] == "blocks":
		_build_row(ending)
	if ending["kind"] == "gate":
		gate = Gate.new()
		gate.position = v(ending["hinge"])
		add_child(gate)
		if not _levers.is_empty():
			gate.add_rope(self, _levers[0].goal_pos + Vector2(40, 22))
	add_pip(v(pd["at"]), pd.get("facing_right", true))
	add_moss(v(data["moss"]))
	add_ball(v(data["ball"]))
	if ending["kind"] == "cart":
		add_pot(v(ending["start"]) + LeafBoat.POT_ON_BOAT)
		cart = LeafBoat.new()
		cart.setup(self, v(ending["start"]), v(ending["end"]), v(ending["paws"]))
		add_child(cart)
	elif ending["kind"] == "lift":
		_build_lift(ending)
	else:
		add_pot(v(data["pot"]))
	add_pieces()
	if hook:
		move_child(hook, -1)   # the hook in front of the bucket's handle
		_draw_rope()
	for p in pieces:
		p.target.rotation = p.goal_rot
	var c: Array = data["catch"]
	add_catch_area(Vector2(c[0], c[1]), Vector2(c[2], c[3]))

## The row of blocks: standing ones drawn, a solid first one the ball bumps into, and
## the block pieces aimed at the gaps.
func _build_row(e: Dictionary) -> void:
	_gap_slots = e["gaps"]
	row = DominoRow.new(self, e["y"], e["slots"], _gap_slots)
	row.push_x = data["pot"][0] - 50.0
	row.reached_end.connect(_on_row_end)
	var first := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(DominoRow.WIDTH, DominoRow.HEIGHT)
	cs.shape = rect
	first.add_child(cs)
	first.position = row.centre(0)
	add_child(first)
	_gap_piece.resize(_gap_slots.size())
	for i in _blocks.size():
		_blocks[i].goal_pos = row.centre(_gap_slots[i])

## A block goes in the nearest free gap (any block in any gap).
func _assign_gap(p: DraggablePart, at: Vector2) -> void:
	var best := -1
	for i in _gap_slots.size():
		if _gap_piece[i] != null and _gap_piece[i] != p:
			continue
		if best < 0 or at.distance_to(row.centre(_gap_slots[i])) < at.distance_to(row.centre(_gap_slots[best])):
			best = i
	if best < 0:
		return
	var spot := row.centre(_gap_slots[best])
	for b in _blocks:
		if b != p and b.goal_pos == spot:   # an unplaced block aimed here swaps aims with this one
			var t: Node2D = b.target
			b.goal_pos = p.goal_pos
			b.target = p.target
			p.target = t
	p.goal_pos = row.centre(_gap_slots[best])

func pick_up(p: DraggablePart, at: Vector2) -> void:
	if row and p in _blocks:
		var i := _gap_piece.find(p)
		if i >= 0:
			_gap_piece[i] = null
			row.set_piece(_gap_slots[i], null)
	super(p, at)

func drop(at: Vector2) -> void:
	if row and held and held in _blocks:
		_assign_gap(held, at)
	super(at)

func _on_piece_placed(p: DraggablePart) -> void:
	super(p)
	if p == bucket_l:
		_draw_rope()
	if row and p in _blocks:
		for i in _gap_slots.size():
			if p.goal_pos == row.centre(_gap_slots[i]):
				_gap_piece[i] = p
				row.set_piece(_gap_slots[i], p)

## The last block falls on the pot: CLONK, and the pot flies off to Moss.
func _on_row_end(_last: Node2D) -> void:
	Audio.play("block_clonk")
	pot.linear_velocity = LevelBase.fast(v(data["ending"]["push"]))
	pot.angular_velocity = 3.0
	moss.clear_look()

## The pulley: a wheel, a hook on its left rope end and the honey bucket (with the pot
## in it) on the grass under its right end.
func _build_lift(e: Dictionary) -> void:
	var wheel := v(e["wheel"])
	rope = Line2D.new()
	rope.width = 7.0
	rope.default_color = Color("c0493a")
	rope.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(rope)
	hook = sprite("res://art/pulley/hook.svg", 0.5)
	hook.flip_v = true
	hook.position = Vector2(wheel.x - 80.0, e["high_y"] - 60.0)
	add_child(hook)
	bucket_r = sprite("res://art/pulley/bucket.svg", 1.0)
	bucket_r.position = Vector2(wheel.x + 80.0, GROUND_Y - 62.0)
	pulley = Node2D.new()
	pulley.set_script(preload("res://scripts/pulley.gd"))
	pulley.position = wheel
	add_pot(bucket_r.position + POT_IN_BUCKET)
	pot.freeze = true
	add_child(bucket_r)   # in front of the pot: the pot sits inside it
	add_child(pulley)

## The rope: from the left hook up over the wheel and down to the honey bucket.
func _draw_rope() -> void:
	if rope == null:
		return
	if bucket_l and bucket_l.placed:
		hook.position = bucket_l.position + Vector2(0, -60)
	var pts := PackedVector2Array([hook.position + Vector2(0, -26)])
	for i in 9:
		var a := PI + PI * float(i) / 8.0
		pts.append(pulley.position + Vector2(cos(a), sin(a)) * (pulley.RADIUS - 6.0))
	pts.append(bucket_r.position + Vector2(0, -60))
	rope.points = pts

func _physics_process(delta: float) -> void:
	super(delta)
	if bucket_l == null or pulley == null:
		return
	if state == State.RUNNING and bucket_l.placed and not _ball_in and not ball.freeze and ball.linear_velocity.y > 0.0 \
			and absf(ball.position.x - bucket_l.position.x) < 60.0 and ball.position.y > bucket_l.position.y - 70.0 \
			and ball.position.y < bucket_l.position.y + 40.0:
		_ball_in = true
		_catch_ball()
	if _ball_in and ball.freeze:
		ball.position = bucket_l.position + Vector2(0, -24)

## Plop: the ball lands in the hung bucket. Then down it goes.
func _catch_ball() -> void:
	ball.set_deferred("freeze", true)
	Audio.play("pot_clink", -6.0)
	var t := create_tween()
	t.tween_property(bucket_l, "scale", bucket_l.scale * Vector2(1.06, 0.92), 0.08)
	t.tween_property(bucket_l, "scale", bucket_l.scale, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await t.finished
	if state == State.RUNNING:
		_lift_up()

## Creak, squeak: the honey bucket rises as the ball's bucket sinks, then tips the pot out.
func _lift_up() -> void:
	lifted = true
	Audio.play("rope_creak")
	Audio.play("wheel_squeak")
	moss.look_at_global(bucket_r.position)
	_lift = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_lift.tween_method(_lift_step, 0.0, 1.0, LIFT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lift.parallel().tween_callback(pip.do_cheer).set_delay(LIFT_TIME * 0.45)
	await _lift.finished
	if state != State.RUNNING:
		return
	moss.clear_look()
	var tip := create_tween()
	tip.tween_property(bucket_r, "rotation", 0.7, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tip.finished
	if state != State.RUNNING:
		return
	unfreeze(pot)
	pot.linear_velocity = LevelBase.fast(v(data["ending"]["tip"]))
	pot.angular_velocity = 2.0

func _lift_step(t: float) -> void:
	var hy: float = data["ending"]["high_y"]
	var low := GROUND_Y - 62.0
	bucket_l.position.y = lerpf(hy, low, t)
	bucket_r.position.y = lerpf(low, hy, t)
	if pot.freeze:
		pot.position = bucket_r.position + POT_IN_BUCKET
	pulley.turn_to(-(low - hy) * t / pulley.RADIUS)
	_draw_rope()

## A round green hedge on the grass that the ball can't get through.
func _add_hedge(at: Vector2, h: Vector2) -> void:
	var hedge := sprite("res://art/hedge/hedge.svg", h.y / 400.0)
	hedge.position = at + Vector2(0, -210.0 * h.y / 400.0)
	add_child(hedge)
	static_poly(PackedVector2Array([at + Vector2(-h.x / 2, 0), at + Vector2(-h.x / 2 + 20, -h.y + 40),
		at + Vector2(0, -h.y), at + Vector2(h.x / 2 - 20, -h.y + 40), at + Vector2(h.x / 2, 0)]), Color(0, 0, 0, 0))

## The slope of the shelf under `at` (the spring box sits flat on it).
func _shelf_angle_at(at: Vector2) -> float:
	for s in data.get("shelves", []):
		if s[0] <= at.x and at.x <= s[2]:
			return (Vector2(s[2], s[3]) - Vector2(s[0], s[1])).angle()
	return 0.0

func _add_background() -> void:
	var bg := Sprite2D.new()
	bg.name = "Background"
	bg.texture = load("res://art/bg/%s.svg" % data["background"])
	bg.centered = false
	bg.z_index = -10
	add_child(bg)
	move_child(bg, 0)
	if str(data["background"]).begins_with("backdrop"):
		# a shared meadow with no wood in it: the game draws the shelves and posts
		var wood := WoodArt.new()
		wood.ground_y = GROUND_Y
		wood.shelves = _art_shelves
		wood.posts = _art_posts
		wood.pegs = _art_pegs
		wood.rocks = _art_rocks
		add_child(wood)
		move_child(wood, 1)

# ---------- Pip's shot ----------

func _pip_shot_target() -> Vector2:
	if pusher:
		return pusher.to_global(Vector2(-50, -34))
	return ball.position + Vector2(-44, 0) * (1.0 if data["pip"].get("facing_right", true) else -1.0)

func _on_pip_hit() -> Vector2:
	var pd: Dictionary = data["pip"]
	if pulley:
		# the run unfreezes the pot as Pip strikes: it stays in its bucket until it tips out
		(func(): pot.freeze = true).call_deferred()
	if pusher:
		await pusher.push()
	elif pd.has("squash"):
		squash_ball(v(pd["squash"]))
	return v(pd["shot"])

# ---------- the pieces at work ----------

func _on_run_started() -> void:
	super()
	bounced = false
	sailed = false
	pinged = false
	bonked = false
	_knocked = false
	_boings = 0
	for s in _springs:
		if s[0].placed:
			s[0].arm(ball, s[1])
	for b in _bumpers:
		if b[0].placed:
			b[0].arm(ball, b[1])
	flung = false
	for sl in _slings:
		if sl[0].placed:
			sl[0].arm(ball, sl[1])
	piped = false
	_row_started = false
	for p in _pipes:
		if p.placed:
			p.arm(ball)
	for b in _belts:
		if b.placed:
			b.arm(ball)
	for f in _fans:
		if f.placed:
			f.arm(ball)
	gate_opened = false
	_ball_in = false
	lifted = false
	for l in _levers:
		if l.placed:
			l.arm(ball)

func _on_reset() -> void:
	super()
	for s in _springs:
		s[0].disarm()
	for f in _fans:
		f.disarm()
	for b in _bumpers:
		b[0].disarm()
	for sl in _slings:
		sl[0].disarm()
	for p in _pipes:
		p.disarm()
	for b in _belts:
		b.disarm()
	for l in _levers:
		l.disarm()
	_turn_pip(false)

## The ball lands on Pip's tail: he feels it from up on his shelf.
func _on_boing() -> void:
	_boings += 1
	if not bounced:
		pip.do_boing()
	bounced = true
	squash_ball(Vector2(1.25, 0.72))
	# with nothing to catch it, a springboard can bounce the ball a few more times,
	# lower each time, before it rests (a "fallback": [[x, y], ...] top points)
	for s in _springs:
		var fb: Array = s[0].get_meta("fallback", [])
		if pinged or _boings > fb.size():
			continue
		await Delay.on(self, 0.3)
		while state == State.RUNNING and not pinged and ball.linear_velocity.y < 0.0:
			await get_tree().physics_frame
		if state == State.RUNNING and not pinged:
			s[0].arm(ball, v(fb[_boings - 1]))

## The bumper knocks the ball on: the springboard under it has done its job.
func _on_ping() -> void:
	pinged = true
	for s in _springs:
		s[0].disarm()
	squash_ball(Vector2(0.78, 1.2))

## The slingshot flings the ball back over Pip: he turns round to watch it go.
func _on_flung() -> void:
	flung = true
	squash_ball(Vector2(0.75, 1.25))
	await Delay.on(self, 0.35)
	if state == State.RUNNING:
		_turn_pip(true)
		pip.do_cheer()

func _turn_pip(round_: bool) -> void:
	if pip == null or data["pip"].get("facing_right", true):
		return
	if _pip_turn:
		_pip_turn.kill()
	var sx := absf(pip.scale.x) * (-1.0 if round_ else 1.0)
	_pip_turn = create_tween()
	_pip_turn.tween_property(pip, "scale:x", sx, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## The ball bonks off a stopper post and rolls back the other way.
func _on_ball_hit(body: Node) -> void:
	super(body)
	if state == State.RUNNING and body.has_meta("stop") and not bonked:
		bonked = true
		Audio.play("stop_tok")
		squash_ball(Vector2(0.7, 1.2))
		await get_tree().physics_frame
		if state == State.RUNNING:
			ball.linear_velocity = LevelBase.fast(body.get_meta("stop"))

## A "knock" ending with a set "push": when the ball reaches the pot, the pot is
## tipped off its shelf towards Moss with that push (sure every time).
func _medium_process(_delta: float) -> void:
	var ending: Dictionary = data.get("ending", {})
	if gate and not _levers.is_empty():
		gate.show_rope(_levers[0].placed)
	if row and state == State.RUNNING and not _row_started and not ball.freeze \
			and absf(ball.position.y - (row.shelf_y - 44.0)) < 70.0 and ball.position.x + 44.0 >= row.first_face_x() - 3.0:
		_row_started = true
		ball.linear_velocity = LevelBase.fast(Vector2(-140, -40))
		moss.look_at_global(row.centre(row.xs.size() - 1))
		row.topple()
	if state == State.RUNNING and not _knocked and ending.get("kind", "") == "knock" and ending.has("push") \
			and ball_reached(pot, ending.get("reach", 96.0)):
		_knocked = true
		Audio.play("pot_clink")
		pot.linear_velocity = LevelBase.fast(v(ending["push"]))
		pot.angular_velocity = 3.0

## Whoosh: the cart sails the pot along; Pip's hat and Moss's leaf flutter.
func _on_blow() -> void:
	if state != State.RUNNING or cart == null:
		return
	sailed = true
	cart.sail([pip.nodes["Hat"], moss.nodes["Leaf"]])

## Once the fan blows, the ball on the grass is no miss: only the pot on the ground is.
func _is_miss() -> bool:
	if pulley:
		if lifted:
			return pot.position.y > GROUND_Y - 80 and not pot.freeze
		return not _ball_in and ball.position.y > GROUND_Y - 120
	if not _slings.is_empty() and not flung:
		# the ball is meant to roll down to the slingshot: only rolling past it is a miss
		return ball.position.x < 140.0 and not ball.freeze
	if sailed:
		return pot.position.y > GROUND_Y - 80
	if super():
		return true
	# bounced on a springboard but no bumper caught it: resting there is a miss
	var resting := not ball.freeze and ball.get_contact_count() > 0 and ball.linear_velocity.length() < 40.0
	return bounced and not _bumpers.is_empty() and not pinged and resting and _run_time > 2.0

## CLICK, creak: the gate swings up and the pot slides out to Moss. Pip cheers.
func _on_lever() -> void:
	if state != State.RUNNING or gate == null:
		return
	gate_opened = true
	gate.open()
	await Delay.on(self, 0.25)
	if state != State.RUNNING:
		return
	pot.linear_velocity = LevelBase.fast(v(data["ending"]["out"]))
	pot.angular_velocity = 2.0
	pip.do_cheer()

func _reset_props() -> void:
	if gate:
		gate.close()
	if pulley:
		await _reset_lift()
		return
	if cart:
		cart.go_home()
	if row:
		moss.clear_look()
		await row.stand_up()
	await super()

func _reset_lift() -> void:
	if _lift:
		_lift.kill()
	moss.clear_look()
	_ball_in = false
	var hy: float = data["ending"]["high_y"]
	var t := create_tween().set_parallel()
	if bucket_l.placed:
		t.tween_property(bucket_l, "position:y", hy, 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(bucket_r, "position:y", GROUND_Y - 62.0, 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(bucket_r, "rotation", 0.0, 0.3)
	t.tween_method(func(_v: float): _draw_rope(), 0.0, 1.0, 0.9)
	pulley.turn_to(0.0)
	await super._reset_props()
	_draw_rope()
	pot.position = bucket_r.position + POT_IN_BUCKET
	sync_body(pot)

## Made levels are not in the numbered run: a win is a gold star in the dice meadow.
func _record_win() -> void:
	if Game.in_dice:
		Game.mark_dice_won(Game.data_level)

## -1 in the dice meadow: the big button then shows "next" (a new deal), not "again".
func _after_win_level() -> int:
	return -1 if Game.in_dice else level_number

## In the dice meadow the big button after a win deals the next made level.
func press_again() -> void:
	if again_button.visible and not Game.busy and Game.in_dice:
		Audio.play("ui_tap")
		Game.goto_dice_level(Game.deal(), again_button.position)
	else:
		super()

# ---------- automated check ----------
# godot --headless --path game -- --autotest=data:<file>:solve   every needed piece in: it wins
# godot --headless --path game -- --autotest=data:<file>:missN   needed piece N left out: no win

func _autotest(mode: String, checks: Array) -> void:
	var what := mode.get_slice(":", 2)
	if what == "probe":
		await _probe(checks)
		return
	if what == "shot":   # just stay open (for the dice meadow's pictures)
		await wait(60.0)
		return
	await wait(0.5)
	var leave_out := -1
	if what.begins_with("miss"):
		leave_out = int(what.substr(4))
	for i in needed.size():
		if i != leave_out:
			test_drop(needed[i], needed[i].goal_pos + Vector2(-30, 40), needed[i].right_facing)
			await wait(0.3)
	start_run()
	await wait(1.4)
	checks.append(["Pip's shot sends the ball off", ball.position.distance_to(v(data["ball"])) > 20.0])
	var t := await wait_for_run(run_limit + 4.0)
	var won := state == State.WON
	if leave_out < 0:
		checks.append(["with every piece in, it wins (%.1f s)" % t, won])
	else:
		checks.append(["without piece %d it does not win" % leave_out, not won])
		await wait(3.6)
		checks.append(["the ball and pot glide back by themselves", state == State.EDIT
			and ball.position.distance_to(v(data["ball"])) < 2.0])

## data:<file>:probe - no pieces in: Pip's shot, and the ball's path printed every
## physics step ("PATH x y"), for the level maker to place pieces where the ball goes.
func _probe(checks: Array) -> void:
	await wait(0.3)
	for i in data.get("probe_with", []):   # pieces already settled earlier in the chain
		test_drop(needed[i], needed[i].goal_pos, needed[i].right_facing)
		await wait(0.3)
	start_run()
	while ball.freeze:
		await get_tree().physics_frame
	pot.set_deferred("freeze", true)   # the pot may have no shelf yet: keep it out of the way
	var t := 0.0
	while t < 9.0 and state == State.RUNNING:
		print("PATH %.1f %.1f" % [ball.position.x, ball.position.y])
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
	checks.append(["probe ran", true])
