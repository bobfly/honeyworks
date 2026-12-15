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
##               slingshot (apex: it flings the ball back over Pip)
##   stops       [{rect: [x, y, w, h], back: [vx, vy]}]  stopper posts the ball bonks back off
##   walls       [[x, y, w, h], ...]   short posts on a shelf end the ball rolls back off
##   hedges      [{at: [x, y], size: [w, h]}]           bushes on the grass
##   ending      {kind: "knock"} (the ball hits the pot), with "push": [vx, vy] the pot is
##               tipped to Moss by that push when the ball reaches it, or
##               {kind: "cart", start, end, paws} (a fan sails the pot to Moss)

const DATA_DIR := "res://levels/data/"
const PIECE_SCENES := {
	"plank": preload("res://parts/plank.tscn"),
	"springboard": preload("res://parts/pip-tail-spring.tscn"),
	"fan": preload("res://parts/paddle-fan.tscn"),
	"bumper": preload("res://parts/honey-bumper.tscn"),
	"slingshot": preload("res://parts/slingshot.tscn"),
}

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
		if d.has("angle"):
			p.goal_rot = deg_to_rad(d["angle"])
		if d.has("fallback"):
			p.set_meta("fallback", d["fallback"])

	add_pip(v(pd["at"]), pd.get("facing_right", true))
	add_moss(v(data["moss"]))
	add_ball(v(data["ball"]))
	var ending: Dictionary = data.get("ending", {"kind": "knock"})
	if ending["kind"] == "cart":
		add_pot(v(ending["start"]) + LeafBoat.POT_ON_BOAT)
		cart = LeafBoat.new()
		cart.setup(self, v(ending["start"]), v(ending["end"]), v(ending["paws"]))
		add_child(cart)
	else:
		add_pot(v(data["pot"]))
	add_pieces()
	for p in pieces:
		p.target.rotation = p.goal_rot
	var c: Array = data["catch"]
	add_catch_area(Vector2(c[0], c[1]), Vector2(c[2], c[3]))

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
	for f in _fans:
		if f.placed:
			f.arm(ball)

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

func _reset_props() -> void:
	if cart:
		cart.go_home()
	await super()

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
