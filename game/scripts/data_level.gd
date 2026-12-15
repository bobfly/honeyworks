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
##   pieces      [{kind, tray, goal, ...}]   kinds: plank, springboard (apex), fan
##   ending      {kind: "knock"} (the ball hits the pot) or
##               {kind: "cart", start, end, paws} (a fan sails the pot to Moss)

const DATA_DIR := "res://levels/data/"
const PIECE_SCENES := {
	"plank": preload("res://parts/plank.tscn"),
	"springboard": preload("res://parts/pip-tail-spring.tscn"),
	"fan": preload("res://parts/paddle-fan.tscn"),
}

var data: Dictionary
var pusher: Node2D
var cart: LeafBoat
## Each springboard with the top point it throws the ball to: [piece, apex].
var _springs: Array = []
var _fans: Array[DraggablePart] = []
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
	var c: Array = data["catch"]
	add_catch_area(Vector2(c[0], c[1]), Vector2(c[2], c[3]))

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
	for s in _springs:
		if s[0].placed:
			s[0].arm(ball, s[1])
	for f in _fans:
		if f.placed:
			f.arm(ball)

func _on_reset() -> void:
	super()
	for s in _springs:
		s[0].disarm()
	for f in _fans:
		f.disarm()

## The ball lands on Pip's tail: he feels it from up on his shelf.
func _on_boing() -> void:
	bounced = true
	squash_ball(Vector2(1.25, 0.72))
	pip.do_boing()

## Whoosh: the cart sails the pot along; Pip's hat and Moss's leaf flutter.
func _on_blow() -> void:
	if state != State.RUNNING or cart == null:
		return
	sailed = true
	cart.sail([pip.nodes["Hat"], moss.nodes["Leaf"]])

## Once the fan blows, the ball on the grass is no miss: only the pot on the ground is.
func _is_miss() -> bool:
	if sailed:
		return pot.position.y > GROUND_Y - 80
	return super()

func _reset_props() -> void:
	if cart:
		cart.go_home()
	await super()

## Generated levels are not in the numbered run of levels (yet).
func _record_win() -> void:
	pass

func _after_win_level() -> int:
	return level_number

# ---------- automated check ----------
# godot --headless --path game -- --autotest=data:<file>:solve   every needed piece in: it wins
# godot --headless --path game -- --autotest=data:<file>:missN   needed piece N left out: no win

func _autotest(mode: String, checks: Array) -> void:
	var what := mode.get_slice(":", 2)
	await wait(0.5)
	var leave_out := -1
	if what.begins_with("miss"):
		leave_out = int(what.substr(4))
	for i in needed.size():
		if i != leave_out:
			test_drop(needed[i], needed[i].goal_pos + Vector2(-30, 40), needed[i].right_facing)
			await wait(0.3)
	start_run()
	await wait(1.6)
	checks.append(["Pip's shot sends the ball off", not ball.freeze and ball.position.distance_to(v(data["ball"])) > 20.0])
	var t := await wait_for_run(run_limit + 4.0)
	var won := state == State.WON
	if leave_out < 0:
		checks.append(["with every piece in, it wins (%.1f s)" % t, won])
	else:
		checks.append(["without piece %d it does not win" % leave_out, not won])
		await wait(3.6)
		checks.append(["the ball and pot glide back by themselves", state == State.EDIT
			and ball.position.distance_to(v(data["ball"])) < 2.0])
