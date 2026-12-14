extends Node
## Autoload "Game": which levels exist, saved progress (user://progress.cfg), the
## title screen, the back gesture, and the circle-wipe change between screens.

const LEVELS := [
	"res://levels/01-honey-for-moss.tscn",
	"res://levels/02-pips-bouncy-tail.tscn",
]
const TITLE := "res://scenes/title.tscn"
const SAVE_PATH := "user://progress.cfg"
const WIPE_TIME := 0.45
const WIPE_COLOR := Color("2a160a")

## Highest level the child may start at (1-based).
var unlocked := 1
## True once a game was started: the title screen then offers Continue.
var played := false
## The menu autotest sets this instead of quitting when Exit is confirmed.
var exit_requested := false
var _last_back := -1.0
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
	_build_wipe()
	if autotest_mode == "soak":
		add_child(preload("res://scripts/soak.gd").new())
	elif autotest_mode == "audio":
		add_child(preload("res://scripts/audio_check.gd").new())
	elif autotest_mode == "menu":
		add_child(preload("res://scripts/menu_check.gd").new())

## Quits (the autotests): silences the audio first so nothing is left playing.
func quit(code: int) -> void:
	await Audio.shutdown()
	get_tree().quit(code)

## The level an autotest opens straight away, or 0: the app opens on the title screen.
func start_level() -> int:
	match autotest_mode:
		"solve", "fail", "soak", "dump1", "audio":
			return 1
		"solve2", "fail2a", "fail2b", "dump2":
			return 2
	return 0

## The level Continue opens: the highest one reached.
func continue_level() -> int:
	return clampi(unlocked, 1, LEVELS.size())

## Called on a win: opens the next level for Continue.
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
	_save()
	goto_level(1, from)

## Exit (confirmed on the title screen): closes the app.
func exit_app() -> void:
	if autotest_mode == "menu":
		exit_requested = true
		return
	quit(0)

func _save() -> void:
	if autotest_mode != "":
		return
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked", unlocked)
	cfg.set_value("progress", "played", played)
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

# ---------- moving between levels ----------

## App start: the title screen, or the level an autotest names, with the wipe
## opening from the middle.
func open_start() -> void:
	var level := start_level()
	get_tree().change_scene_to_file(LEVELS[level - 1] if level > 0 else TITLE)
	_set_wipe(0.0, Vector2(960, 600))
	_open(Vector2(960, 600))

## Closes a circle onto `from` (the pressed button), swaps the level, opens it again.
func goto_level(level: int, from := Vector2(960, 600)) -> void:
	if busy:
		return
	level = clampi(level, 1, LEVELS.size())
	if not played:
		played = true
		_save()
	_change(LEVELS[level - 1], from)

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
void fragment() {
	vec2 p = UV * vec2(1920.0, 1200.0);
	float r = radius * 1132.0;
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
