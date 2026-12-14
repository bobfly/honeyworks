extends Node2D
## The title screen (scenes/title.tscn): the meadow, the hand-lettered logo, Pip and
## Moss idling, "Meadow Tea" playing, and the menu. Every button shows an icon first
## (the player can't read); the short labels are for grown-ups. See screens/title.md.
##   Continue (only once a game was started): the highest level reached
##   New game: level 01; asks first (check / cross) if there is progress to lose
##   Settings: music and sound-effect volume sliders
##   Exit: asks first, then closes the app
## The back gesture closes a question or Settings, or asks to exit.

const GROUND_Y := 1040.0
const INK := Color("2b1a12")
const CAPTION := Color("fffaf0")

var logo: Node2D
var bee: Sprite2D
var _bee_t := 0.0
var pip: CharacterRig
var moss: CharacterRig
var continue_button: Node2D
var new_button: Node2D
var settings_button: Node2D
var exit_button: Node2D
var settings: Node2D
var music_slider: Node2D
var fx_slider: Node2D
var settings_back: Node2D
var confirm: Node2D
var confirm_yes: Node2D
var confirm_no: Node2D
var confirm_label: Label
## What the open question is about: "new" or "exit".
var asking := ""

var _held_slider: Node2D
var _panel_tween: Tween

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var bg := Sprite2D.new()
	bg.texture = preload("res://art/bg/title.svg")
	bg.centered = false
	bg.z_index = -10
	add_child(bg)

	pip = preload("res://characters/pip-beaver.tscn").instantiate()
	pip.flip = true
	pip.size = 1.25
	pip.position = Vector2(300, GROUND_Y + 8)
	add_child(pip)
	moss = preload("res://characters/moss-bear.tscn").instantiate()
	moss.size = 1.15
	moss.position = Vector2(1660, GROUND_Y + 8)
	add_child(moss)

	_build_logo()

	_build_menu()
	_build_settings()
	_build_confirm()

# ---------- building ----------

const LOGO_TOP := 6.0           # where the logo image's top edge settles
const BEE_HOME := Vector2(1450, 150)

## The logo (art/ui/logo/, made by _tools/art/logo.py): the lettering, and the bee
## flying loops by the ribbon.
## It drops in with a soft bounce, then floats gently.
func _build_logo() -> void:
	logo = Node2D.new()
	add_child(logo)
	var art := Sprite2D.new()
	art.texture = preload("res://art/ui/logo/logo.png")
	logo.position = Vector2(960.0 - art.texture.get_width() / 2.0, -art.texture.get_height() - 40.0)
	art.centered = false
	logo.add_child(art)
	var drop_in := create_tween()
	drop_in.tween_property(logo, "position:y", LOGO_TOP, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.15)
	drop_in.tween_callback(_float_logo)
	bee = Sprite2D.new()
	bee.texture = preload("res://art/ui/logo/bee.png")
	bee.scale = Vector2.ONE * 0.8
	bee.position = BEE_HOME
	add_child(bee)


func _float_logo() -> void:
	var bob := create_tween().set_loops()
	bob.tween_property(logo, "position:y", LOGO_TOP + 6, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(logo, "position:y", LOGO_TOP, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _process(delta: float) -> void:
	# the bee: a lazy figure-eight by the ribbon's right end, turning to face where it flies
	_bee_t += delta * 0.9
	var p := BEE_HOME + Vector2(sin(_bee_t) * 70, sin(_bee_t * 2) * 26 + sin(_bee_t * 7.0) * 3)
	var dx := p.x - bee.position.x
	if absf(dx) > 0.01:
		bee.scale.x = (-0.8 if dx > 0 else 0.8)
	bee.position = p


func _menu_button(tone: String, icon: String, text: String, at: Vector2) -> Node2D:
	var b := Node2D.new()
	b.set_script(preload("res://scripts/menu_button.gd"))
	b.tone = tone
	b.icon = icon
	b.text = text
	b.position = at
	add_child(b)
	return b

func _round(icon: String, tone: String, radius: float, at: Vector2, parent: Node) -> Node2D:
	var b := Node2D.new()
	b.set_script(preload("res://scripts/round_button.gd"))
	b.radius = radius
	b.icon = icon
	b.tone = tone
	b.position = at
	parent.add_child(b)
	return b

func _caption(text: String, at: Vector2, size: int, parent: Node, width := 400.0) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = CAPTION
	ls.outline_size = maxi(8, size / 4)
	ls.outline_color = INK
	l.label_settings = ls
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(width, size * 1.5)
	l.position = at - l.size / 2
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _build_menu() -> void:
	var has_progress := Game.played
	var y := 560.0
	if has_progress:
		continue_button = _menu_button("green", "continue", "Continue", Vector2(960, y))
		continue_button.dots = Game.LEVELS.size()
		continue_button.dots_filled = Game.continue_level()
		continue_button.pulse(true)
		y += 200.0
		new_button = _menu_button("orange", "play", "New game", Vector2(960, y))
	else:
		new_button = _menu_button("green", "play", "New game", Vector2(960, y + 30))
		new_button.pulse(true)
		y += 30.0
	# settings and exit: big round buttons side by side, a small caption under each
	var row := y + 200.0
	settings_button = _round("gear", "teal", 82.0, Vector2(820, row), self)
	exit_button = _round("door", "red", 82.0, Vector2(1100, row), self)
	_caption("Settings", Vector2(820, row + 112), 36, settings_button.get_parent()).name = "SettingsCaption"
	_caption("Exit", Vector2(1100, row + 112), 36, self).name = "ExitCaption"

func _build_settings() -> void:
	settings = Node2D.new()
	settings.visible = false
	settings.z_index = 5
	add_child(settings)
	settings.add_child(_dim())
	var board := Node2D.new()
	board.name = "Board"
	board.position = Vector2(960, 640)
	settings.add_child(board)
	var panel := Sprite2D.new()
	panel.texture = preload("res://art/ui/panel.svg")
	panel.offset = Vector2(-10, -15)   # the board picture has its shadow below right
	board.add_child(panel)
	var gear := Sprite2D.new()
	gear.texture = preload("res://art/ui/icon-gear.svg")
	gear.modulate = Color("23879a")
	gear.scale = Vector2.ONE * 0.45
	gear.position = Vector2(0, -262)
	board.add_child(gear)
	music_slider = _slider("note", Vector2(-390, -110), board)
	fx_slider = _slider("speaker", Vector2(-390, 70), board)
	music_slider.value = Audio.music_volume
	fx_slider.value = Audio.fx_volume
	music_slider.changed.connect(func(v: float): Audio.set_volume(&"Music", v))
	music_slider.released.connect(func(_v: float): Audio.save_settings())
	fx_slider.changed.connect(func(v: float): Audio.set_volume(&"SFX", v))
	fx_slider.released.connect(func(_v: float):
		Audio.save_settings()
		Audio.play("piece_snap"))   # a little test sound at the new level
	_caption("Music", Vector2(-80, -190), 34, board, 300.0).name = "MusicCaption"
	_caption("Sound effects", Vector2(-40, -10), 34, board, 380.0).name = "FxCaption"
	settings_back = _round("back", "green", 70.0, Vector2(0, 190), board)

func _slider(icon: String, at: Vector2, parent: Node) -> Node2D:
	var s := Node2D.new()
	s.set_script(preload("res://scripts/volume_slider.gd"))
	s.icon = icon
	s.position = at
	parent.add_child(s)
	return s

func _build_confirm() -> void:
	confirm = Node2D.new()
	confirm.visible = false
	confirm.z_index = 6
	add_child(confirm)
	confirm.add_child(_dim())
	var board := Node2D.new()
	board.name = "Board"
	board.position = Vector2(960, 620)
	confirm.add_child(board)
	var panel := Sprite2D.new()
	panel.texture = preload("res://art/ui/panel.svg")
	panel.offset = Vector2(-10, -15)
	panel.scale = Vector2(0.72, 0.68)
	board.add_child(panel)
	confirm_label = _caption("", Vector2(0, -150), 40, board, 600.0)
	confirm_yes = _round("check", "green", 96.0, Vector2(-170, 50), board)
	confirm_no = _round("cross", "red", 96.0, Vector2(170, 50), board)

func _dim() -> ColorRect:
	var dim := ColorRect.new()
	dim.color = Color(INK, 0.45)
	dim.position = -Game.margin   # the whole screen, also past the stage on a 4:3 iPad
	dim.size = Game.STAGE + Game.margin * 2.0
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return dim

# ---------- touches ----------

func _unhandled_input(event: InputEvent) -> void:
	if Game.busy:
		return
	var p := get_global_mouse_position()
	if event is InputEventMouseMotion:
		if _held_slider:
			_held_slider.drag_to(p)
		return
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if not event.pressed:
		if _held_slider:
			_held_slider.release()
			_held_slider = null
		return
	if confirm.visible:
		if confirm_yes.hit(p):
			answer(true)
		elif confirm_no.hit(p):
			answer(false)
	elif settings.visible:
		for s in [music_slider, fx_slider]:
			if s.hit(p):
				_held_slider = s
				s.grab(p)
				return
		if settings_back.hit(p):
			close_settings()
	elif continue_button and continue_button.hit(p):
		press_continue()
	elif new_button.hit(p):
		press_new()
	elif settings_button.hit(p):
		open_settings()
	elif exit_button.hit(p):
		press_exit()

# ---------- actions (also used by the autotests) ----------

func press_continue() -> void:
	if continue_button == null:
		return
	continue_button.press()
	Audio.play("ui_go")
	Game.goto_level(Game.continue_level(), continue_button.position)

## With progress to lose it asks first; otherwise straight to level 01.
func press_new() -> void:
	new_button.press()
	if Game.played:
		Audio.play("ui_tap")
		ask("new")
	else:
		Audio.play("ui_go")
		Game.new_game(new_button.position)

func press_exit() -> void:
	Audio.play("ui_tap")
	ask("exit")

func ask(what: String) -> void:
	asking = what
	confirm_label.text = "Start over?" if what == "new" else "Leave the game?"
	_pop(confirm)

func answer(yes: bool) -> void:
	var what := asking
	asking = ""
	confirm.visible = false
	if not yes:
		Audio.play("ui_tap")
		return
	Audio.play("ui_go")
	if what == "new":
		Game.new_game(new_button.position)
	elif what == "exit":
		Game.exit_app()

func open_settings() -> void:
	settings_button.wiggle()
	Audio.play("ui_tap")
	music_slider.value = Audio.music_volume
	fx_slider.value = Audio.fx_volume
	_pop(settings)

func close_settings() -> void:
	if _held_slider:
		_held_slider.release()
		_held_slider = null
	Audio.play("ui_tap")
	Audio.save_settings()
	settings.visible = false

## The back gesture: closes the question or Settings, or asks to exit.
func go_back() -> void:
	if confirm.visible:
		answer(false)
	elif settings.visible:
		close_settings()
	else:
		press_exit()

## A panel pops in: the dim fades, the board springs up from small.
func _pop(page: Node2D) -> void:
	Audio.play("ui_pop")
	page.visible = true
	var board: Node2D = page.get_node("Board")
	board.scale = Vector2.ONE * 0.6
	page.modulate.a = 0.0
	if _panel_tween:
		_panel_tween.kill()
	_panel_tween = create_tween().set_parallel()
	_panel_tween.tween_property(page, "modulate:a", 1.0, 0.15)
	_panel_tween.tween_property(board, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
