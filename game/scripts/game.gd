extends Node
## Autoload "Game": which levels exist, saved progress (user://progress.cfg), the
## title screen, the back gesture, and the circle-wipe change between screens.

const LEVELS := [
	"res://levels/01-honey-for-moss.tscn",
	"res://levels/02-pips-bouncy-tail.tscn",
	"res://levels/03-honey-seesaw.tscn",
	"res://levels/04-bumper-bounce.tscn",
	"res://levels/05-zigzag-honey.tscn",
	"res://levels/06-slingshot-fling.tscn",
	"res://levels/07-windy-sail.tscn",
	"res://levels/08-tumbling-blocks.tscn",
	"res://levels/09-breezy-bounce.tscn",
	"res://levels/10-bridge-and-blocks.tscn",
	"res://levels/11-slingshot-sail.tscn",
	"res://levels/12-bumper-blocks.tscn",
	"res://levels/13-four-piece-puzzle.tscn",
	"res://levels/14-big-honey-machine.tscn",
	"res://levels/15-bucket-lift.tscn",
	"res://levels/16-bucket-bounce.tscn",
	"res://levels/17-pipe-pop.tscn",
	"res://levels/18-pipe-and-blocks.tscn",
	"res://levels/19-up-and-over.tscn",
	"res://levels/20-grand-honey-parade.tscn",
	"res://levels/21-pick-one.tscn",
	"res://levels/22-which-way-down.tscn",
	"res://levels/23-spare-spring.tscn",
	"res://levels/24-turn-the-fan.tscn",
	"res://levels/25-turn-the-springboard.tscn",
	"res://levels/26-pipe-the-right-way.tscn",
	"res://levels/27-spare-and-turn.tscn",
	"res://levels/28-two-gaps.tscn",
	"res://levels/29-lever-gate.tscn",
	"res://levels/30-gate-and-blocks.tscn",
	"res://levels/31-lever-up-high.tscn",
	"res://levels/32-two-honey-pots.tscn",
	"res://levels/33-which-hook.tscn",
	"res://levels/34-pipe-or-plank.tscn",
	"res://levels/35-slingshot-aim.tscn",
	"res://levels/36-windy-gate.tscn",
	"res://levels/37-long-way-round.tscn",
	"res://levels/38-count-the-blocks.tscn",
	"res://levels/39-double-turn.tscn",
	"res://levels/40-medium-parade.tscn",
	"res://levels/41-faint-spots.tscn",
	"res://levels/42-belt-ride.tscn",
	"res://levels/43-belt-backwards.tscn",
	"res://levels/44-belt-and-fan.tscn",
	"res://levels/45-three-spots.tscn",
	"res://levels/46-down-and-up.tscn",
	"res://levels/47-faint-lever.tscn",
	"res://levels/48-double-honey.tscn",
	"res://levels/49-two-gates.tscn",
	"res://levels/50-big-belt-machine.tscn",
	"res://levels/51-little-maze.tscn",
	"res://levels/52-colour-blocks.tscn",
	"res://levels/53-two-balls.tscn",
	"res://levels/54-bridge-or-seesaw.tscn",
	"res://levels/55-lift-and-sail.tscn",
	"res://levels/56-belt-bridge.tscn",
	"res://levels/57-faint-four.tscn",
	"res://levels/58-trick-shot.tscn",
	"res://levels/59-almost-there.tscn",
	"res://levels/60-grand-finale.tscn",
]
const TITLE := "res://scenes/title.tscn"
const PICKER := "res://scenes/levels.tscn"
const SAVE_PATH := "user://progress.cfg"
const WIPE_TIME := 0.45
const WIPE_COLOR := Color("2a160a")

## Highest level the child may start at (1-based).
var unlocked := 1
## True once a game was started: the title screen then offers Continue.
var played := false
## Levels won at least once (the gold stars on the level picker).
var won: Array[int] = []
## The menu autotest sets this instead of quitting when Exit is confirmed.
var exit_requested := false
var _last_back := -1.0
## The data level (a file name in levels/data/) the data level scene builds.
var data_level := ""
const DATA_LEVEL_SCENE := "res://levels/data-level.tscn"
## The dice meadow: made levels (levels/data/deck.json lists them), dealt at random.
const DECK_PATH := "res://levels/data/deck.json"
var _deck: Array = []
## Made levels won at least once (gold stars in the dice meadow).
var dice_won: Array = []
## The made level the dice dealt last (shown again until it is won).
var dice_pick := ""
## True while playing a dealt level: the picker then opens on the dice meadow.
var in_dice := false
## Set from --autotest=<mode>; autotests never read or write saved progress.
var autotest_mode := ""
## True while the wipe runs: levels ignore touches then.
var busy := false
## --trace prints the ball's path during runs (for tuning levels).
var trace := false
## --perf (or any debug build on Android) logs smoothness numbers every 2 s:
## frame rate, slowest frame, process/physics time, draw calls, object counts.
## Release builds never log.
var perf := false
var _perf_t := 0.0
var _perf_frames := 0
var _perf_worst := 0.0
var _perf_sum := 0.0

var _layer: CanvasLayer
var _wipe: ColorRect
var _mat: ShaderMaterial

## Every screen is laid out on a 1920x1200 stage. A screen of another shape (the iPad
## is 4:3) shows more than the stage: the stage sits in the middle and this is how far
## the screen reaches past it on each side (0 on a 16:10 tablet).
const STAGE := Vector2(1920, 1200)
var margin := Vector2.ZERO
## Sent when margin changes, so corner buttons can move to the real screen corners.
signal screen_fitted
var _backdrop: TextureRect
var _backdrop_grad: Gradient
var _sun_glow: TextureRect

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autotest="):
			autotest_mode = a.get_slice("=", 1)
		elif a == "--trace":
			trace = true
		elif a == "--perf":
			perf = true
	if OS.is_debug_build() and OS.has_feature("android"):
		perf = true
	if autotest_mode == "":
		_load()
	_build_backdrop()
	_build_wipe()
	get_viewport().size_changed.connect(_fit_screen)
	_fit_screen()
	if autotest_mode == "soak":
		add_child(preload("res://scripts/soak.gd").new())
	elif autotest_mode == "audio":
		add_child(preload("res://scripts/audio_check.gd").new())
	elif autotest_mode == "menu":
		add_child(preload("res://scripts/menu_check.gd").new())
	elif autotest_mode == "dicecheck":
		add_child(preload("res://scripts/dice_check.gd").new())

## Quits (the autotests): silences the audio first so nothing is left playing.
func quit(code: int) -> void:
	await Audio.shutdown()
	get_tree().quit(code)

## The level an autotest opens straight away, or 0: the app opens on the title screen.
func start_level() -> int:
	if autotest_mode.begins_with("shot"):   # shotN: just open level N (for thumbnails)
		return int(autotest_mode.substr(4))
	if autotest_mode.begins_with("hint"):   # hintN: the hint button check on level N
		return int(autotest_mode.substr(4))
	match autotest_mode:
		"solve", "fail", "soak", "dump1", "audio":
			return 1
		"solve2", "fail2a", "fail2b", "dump2":
			return 2
		"solve3", "fail3a", "fail3b", "dump3":
			return 3
		"solve4", "fail4a", "fail4b", "dump4":
			return 4
		"solve5", "fail5", "dump5":
			return 5
		"solve6", "fail6a", "fail6b", "dump6":
			return 6
		"solve7", "fail7", "dump7":
			return 7
		"solve8", "fail8a", "fail8b", "dump8":
			return 8
		"solve9", "fail9a", "fail9b", "dump9":
			return 9
		"solve10", "fail10a", "fail10b", "dump10":
			return 10
		"solve11", "fail11a", "fail11b", "dump11":
			return 11
		"solve12", "fail12a", "fail12b", "fail12c", "dump12":
			return 12
		"solve13", "fail13a", "fail13b", "fail13c", "fail13d", "dump13":
			return 13
		"solve14", "fail14a", "fail14b", "fail14c", "fail14d", "dump14":
			return 14
		"solve15", "fail15", "dump15":
			return 15
		"solve16", "fail16a", "fail16b", "dump16":
			return 16
		"solve17", "fail17", "dump17":
			return 17
		"solve18", "fail18a", "fail18b", "dump18":
			return 18
		"solve19", "fail19a", "fail19b", "fail19c", "dump19":
			return 19
		"solve20", "fail20a", "fail20b", "fail20c", "fail20d", "dump20":
			return 20
		"solve21", "fail21", "dump21":
			return 21
		"solve22", "fail22", "dump22":
			return 22
		"solve23", "fail23", "dump23":
			return 23
		"solve24", "fail24", "dump24":
			return 24
		"solve25", "fail25", "dump25":
			return 25
		"solve26", "fail26", "dump26":
			return 26
		"solve27", "fail27a", "fail27b", "dump27":
			return 27
		"solve28", "fail28", "dump28":
			return 28
		"solve29", "fail29", "dump29":
			return 29
		"solve30", "fail30a", "fail30b", "dump30":
			return 30
		"solve31", "fail31a", "fail31b", "dump31":
			return 31
		"solve32", "fail32a", "fail32b", "dump32":
			return 32
		"solve33", "fail33", "dump33":
			return 33
		"solve34", "fail34", "dump34":
			return 34
		"solve35", "fail35a", "fail35b", "dump35":
			return 35
		"solve36", "fail36", "dump36":
			return 36
		"solve37", "fail37", "dump37":
			return 37
		"solve38", "fail38", "dump38":
			return 38
		"solve39", "fail39a", "fail39b", "dump39":
			return 39
		"solve40", "fail40", "dump40":
			return 40
		"solve41", "fail41", "dump41":
			return 41
		"solve42", "fail42", "dump42":
			return 42
		"solve43", "fail43", "dump43":
			return 43
		"solve44", "fail44", "dump44":
			return 44
		"solve45", "fail45", "dump45":
			return 45
		"solve46", "fail46", "dump46":
			return 46
		"solve47", "fail47", "dump47":
			return 47
		"solve48", "fail48", "dump48":
			return 48
		"solve49", "fail49", "dump49":
			return 49
		"solve50", "fail50", "dump50":
			return 50
		"solve51", "fail51", "dump51":
			return 51
		"solve52", "fail52", "dump52":
			return 52
		"solve53", "fail53", "dump53":
			return 53
		"solve54", "fail54", "dump54":
			return 54
		"solve55", "fail55", "dump55":
			return 55
		"solve56", "fail56", "dump56":
			return 56
		"solve57", "fail57", "dump57":
			return 57
		"solve58", "fail58", "dump58":
			return 58
		"solve59", "fail59", "dump59":
			return 59
		"solve60", "fail60", "dump60":
			return 60
	return 0

## The level Continue opens: the highest one reached.
func continue_level() -> int:
	return clampi(unlocked, 1, LEVELS.size())

## Won at least once (older saves only knew the highest level reached).
func is_won(level: int) -> bool:
	return level in won or level < unlocked

## Called on a win: marks it won and opens the next level for Continue.
func mark_won(level: int) -> void:
	if not level in won:
		won.append(level)
		_save()

func unlock(level: int) -> void:
	level = clampi(level, 1, LEVELS.size())
	if level <= unlocked:
		return
	unlocked = level
	_save()

## Start over from level 01 (the title screen asks first if there is progress).
func new_game(from := Vector2(960, 600)) -> void:
	unlocked = 1
	played = false
	won.clear()
	dice_won.clear()
	dice_pick = ""
	_save()
	goto_level(1, from)

## Exit (confirmed on the title screen): closes the app.
func exit_app() -> void:
	if autotest_mode == "menu":
		exit_requested = true
		return
	if OS.get_name() == "iOS":
		# iOS ignores a quit request (Apple wants apps closed with the home gesture), so the
		# game ends its own process after saving and fading the sound. Fine for our own
		# build on Bob's iPad; an App Store build would hide Exit on iOS instead.
		_save()
		await Audio.shutdown()
		OS.kill(OS.get_process_id())
		return
	quit(0)

func _save() -> void:
	if autotest_mode != "":
		return
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked", unlocked)
	cfg.set_value("progress", "played", played)
	cfg.set_value("progress", "won", won)
	cfg.set_value("progress", "dice_won", dice_won)
	cfg.set_value("progress", "dice_pick", dice_pick)
	cfg.save(SAVE_PATH)

# ---------- back (Android back gesture, Escape on a keyboard) ----------

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed("ui_cancel"):
		go_back()

## From a level: to the title. On the title: closes settings or a question, or asks to exit.
func go_back() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if busy or now - _last_back < 0.3:   # one back press can arrive twice (key + notification)
		return
	_last_back = now
	var scene := get_tree().current_scene
	if scene and scene.has_method("go_back"):
		scene.go_back()

func _process(delta: float) -> void:
	if not perf:
		return
	_perf_t += delta
	_perf_frames += 1
	_perf_sum += delta
	_perf_worst = maxf(_perf_worst, delta)
	if _perf_t >= 2.0:
		print("PERF fps=%.1f avg_ms=%.2f worst_ms=%.1f process_ms=%.2f physics_ms=%.2f draw_calls=%d objects=%d nodes=%d orphans=%d resources=%d mem_mb=%.1f" % [
			_perf_frames / _perf_t, _perf_sum / _perf_frames * 1000.0, _perf_worst * 1000.0,
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_COUNT),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
			Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
		_perf_t = 0.0
		_perf_frames = 0
		_perf_sum = 0.0
		_perf_worst = 0.0

func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		unlocked = clampi(int(cfg.get_value("progress", "unlocked", 1)), 1, LEVELS.size())
		# saves from before the title screen existed had no "played": any save means played
		played = bool(cfg.get_value("progress", "played", true))
		won.assign(cfg.get_value("progress", "won", []))
		dice_won.assign(cfg.get_value("progress", "dice_won", []))
		dice_pick = str(cfg.get_value("progress", "dice_pick", ""))

# ---------- moving between levels ----------

## App start: the title screen, or the level an autotest names, with the wipe
## opening from the middle.
func open_start() -> void:
	if autotest_mode.begins_with("data:"):   # data:<file>:<check>, a level from a data file
		data_level = autotest_mode.get_slice(":", 1)
		get_tree().change_scene_to_file(DATA_LEVEL_SCENE)
		_set_wipe(0.0, Vector2(960, 600))
		_open(Vector2(960, 600))
		return
	if autotest_mode == "dice":   # the level picker, open on the dice meadow
		in_dice = true
		get_tree().change_scene_to_file(PICKER)
		_set_wipe(0.0, Vector2(960, 600))
		_open(Vector2(960, 600))
		return
	var level := start_level()
	get_tree().change_scene_to_file(LEVELS[level - 1] if level > 0 else TITLE)
	_set_wipe(0.0, Vector2(960, 600))
	_open(Vector2(960, 600))

## Closes a circle onto `from` (the pressed button), swaps the level, opens it again.
func goto_level(level: int, from := Vector2(960, 600)) -> void:
	if busy:
		return
	level = clampi(level, 1, LEVELS.size())
	in_dice = false
	if not played:
		played = true
		_save()
	_change(LEVELS[level - 1], from)

# ---------- the dice meadow ----------

## Every made level in the dice meadow, by file name.
func deck() -> Array:
	if _deck.is_empty():
		var f := FileAccess.open(DECK_PATH, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Array:
				_deck = parsed
	return _deck

## A random made level not won yet (any, once all are won), never the one just shown.
func deal() -> String:
	var all := deck()
	if all.is_empty():
		return ""
	var fresh := all.filter(func(n): return not n in dice_won and n != dice_pick)
	if fresh.is_empty():
		fresh = all.filter(func(n): return n != dice_pick)
	dice_pick = fresh.pick_random() if not fresh.is_empty() else all[0]
	_save()
	return dice_pick

func mark_dice_won(name: String) -> void:
	if not name in dice_won:
		dice_won.append(name)
	if dice_pick == name:
		dice_pick = ""
	_save()

## Plays made level `name` (dealt by the dice).
func goto_dice_level(name: String, from := Vector2(960, 600)) -> void:
	if busy or name == "":
		return
	data_level = name
	in_dice = true
	if not played:
		played = true
		_save()
	_change(DATA_LEVEL_SCENE, from)

## The level picker (Continue on the title).
func goto_picker(from := Vector2(960, 600)) -> void:
	_change(PICKER, from)

## Back to the title screen (the house buttons, the back gesture).
func goto_title(from := Vector2(960, 600)) -> void:
	_change(TITLE, from)

func _change(path: String, from: Vector2) -> void:
	if busy:
		return
	busy = true
	Audio.play("ui_wipe")
	Audio.level_change()
	_set_wipe(2.1, from)
	_wipe.visible = true
	var t := create_tween()
	t.tween_method(_set_radius, 2.1, 0.0, WIPE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	_open(Vector2(960, 600))

func _open(center: Vector2) -> void:
	busy = true
	_set_wipe(0.0, center)
	_wipe.visible = true
	var t := create_tween()
	t.tween_interval(0.08)
	t.tween_method(_set_radius, 0.0, 1.2, WIPE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await t.finished
	_wipe.visible = false
	busy = false

## Sky above and grass below, filling the screen past the stage's edges.
func _build_backdrop() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -100
	add_child(layer)
	_backdrop_grad = Gradient.new()
	var tex := GradientTexture2D.new()
	tex.gradient = _backdrop_grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 512
	_backdrop = TextureRect.new()
	_backdrop.texture = tex
	_backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_backdrop)
	# the sun's soft glow, carried on above the stage (the backgrounds put it at 1730, 232)
	var glow := Gradient.new()
	glow.colors = PackedColorArray([Color("fff8d8", 0.75), Color("fff8d8", 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = glow
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 256
	_sun_glow = TextureRect.new()
	_sun_glow.texture = gt
	_sun_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_sun_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sun_glow.size = Vector2(660, 660)
	layer.add_child(_sun_glow)

## Centres the stage on the screen and moves everything that hangs off the edges.
func _fit_screen() -> void:
	var vp := get_viewport()
	var screen := vp.get_visible_rect().size
	var m := ((screen - STAGE) / 2.0).max(Vector2.ZERO).floor()
	vp.canvas_transform = Transform2D(0.0, m)
	_layer.offset = m
	_wipe.position = -m
	_wipe.size = STAGE + m * 2.0
	_mat.set_shader_parameter("rect_origin", -m)
	_mat.set_shader_parameter("rect_size", _wipe.size)
	_backdrop.size = screen
	_sun_glow.position = m + Vector2(1730 - 330, 232 - 330)
	var h := screen.y
	var ground := (m.y + 1040.0) / h
	_backdrop_grad.offsets = PackedFloat32Array([0.0, m.y / h, ground - 0.001, ground, 1.0])
	_backdrop_grad.colors = PackedColorArray([Color("9fd6ee"), Color("9fd6ee"), Color("dff2f4"), Color("67a947"), Color("66a846")])
	if m != margin:
		margin = m
		screen_fitted.emit()

func _build_wipe() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	_wipe = ColorRect.new()
	_wipe.size = Vector2(1920, 1200)
	_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec2 center = vec2(960.0, 600.0);
uniform float radius = 1.0;   // 1.0 = half the screen's diagonal
uniform vec4 tint : source_color;
uniform vec2 rect_origin = vec2(0.0, 0.0);   // where the rect starts, in stage pixels
uniform vec2 rect_size = vec2(1920.0, 1200.0);
void fragment() {
	vec2 p = rect_origin + UV * rect_size;
	float r = radius * length(rect_size) * 0.5;
	float edge = smoothstep(r - 3.0, r + 3.0, distance(p, center));
	COLOR = vec4(tint.rgb, edge);
}
"""
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("tint", WIPE_COLOR)
	_wipe.material = _mat
	_wipe.visible = false
	_layer.add_child(_wipe)

func _set_wipe(r: float, center: Vector2) -> void:
	_mat.set_shader_parameter("center", center)
	_set_radius(r)

func _set_radius(r: float) -> void:
	_mat.set_shader_parameter("radius", r)
