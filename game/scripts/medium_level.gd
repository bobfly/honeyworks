extends LevelBase
class_name MediumLevel
## Shared by the medium levels (21 to 40): the help comes away a bit at a time. The tray
## can hold a spare piece that isn't needed, a piece can fit more than one spot (only
## one works: the run shows why), and some pieces must be tapped to face the right way.
## Go lights up once as many pieces are in as the machine needs. No hint hand: a quiet
## sparkle after a while, and the hint button, show the next thing to fix.

const HINT_SPARKLE_AFTER := 20.0
const SNAP := 170.0

## The pieces that make the machine work, in the order the hint shows them.
var needed: Array[DraggablePart] = []
var hint_sparkle: Sprite2D
var _since_progress := 0.0
var _sparkle_tween: Tween

## A piece for the tray; `need` false makes it a spare.
func piece(scene: PackedScene, tray: Vector2, goal: Vector2, need := true) -> DraggablePart:
	var p := add_piece(scene, tray, goal, SNAP, false)
	if need:
		needed.append(p)
	pieces_needed = needed.size()
	return p

## Puts the pieces in the level and their sparkles on top (call after Pip, Moss,
## the ball and the pot are in).
func add_pieces() -> void:
	# No continuous collision for the ball in the medium levels: switching it back on
	# after a frozen start (LevelBase.unfreeze) sometimes shoved the ball down through a
	# long sloping shelf (seen in levels 23 and 29; level 17 met it first). Nothing here
	# is fast or thin enough to need it.
	if ball:
		ball.continuous_cd = RigidBody2D.CCD_MODE_DISABLED
	for p in pieces:
		add_child(p)
	for p in pieces:
		p.add_sparkles_to(self)
	hint_sparkle = sprite("res://art/sparkle.svg", 1.6)
	hint_sparkle.modulate = Color(1, 1, 1, 0)
	add_child(hint_sparkle)

func _on_piece_placed(_piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()

func _on_piece_turned(_piece: DraggablePart) -> void:
	_since_progress = 0.0
	_stop_sparkle()

func _on_run_started() -> void:
	_stop_sparkle()

func _on_reset() -> void:
	_since_progress = 0.0

## Every needed piece on its own spot, facing the right way (spares don't count).
func all_right() -> bool:
	return needed.all(func(p: DraggablePart): return p.placed_right())

## The hint button: with everything right, nudge Go; otherwise show the next thing.
func _on_hint_pressed() -> void:
	if all_right():
		Audio.play("hint_twinkle")
		go_button.wiggle()
	else:
		_blink_sparkle()

func _level_process(delta: float) -> void:
	_medium_process(delta)
	if state != State.EDIT or held != null or all_right():
		return
	_since_progress += delta
	if _since_progress >= HINT_SPARKLE_AFTER:
		_since_progress = 0.0
		_blink_sparkle()

## For the levels' own per-frame work.
func _medium_process(_delta: float) -> void:
	pass

## The next needed piece that isn't right yet: where it goes, or (in place but facing
## the wrong way) its turn badge.
func hint_piece() -> DraggablePart:
	for p in needed:
		if not p.placed_right():
			return p
	return null

## Where the hint sparkle blinks next (INF: nothing to show).
func hint_spot() -> Vector2:
	var p := hint_piece()
	if p == null:
		return Vector2.INF
	if p.placed and p.spot == p.goal_pos and p.turnable:
		p.turn_badge.call("spin")
		return p.global_position + p.turn_badge_at()
	return p.goal_pos

func _blink_sparkle() -> void:
	var at := hint_spot()
	if at == Vector2.INF:
		return
	_stop_sparkle()
	hint_sparkle.position = at
	hint_sparkle.scale = Vector2.ONE * 0.5
	hint_sparkle.rotation = 0.0
	Audio.play("hint_twinkle")
	var t := create_tween().set_parallel()
	_sparkle_tween = t
	t.tween_property(hint_sparkle, "modulate:a", 0.7, 0.5).set_trans(Tween.TRANS_SINE)
	t.tween_property(hint_sparkle, "scale", Vector2.ONE * 0.8, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(hint_sparkle, "rotation", 0.6, 1.4)
	t.chain().tween_property(hint_sparkle, "modulate:a", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(hint_sparkle, "scale", Vector2.ONE * 0.6, 0.9)

func _stop_sparkle() -> void:
	if _sparkle_tween:
		_sparkle_tween.kill()
		_sparkle_tween = null
	if hint_sparkle:
		hint_sparkle.modulate.a = 0.0

func soak_pieces() -> Array:
	return needed.map(func(p: DraggablePart): return [p, p.goal_pos, p.right_facing])

# ---------- shared checks ----------

## The quiet sparkle comes by itself and points at the first piece's spot.
func check_quiet_sparkle(checks: Array) -> void:
	checks.append(["no hint at the start", hint_sparkle.modulate.a == 0.0])
	_since_progress = HINT_SPARKLE_AFTER - 0.2
	await wait(0.6)
	checks.append(["quiet sparkle blinks at the first spot", hint_sparkle.modulate.a > 0.2
		and hint_sparkle.position == hint_spot()])

## Every needed piece on its spot (dropped a little off, so it has to snap), facing right.
func place_all_right(off := Vector2(-40, 50)) -> void:
	for p in needed:
		test_drop(p, p.goal_pos + off, p.right_facing)
		await wait(0.3)

## Runs the machine as it stands; true if it was won.
func run_it(limit := 20.0) -> bool:
	start_run()
	await wait_for_run(limit)
	return state == State.WON

## After a miss: everything glides back by itself and the building can go on.
func check_reset(checks: Array) -> void:
	await wait(4.0)
	checks.append(["after the miss, the ball and pot are back", state == State.EDIT
		and ball.position.distance_to(ball_start) < 2.0 and pot.position.distance_to(pot_start) < 2.0])
