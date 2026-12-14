class_name CharacterRig
extends Node2D
## A character built from separate SVG parts (game/art/rigs/<slug>/, made by _tools/art/build.py)
## hung on a Node2D tree with real pivots, animated by three AnimationPlayers that run side by side:
##   breath - a slow loop that never stops
##   blink  - quick blinks at random times
##   action - idle moves and reactions, blended into each other so nothing snaps back to a pose
## Eyes (and the neck) follow `look`, which idle moves animate and the level can override.

## Scale of the whole character in the level.
@export var size := 1.0
## Mirrored left to right (set before adding to the tree).
@export var flip := false

var slug := ""
var origin := Vector2.ZERO        # the feet: this node's position in the drawing
var crop: Dictionary = {}         # part -> top-left of its cropped SVG in the drawing
var nodes := {}                   # part name -> Node2D
var idle_moves: Array[String] = []
var eye_range := Vector2(8, 7)    # how far the pupils travel
var neck_turn := 0.07             # how far the head turns with the eyes

## Face states (animated with discrete tracks ".:mouth" and ".:eyes"):
##   mouth: "smile", "open", "gulp", "wince" (one sprite each under the Mouth node)
##   eyes:  "open", "half" (sleepy lids), "happy" (closed ^^), "wide" (surprised)
var mouth := "smile":
	set(v):
		mouth = v
		_apply_face()
var eyes := "open":
	set(v):
		eyes = v
		_apply_face()
## 0 = lids at their rest for `eyes`, 1 = shut. The blink player animates it.
var blink_amount := 0.0:
	set(v):
		blink_amount = v
		_apply_lids()
var lid_open := 0.25              # lid scale when eyes are "open"
var lid_half := 1.0               # ... when "half"
var lid_shut := 2.1               # ... when shut

## Where the eyes look, -1..1 each way. Animated by idle moves.
var look := Vector2.ZERO
var _look_override: Variant = null
var _eye := Vector2.ZERO
var _pupil_rest := Vector2.ZERO

var breath: AnimationPlayer
var blink: AnimationPlayer
var action: AnimationPlayer
var _rest := {}                   # track path -> rest value
var _idle_on := true
var _last_move := ""
var _token := 0

# ---------- building (subclasses call these from _build) ----------

func _build() -> void:
	pass

func _ready() -> void:
	scale = Vector2(-size if flip else size, size)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var rig := Node2D.new()
	rig.name = "Rig"
	add_child(rig)
	nodes["Rig"] = rig
	rig.set_meta("pivot", origin)
	_build()
	_apply_face()
	if nodes.has("Pupils"):
		_pupil_rest = nodes["Pupils"].position
	breath = _player("Breath")
	blink = _player("Blink")
	action = _player("Action")
	_build_animations()
	for p in [breath, blink, action]:
		_add_reset(p)
	action.animation_finished.connect(_on_action_finished)
	_apply_face()
	if breath.has_animation("breathe"):
		breath.play("breathe")
		breath.seek(randf() * 2.0, true)
	_schedule_blink()
	_next_idle()

## Adds a part. `parent` is another part's name, "" for the rig (moves with reactions)
## or "@root" for nodes that stay put (the shadow). `pivot` is in drawing coordinates.
func add_part(part: String, parent: String, pivot: Vector2, art := "") -> Node2D:
	var n := Node2D.new()
	n.name = part
	var parent_node: Node2D = self if parent == "@root" else nodes[parent if parent != "" else "Rig"]
	var parent_pivot: Vector2 = origin if parent in ["", "@root"] else parent_node.get_meta("pivot")
	n.position = pivot - parent_pivot
	n.set_meta("pivot", pivot)
	parent_node.add_child(n)
	nodes[part] = n
	if art != "":
		var s := Sprite2D.new()
		s.texture = load("res://art/rigs/%s/%s.svg" % [slug, art])
		s.centered = false
		s.position = crop[art] - pivot
		n.add_child(s)
	return n

## A node holding one sprite per state (e.g. mouth shapes); only one shows at a time.
func add_states(part: String, parent: String, pivot: Vector2, states: Dictionary) -> Node2D:
	var n := add_part(part, parent, pivot)
	for state: String in states:
		var s := Sprite2D.new()
		s.name = state
		s.texture = load("res://art/rigs/%s/%s.svg" % [slug, states[state]])
		s.centered = false
		s.position = crop[states[state]] - pivot
		n.add_child(s)
	return n

func _apply_face() -> void:
	if not is_inside_tree() or nodes.is_empty():
		return
	if nodes.has("Mouth"):
		for c in nodes["Mouth"].get_children():
			c.visible = c.name == mouth
	var shut_eyes := eyes == "happy" or eyes == "wide"
	for part in ["Pupils", "LidL", "LidR"]:
		if nodes.has(part):
			nodes[part].visible = not shut_eyes
	if nodes.has("EyesHappy"):
		nodes["EyesHappy"].visible = eyes == "happy"
	if nodes.has("EyesWide"):
		nodes["EyesWide"].visible = eyes == "wide"
	_apply_lids()

func _apply_lids() -> void:
	if nodes.is_empty():
		return
	var rest := lid_half if eyes == "half" else lid_open
	var k := lerpf(rest, lid_shut, clampf(blink_amount, 0.0, 1.0))
	for part in ["LidL", "LidR"]:
		if nodes.has(part):
			nodes[part].scale = Vector2(1, k)

func _player(player_name: String) -> AnimationPlayer:
	var p := AnimationPlayer.new()
	p.name = player_name + "Player"
	add_child(p)
	p.root_node = p.get_path_to(self)
	p.add_animation_library("", AnimationLibrary.new())
	return p

func _build_animations() -> void:
	pass

func _track_path(key: String) -> NodePath:
	var bits := key.split(":")
	var node_path := "." if bits[0] == "." else str(get_path_to(nodes[bits[0]]))
	return NodePath(node_path + ":" + bits[1])

func _rest_value(key: String) -> Variant:
	if not _rest.has(key):
		var bits := key.split(":")
		var n: Node = self if bits[0] == "." else nodes[bits[0]]
		_rest[key] = n.get_indexed(NodePath(bits[1]))
	return _rest[key]

## Makes an animation from {"Part:property": [[time, value], ...]}.
## Each track starts at the rest pose, and ends there too unless `back_to_rest` is false,
## so moves blend into each other. Keys ease in and out.
## The special key "sfx": [[time, "sound_id"], ...] plays sounds in step with the move
## (a method track calling _sfx(); the ids are in scripts/audio.gd).
func anim(player: AnimationPlayer, anim_name: String, length: float, keys: Dictionary, loop := false, back_to_rest := true) -> void:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for key: String in keys:
		if key == "sfx":
			var mt := a.add_track(Animation.TYPE_METHOD)
			a.track_set_path(mt, NodePath("."))
			for k in keys[key]:
				a.track_insert_key(mt, k[0], {"method": &"_sfx", "args": [k[1]]})
			continue
		var rest: Variant = _rest_value(key)
		var t := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(t, _track_path(key))
		var prop := key.get_slice(":", 1)
		var discrete := prop in ["visible", "emitting", "z_index", "mouth", "eyes"]
		a.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE if discrete else Animation.UPDATE_CONTINUOUS)
		var ease := 1.0 if discrete else -1.8
		var list: Array = keys[key]
		if list[0][0] > 0.0:
			a.track_insert_key(t, 0.0, rest, ease)
		for k in list:
			a.track_insert_key(t, k[0], k[1], ease)
		if back_to_rest and list[-1][0] < length:
			a.track_insert_key(t, length, rest, ease)
	player.get_animation_library("").add_animation(anim_name, a)

## RESET holds the rest value of every track the player animates, so blending
## (deterministic mode) always has a pose to fall back to.
func _add_reset(player: AnimationPlayer) -> void:
	var paths := {}
	var lib := player.get_animation_library("")
	for n in lib.get_animation_list():
		var a := lib.get_animation(n)
		for i in a.get_track_count():
			paths[str(a.track_get_path(i))] = true
	if paths.is_empty():
		return
	var reset := Animation.new()
	reset.length = 0.01
	for key: String in _rest:
		var path := str(_track_path(key))
		if paths.has(path):
			var t := reset.add_track(Animation.TYPE_VALUE)
			reset.track_set_path(t, NodePath(path))
			if key.get_slice(":", 1) in ["visible", "emitting", "z_index", "mouth", "eyes"]:
				reset.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE)
			reset.track_insert_key(t, 0.0, _rest[key])
	lib.add_animation("RESET", reset)

# ---------- life ----------

func _process(delta: float) -> void:
	var target: Vector2 = look if _look_override == null else _look_override
	_eye = _eye.lerp(target, 1.0 - exp(-9.0 * delta))
	if nodes.has("Pupils"):
		nodes["Pupils"].position = _pupil_rest + _eye * eye_range
	if nodes.has("Neck"):
		nodes["Neck"].rotation = _eye.x * neck_turn

func _schedule_blink() -> void:
	if not blink.has_animation("blink"):
		return
	await Delay.on(self, randf_range(2.0, 5.0))
	blink.play("blink")
	if randf() < 0.25:  # sometimes a double blink
		await blink.animation_finished
		blink.play("blink")
	_schedule_blink()

func _next_idle() -> void:
	if not _idle_on or idle_moves.is_empty():
		return
	var choices := idle_moves.filter(func(m): return m != _last_move)
	var move: String = choices.pick_random()
	_last_move = move
	action.play(move, 0.35)

func _on_action_finished(anim_name: StringName) -> void:
	if _idle_on and String(anim_name) in idle_moves:
		var token := _token
		await Delay.on(self, randf_range(0.5, 1.5))
		if token == _token and _idle_on and not action.is_playing():
			_next_idle()

## Called by the "sfx" tracks of the animations.
func _sfx(id: String) -> void:
	Audio.play(id)

## The sound ids an animation plays (for the audio check).
func sounds_of(anim_name: String) -> Array[String]:
	var out: Array[String] = []
	var a := action.get_animation(anim_name)
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_METHOD:
			for k in a.track_get_key_count(t):
				out.append(String(a.method_track_get_params(t, k)[0]))
	return out

## Plays a reaction, interrupting idle moves with a short blend.
func react(anim_name: String, resume_idle := false) -> void:
	_idle_on = false
	_token += 1
	action.play(anim_name, 0.15)
	if resume_idle:
		var token := _token
		await action.animation_finished
		if token == _token:
			resume()

func resume() -> void:
	_token += 1
	_idle_on = true
	_last_move = ""
	_next_idle()

## Eyes (and neck) follow a point in the world until clear_look().
func look_at_global(p: Vector2) -> void:
	var eyes := to_global(nodes["Pupils"].get_meta("pivot") - origin) if nodes.has("Pupils") else global_position
	var d := p - eyes
	if flip:
		d.x = -d.x
	_look_override = d.normalized() * clampf(d.length() / 300.0, 0.0, 1.0)

func clear_look() -> void:
	_look_override = null
