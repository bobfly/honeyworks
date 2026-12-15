extends Node2D
## The level picker (scenes/levels.tscn, screens/levels.md): Continue on the title
## opens it. Every level is a picture card in a 5 x 3 grid; won levels wear a gold
## star, levels not reached yet are grey with a padlock, and the one to play next is
## already picked (thick green frame, pulsing, a green arrow bouncing over it). Tap a
## card to play it. The green back arrow (or the back gesture) goes to the title.

const COLS := 5
const STEP := Vector2(330, 262)
const FIRST := Vector2(300, 352)

var cards: Array[Node2D] = []
var back_button: Node2D
var arrow: Node2D

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var bg := Sprite2D.new()
	bg.texture = preload("res://art/bg/title.svg")
	bg.centered = false
	bg.z_index = -10
	add_child(bg)
	var pick := Game.continue_level()
	for i in Game.LEVELS.size():
		var n := i + 1
		var card := Node2D.new()
		card.set_script(preload("res://scripts/level_card.gd"))
		card.number = n
		card.thumb = load("res://art/ui/thumbs/level-%02d.png" % n)
		card.won = Game.is_won(n)
		card.locked = n > Game.unlocked
		card.position = FIRST + Vector2(i % COLS, i / COLS) * STEP
		add_child(card)
		card.picked = n == pick
		cards.append(card)
	back_button = Node2D.new()
	back_button.set_script(preload("res://scripts/round_button.gd"))
	back_button.radius = 66.0
	back_button.icon = "back"
	back_button.tone = "green"
	back_button.position = Vector2(110, 110)
	add_child(back_button)
	# the green arrow bouncing over the picked card
	arrow = Node2D.new()
	arrow.set_script(preload("res://scripts/round_button.gd"))
	arrow.radius = 44.0
	arrow.icon = "next"
	arrow.tone = "green"
	arrow.rotation = PI / 2.0
	add_child(arrow)
	var top := cards[pick - 1].position + Vector2(0, -168)
	arrow.position = top
	var bob := create_tween().set_loops()
	bob.tween_property(arrow, "position:y", top.y + 18, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(arrow, "position:y", top.y, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _unhandled_input(event: InputEvent) -> void:
	if Game.busy:
		return
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		return
	var p := get_global_mouse_position()
	if back_button.hit(p):
		go_back()
		return
	for card in cards:
		if card.hit(p):
			press_card(card.number)
			return

# ---------- actions (also used by the autotests) ----------

func press_card(n: int) -> void:
	var card: Node2D = cards[n - 1]
	if card.locked:
		card.wiggle()
		Audio.play("ui_denied")
		return
	card.press()
	Audio.play("ui_go")
	Game.goto_level(n, card.position)

## The back arrow and the back gesture: to the title.
func go_back() -> void:
	back_button.wiggle()
	Audio.play("ui_tap")
	Game.goto_title(back_button.position)
