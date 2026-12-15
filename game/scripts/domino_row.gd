extends RefCounted
class_name DominoRow
## A row of tall wooden blocks standing on a flat shelf (parts/block.md). Some stand
## there from the start (pictures only); the empty slots take placed Block pieces.
## topple() knocks them over one by one, to the right, on a scripted lean: always the
## same, so a full row always reaches the end. It stops at an empty slot (the block
## before it falls flat on the shelf). Used by levels 08, 10, 12, 13 and 14.

signal reached_end(last: Node2D)
signal stopped(at_slot: int)

const HEIGHT := 156.0
const WIDTH := 40.0
## How far a block leans when it rests on the next one: its top touches the next
## block's left face.
var lean := 0.0
var level: LevelBase
var shelf_y := 0.0
var xs: Array[float] = []
## slot -> the node standing there (a fixed picture, a placed piece, or null)
var blocks: Array = []
var fixed: Array = []          # the fixed pictures, by slot (null for open slots)
var open_slots: Array[int] = []
var last_lean := 0.0           # the final block's lean (it falls onto something)
## When set: the x of the pot's left side. The last block's top corner hits it mid-fall
## (reached_end fires right then, so the level can push the pot away), and the block
## falls on down flat where the pot was, like a real domino.
var push_x := NAN
var _tips: Array[float] = []
var _tween: Tween
var running := false

func _init(lvl: LevelBase, y: float, slot_xs: Array, gaps: Array, last_tip := deg_to_rad(80.0)) -> void:
	level = lvl
	shelf_y = y
	for x in slot_xs:
		xs.append(float(x))
	open_slots.assign(gaps)
	last_lean = last_tip
	var spacing := xs[1] - xs[0]
	lean = asin(clampf((spacing - WIDTH) / HEIGHT, 0.0, 1.0))
	var colours := ["red", "yellow", "green"]
	for i in xs.size():
		_tips.append(0.0)
		if i in open_slots:
			fixed.append(null)
			blocks.append(null)
			continue
		var s := level.sprite("res://art/block/%s.svg" % colours[i % 3], 1.0)
		s.position = centre(i)
		level.add_child(s)
		fixed.append(s)
		blocks.append(s)

## Where a block stands in slot i.
func centre(i: int) -> Vector2:
	return Vector2(xs[i], shelf_y - HEIGHT / 2.0)

func first_face_x() -> float:
	return xs[0] - WIDTH / 2.0

## A placed piece goes into (or out of) an open slot.
func set_piece(slot: int, piece: Node2D) -> void:
	blocks[slot] = piece

func full() -> bool:
	return not blocks.has(null)

## Block i, tipped by angle a about its bottom-right corner.
func _apply(i: int, a: float, hop := 0.0) -> void:
	var b: Node2D = blocks[i]
	if b == null:
		return
	_tips[i] = a
	var pivot := Vector2(xs[i] + WIDTH / 2.0, shelf_y)
	b.position = pivot + Vector2(-WIDTH / 2.0, -HEIGHT / 2.0).rotated(a) + Vector2(0, -hop)
	b.rotation = a

## Knocks the row over from the first block. Each fall takes a little less time.
func topple() -> void:
	running = true
	var dur := 0.34
	for i in xs.size():
		if not running or blocks[i] == null:
			return
		var last := i == xs.size() - 1
		var next_there := not last and blocks[i + 1] != null
		var to := lean if next_there else (last_lean if last else PI / 2.0)
		if last and not is_nan(push_x):
			to = contact_tip()
		_tween = level.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_tween.tween_method(func(v: float): _apply(i, v), 0.0, to, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await _tween.finished
		if not running:
			return
		if last:
			reached_end.emit(blocks[i])
			if not is_nan(push_x):
				# the pot is on its way: the block keeps falling, flat onto the shelf
				_tween = level.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
				_tween.tween_method(func(v: float): _apply(i, v), to, PI / 2.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				_tween.tween_method(func(v: float): _apply(i, PI / 2.0 - sin(v * PI) * 0.06), 0.0, 1.0, 0.18)
				await _tween.finished
				if running:
					Audio.play("block_tok_0", -4.0)
			return
		_tok(i)
		if not next_there:
			stopped.emit(i + 1)
			running = false
			return
		dur = maxf(0.13, dur * 0.85)

## The last block's tip where its top corner meets push_x.
func contact_tip() -> float:
	var pivot_x := xs[xs.size() - 1] + WIDTH / 2.0
	return asin(clampf((push_x - pivot_x) / HEIGHT, 0.0, 1.0))

## The fallen blocks stand back up one by one, each with a little hop.
func stand_up() -> void:
	running = false
	if _tween:
		_tween.kill()
	var t := level.create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var k := 0
	for i in xs.size():
		if blocks[i] == null or _tips[i] == 0.0:
			continue
		var from := _tips[i]
		t.tween_method(func(v: float): _apply(i, from * (1.0 - v), sin(v * PI) * 26.0), 0.0, 1.0, 0.35) \
			.set_delay(0.09 * k).set_trans(Tween.TRANS_SINE)
		k += 1
	if k > 0:
		await t.finished
	else:
		t.kill()

## Each block's tok is a little higher than the one before.
static func _tok(i: int) -> void:
	match mini(i, 5):
		0: Audio.play("block_tok_0")
		1: Audio.play("block_tok_1")
		2: Audio.play("block_tok_2")
		3: Audio.play("block_tok_3")
		4: Audio.play("block_tok_4")
		_: Audio.play("block_tok_5")
