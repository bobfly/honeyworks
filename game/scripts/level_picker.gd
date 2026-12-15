extends Node2D
## The level picker (scenes/levels.tscn, screens/levels.md): Continue on the title
## opens it. Every level is a picture card in a grid five wide (3 rows for 15 levels,
## 4 smaller rows for 20, meadows of 20 past that); won levels wear a gold
## star, levels not reached yet are grey with a padlock, and the one to play next is
## already picked (thick green frame, pulsing, a green arrow bouncing over it). Tap a
## card to play it. The green back arrow (or the back gesture) goes to the title.

const COLS := 5
const STEP := Vector2(330, 262)
const FIRST := Vector2(300, 352)
## Four rows: cards at 80 %, closer together.
const STEP_4 := Vector2(300, 212)
const FIRST_4 := Vector2(360, 300)
const SCALE_4 := 0.8
## Past 20 levels the cards come in meadows of 20 (beginner, medium, hard) side by
## side; the arrows at the screen's edges or a swipe slide to the next one. A row of
## coloured dots at the top shows which meadow this is.
const PER_PAGE := 20
const PAGE_W := 1920.0
const PAGE_TONES := ["green", "orange", "purple"]
const PAGE_COLORS := [Color("6dbb4a"), Color("f2a23a"), Color("9a6fd6")]

var cards: Array[Node2D] = []
var back_button: Node2D
var arrow: Node2D
var strip: Node2D
var page := 0
var pages := 1
var prev_button: Node2D
var next_button: Node2D
var dots: Array[Node2D] = []
var _swipe_from := Vector2.INF
var _slide: Tween

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var bg := Sprite2D.new()
	bg.texture = preload("res://art/bg/title.svg")
	bg.centered = false
	bg.z_index = -10
	add_child(bg)
	strip = Node2D.new()
	add_child(strip)
	var pick := Game.continue_level()
	var four := Game.LEVELS.size() > COLS * 3
	var first := FIRST_4 if four else FIRST
	var step := STEP_4 if four else STEP
	var k := SCALE_4 if four else 1.0
	pages = ceili(Game.LEVELS.size() / float(PER_PAGE))
	for i in Game.LEVELS.size():
		var n := i + 1
		var at := i % PER_PAGE
		var card := Node2D.new()
		card.set_script(preload("res://scripts/level_card.gd"))
		card.number = n
		card.thumb = load("res://art/ui/thumbs/level-%02d.png" % n)
		card.won = Game.is_won(n)
		card.locked = n > Game.unlocked
		card.position = first + Vector2(at % COLS, at / COLS) * step + Vector2(PAGE_W * (i / PER_PAGE), 0)
		card.base_scale = k
		card.scale = Vector2.ONE * k
		strip.add_child(card)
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
	strip.add_child(arrow)
	var top := cards[pick - 1].position + Vector2(0, -168 * k)
	arrow.position = top
	var bob := create_tween().set_loops()
	bob.tween_property(arrow, "position:y", top.y + 18, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(arrow, "position:y", top.y, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if pages > 1:
		_build_pages()
		show_page((pick - 1) / PER_PAGE, false)

## Big arrows at the left and right edges, and a dot for each meadow at the top.
func _build_pages() -> void:
	for side in [-1, 1]:
		var b := Node2D.new()
		b.set_script(preload("res://scripts/round_button.gd"))
		b.radius = 70.0
		b.icon = "next"
		b.position = Vector2(960 + side * 870, 600)
		b.flip_icon = side < 0
		add_child(b)
		if side < 0:
			prev_button = b
		else:
			next_button = b
	for i in pages:
		var d := Node2D.new()
		d.set_script(preload("res://scripts/page_dot.gd"))
		d.color = PAGE_COLORS[i % PAGE_COLORS.size()]
		d.position = Vector2(960 + (i - (pages - 1) / 2.0) * 90.0, 70)
		add_child(d)
		dots.append(d)

## Slides to meadow `n` (0 beginner, 1 medium, 2 hard).
func show_page(n: int, animate := true) -> void:
	n = clampi(n, 0, pages - 1)
	page = n
	if _slide:
		_slide.kill()
	var x := -PAGE_W * n
	if animate:
		_slide = create_tween()
		_slide.tween_property(strip, "position:x", x, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		strip.position.x = x
	if prev_button:
		prev_button.visible = n > 0
		next_button.visible = n < pages - 1
		prev_button.tone = PAGE_TONES[(n - 1) % PAGE_TONES.size()] if n > 0 else "green"
		next_button.tone = PAGE_TONES[(n + 1) % PAGE_TONES.size()] if n < pages - 1 else "green"
		for i in dots.size():
			dots[i].current = i == n

func _unhandled_input(event: InputEvent) -> void:
	if Game.busy:
		return
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var p := get_global_mouse_position()
	if not event.pressed:
		# a swipe sideways slides to the next or previous meadow
		if pages > 1 and _swipe_from != Vector2.INF and absf(p.x - _swipe_from.x) > 140.0 \
				and absf(p.x - _swipe_from.x) > absf(p.y - _swipe_from.y):
			turn_page(-1 if p.x > _swipe_from.x else 1)
		_swipe_from = Vector2.INF
		return
	_swipe_from = p
	if back_button.hit(p):
		go_back()
		return
	if prev_button and prev_button.hit(p):
		turn_page(-1)
		return
	if next_button and next_button.hit(p):
		turn_page(1)
		return
	for card in cards:
		if (card.number - 1) / PER_PAGE == page and card.hit(p):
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

## The arrows and the swipe: the next (1) or previous (-1) meadow.
func turn_page(d: int) -> void:
	if page + d < 0 or page + d >= pages:
		return
	(next_button if d > 0 else prev_button).wiggle()
	Audio.play("ui_tap")
	show_page(page + d)

## The back arrow and the back gesture: to the title.
func go_back() -> void:
	back_button.wiggle()
	Audio.play("ui_tap")
	Game.goto_title(back_button.position)
