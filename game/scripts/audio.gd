extends Node
## Autoload "Audio": the background music, the jingles, every sound effect and the
## sound on/off button. It lives for the whole app, so the music never restarts when
## a level changes. Rules and the full list of sounds: _shared/audio.md.
## Every file is made by _tools/audio/ (see game/audio/CREDITS.md).
##
##   Audio.play("piece_snap")                 one-shot FX on the SFX bus
##   Audio.play("ball_bounce", -6.0)          ... quieter (dB)
##   Audio.loop("ball_roll", 0.5, 1.1)        a looping FX: volume 0..1, pitch
##   Audio.jingle("win") / Audio.jingle("fail")   ducks the music under it
##   Audio.level_change()                     music dips while the circle wipe runs

const MUSIC := preload("res://audio/music/meadow-tea.ogg")
const JINGLES := {"win": preload("res://audio/music/win.ogg"), "fail": preload("res://audio/music/fail.ogg")}
## Volume sliders (Settings on the title screen): 0..1 for each bus. At the default the
## bus plays at its level in default_bus_layout.tres; the slider can go up to +3 dB
## above that and down to silent (0 mutes the bus).
const VOLUME_DEFAULT := 0.7

## Every FX: file (in res://audio/sfx/), db = its level in the mix, max = voices of it
## at once (a new one takes over the oldest), gap = seconds before it may start again,
## vary = random pitch +-5% so repeats don't sound copied.
const BANK := {
	# ball
	"ball_roll": {"file": "ball-roll", "db": -3.0, "loop": true},
	"ball_bounce": {"file": "ball-bounce", "db": -1.0, "max": 2, "gap": 0.07},
	"ball_squeak": {"file": "ball-squeak", "db": -7.0, "max": 1, "gap": 0.15},
	# pieces
	"piece_pick": {"file": "piece-pick", "db": -2.0, "max": 1},
	"piece_lift": {"file": "piece-lift", "db": -9.0, "max": 1},
	"piece_snap": {"file": "piece-snap", "db": 0.0, "max": 2},
	"piece_back": {"file": "piece-back", "db": -6.0, "max": 2},
	"piece_wrong": {"file": "piece-wrong", "db": -2.0, "max": 1},
	# buttons
	"ui_go": {"file": "ui-go", "db": 0.0, "max": 1},
	"ui_denied": {"file": "ui-denied", "db": -3.0, "max": 1, "gap": 0.3},
	"ui_again": {"file": "ui-again", "db": -2.0, "max": 1},
	"ui_tap": {"file": "ui-tap", "db": -2.0, "max": 1},
	"ui_pop": {"file": "ui-pop", "db": -8.0, "max": 2},
	"ui_wipe": {"file": "ui-wipe", "db": -8.0, "max": 1, "vary": false},
	# Pip
	"pip_aim": {"file": "pip-aim", "db": -6.0, "max": 1},
	"pip_strike": {"file": "pip-strike", "db": 0.0, "max": 1},
	"box_whack": {"file": "box-whack", "db": 0.0, "max": 1},
	"glove_boing": {"file": "glove-boing", "db": -3.0, "max": 1},
	"tail_boing": {"file": "tail-boing", "db": 0.0, "max": 1},
	"bumper_ding": {"file": "bumper-ding", "db": -1.0, "max": 1},
	"seesaw_thump": {"file": "seesaw-thump", "db": 0.0, "max": 1},
	"block_tok_0": {"file": "block-tok-0", "db": -3.0, "max": 2},
	"block_tok_1": {"file": "block-tok-1", "db": -3.0, "max": 2},
	"block_tok_2": {"file": "block-tok-2", "db": -3.0, "max": 2},
	"block_tok_3": {"file": "block-tok-3", "db": -3.0, "max": 2},
	"block_tok_4": {"file": "block-tok-4", "db": -3.0, "max": 2},
	"block_tok_5": {"file": "block-tok-5", "db": -3.0, "max": 2},
	"rope_creak": {"file": "rope-creak", "db": -4.0, "max": 1},
	"wheel_squeak": {"file": "wheel-squeak", "db": -8.0, "max": 1},
	"pipe_rumble": {"file": "pipe-rumble", "db": -4.0, "max": 1},
	"pipe_pop": {"file": "pipe-pop", "db": -4.0, "max": 2},
	"puddle_splash": {"file": "puddle-splash", "db": -4.0, "max": 2},
	"piece_turn": {"file": "piece-turn", "db": -6.0, "max": 2},
	"pipe_bonk": {"file": "pipe-bonk", "db": -3.0, "max": 2},
	"lever_click": {"file": "lever-click", "db": -4.0, "max": 2},
	"gate_creak": {"file": "gate-creak", "db": -6.0, "max": 1},
	"belt_whirr": {"file": "belt-whirr", "db": -4.0, "max": 1},
	"hedge_rustle": {"file": "hedge-rustle", "db": -4.0, "max": 1},
	"bird_peep": {"file": "bird-peep", "db": -6.0, "max": 1},
	"block_clonk": {"file": "block-clonk", "db": 0.0, "max": 1},
	"fan_clack": {"file": "fan-clack", "db": -2.0, "max": 1},
	"fan_whirr": {"file": "fan-whirr", "db": -3.0, "max": 1},
	"stop_tok": {"file": "stop-tok", "db": -2.0, "max": 1},
	"sling_stretch": {"file": "sling-stretch", "db": -3.0, "max": 1},
	"sling_twang": {"file": "sling-twang", "db": 0.0, "max": 1},
	"pot_launch": {"file": "pot-launch", "db": -4.0, "max": 1},
	"pip_eep": {"file": "pip-eep", "db": -5.0, "max": 1},
	"hat_pop": {"file": "hat-pop", "db": -6.0, "max": 1},
	"pip_cheer": {"file": "pip-cheer", "db": -6.0, "max": 1, "gap": 0.4},
	"pip_gnaw": {"file": "pip-gnaw", "db": -7.0, "max": 2},
	"pip_tail_pat": {"file": "pip-tail-pat", "db": -9.0, "max": 2},
	# Moss
	"moss_lick": {"file": "moss-lick", "db": -9.0, "max": 1},
	"moss_yawn": {"file": "moss-yawn", "db": -8.0, "max": 1},
	"moss_tap": {"file": "moss-tap", "db": -9.0, "max": 2},
	"moss_catch": {"file": "moss-catch", "db": 0.0, "max": 1},
	"moss_gulp": {"file": "moss-gulp", "db": -1.0, "max": 1},
	"honey_glug": {"file": "honey-glug", "db": -5.0, "max": 2},
	"moss_pat": {"file": "moss-pat", "db": -3.0, "max": 2},
	"moss_burp": {"file": "moss-burp", "db": 2.5, "max": 1},
	"moss_nom": {"file": "moss-nom", "db": 1.0, "max": 1},
	"moss_yum": {"file": "moss-yum", "db": -2.0, "max": 1},
	"moss_hmm": {"file": "moss-hmm", "db": -3.0, "max": 1},
	# pot and hints
	"pot_clink": {"file": "pot-clink", "db": -3.0, "max": 1, "gap": 0.1},
	"pot_fall": {"file": "pot-fall", "db": -6.0, "max": 1},
	"hint_twinkle": {"file": "hint-twinkle", "db": -8.0, "max": 1},
	"hint_tap": {"file": "hint-tap", "db": -10.0, "max": 1},
}
## One-shot FX players shared by every sound (a fixed pool: nothing is made per play).
const POOL_SIZE := 14
const PITCH_VARY := 0.05
## Music under a jingle and during a level change (dB below normal).
const DUCK_JINGLE := -14.0
const DUCK_WIPE := -7.0

var muted := false
var music_volume := VOLUME_DEFAULT
var fx_volume := VOLUME_DEFAULT
## Where the sound settings are kept (the menu autotest points it at a test file).
var settings_path := "user://settings.cfg"
var _bus_base := {}                   # bus name -> its dB in the bus layout
## Set by shutdown(): nothing plays any more.
var _off := false
## For the autotests: every sound id played since the last clear (id -> count).
var played := {}

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _owner_id: Array[String] = []     # sound id playing on each pool player
var _started: Array[float] = []       # when each pool player started (s)
var _last_play := {}                  # id -> time it last started
var _loops := {}                      # id -> AudioStreamPlayer
var _loop_level := {}                 # id -> current smoothed volume 0..1
var _music: AudioStreamPlayer
var _jingle: AudioStreamPlayer
var _duck_tween: Tween
var _button: Node2D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id: String in BANK:
		# loops are set to loop in their .import files (_tools/audio/build.py does it)
		_streams[id] = load("res://audio/sfx/%s.wav" % BANK[id].file)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_pool.append(p)
		_owner_id.append("")
		_started.append(-100.0)
	for id: String in BANK:
		if BANK[id].get("loop", false):
			var lp := AudioStreamPlayer.new()
			lp.bus = &"SFX"
			lp.stream = _streams[id]
			lp.volume_db = -80.0
			add_child(lp)
			_loops[id] = lp
			_loop_level[id] = 0.0
	_jingle = AudioStreamPlayer.new()
	_jingle.bus = &"SFX"
	add_child(_jingle)
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	var m: AudioStreamOggVorbis = MUSIC
	m.loop = true
	_music.stream = m
	add_child(_music)
	for bus in [&"Music", &"SFX"]:
		_bus_base[bus] = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))
	if not _is_autotest():
		load_settings()
	_apply_mute()
	_apply_volumes()
	_build_button()
	# start the music softly rather than with a bump
	_music.volume_db = -30.0
	_music.play()
	_duck_to(0.0, 2.0)

## Stops every sound effect and jingle (the music plays on) and waits until the audio
## server has dropped their playbacks. The soak test calls it before counting objects,
## so sounds that happen to be playing don't blur the count.
func quiet_fx() -> void:
	for p: AudioStreamPlayer in _pool + _loops.values() + [_jingle]:
		p.stop()
	for id in _loop_level:
		_loop_level[id] = 0.0
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 250:
		await get_tree().process_frame

## Stops every sound and lets the audio server drop its playbacks (it does that on
## its next updates). Game.quit() awaits this, so the exit report shows no leaks.
func shutdown() -> void:
	_off = true
	if _duck_tween:
		_duck_tween.kill()
	for p: AudioStreamPlayer in _pool + _loops.values() + [_jingle, _music]:
		p.stop()
		p.stream = null
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 250:
		await get_tree().process_frame

func _is_autotest() -> bool:
	return Game.autotest_mode != ""

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

# ---------- sound effects ----------

## Plays a one-shot FX. `db` is added to the sound's own level.
func play(id: String, db := 0.0) -> void:
	if _off:
		return
	if not BANK.has(id):
		push_error("Audio: no sound called '%s'" % id)
		return
	played[id] = played.get(id, 0) + 1
	var info: Dictionary = BANK[id]
	var now := _now()
	if now - float(_last_play.get(id, -100.0)) < float(info.get("gap", 0.04)):
		return   # the same sound only just started: don't pile it up
	_last_play[id] = now
	var p := _free_player(id, int(info.get("max", 2)))
	p.stream = _streams[id]
	p.volume_db = float(info.get("db", 0.0)) + db
	p.pitch_scale = 1.0 + (randf_range(-PITCH_VARY, PITCH_VARY) if info.get("vary", true) else 0.0)
	p.play()
	var i := _pool.find(p)
	_owner_id[i] = id
	_started[i] = now

## A free pool player, or the one to take over: the oldest voice of this sound if it
## already has `max_voices` playing, else the oldest player of all.
func _free_player(id: String, max_voices: int) -> AudioStreamPlayer:
	var same := 0
	var oldest_same := -1
	var oldest := 0
	var free := -1
	for i in _pool.size():
		var busy := _pool[i].playing
		if busy and _owner_id[i] == id:
			same += 1
			if oldest_same < 0 or _started[i] < _started[oldest_same]:
				oldest_same = i
		if not busy and free < 0:
			free = i
		if _started[i] < _started[oldest]:
			oldest = i
	if same >= max_voices and oldest_same >= 0:
		_pool[oldest_same].stop()
		return _pool[oldest_same]
	if free >= 0:
		return _pool[free]
	_pool[oldest].stop()
	return _pool[oldest]

## Sets a looping sound: `level` 0..1 (0 = silent, it then stops), `pitch` its speed.
## Call it every frame while it should sound; it glides to the new level.
func loop(id: String, level: float, pitch := 1.0) -> void:
	if _off:
		return
	var p: AudioStreamPlayer = _loops.get(id)
	if p == null:
		push_error("Audio: no loop called '%s'" % id)
		return
	if level > 0.01:
		played[id] = played.get(id, 0) + 1
	var cur: float = _loop_level[id]
	cur = lerpf(cur, clampf(level, 0.0, 1.0), 0.25)
	if level <= 0.0 and cur < 0.02:
		cur = 0.0
	_loop_level[id] = cur
	if cur <= 0.0:
		if p.playing:
			p.stop()
		return
	p.volume_db = float(BANK[id].get("db", 0.0)) + linear_to_db(cur)
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	if not p.playing:
		p.play(randf() * p.stream.get_length())

## Stops a loop at once (a level closing).
func stop_loop(id: String) -> void:
	if _loops.has(id):
		_loop_level[id] = 0.0
		_loops[id].stop()

# ---------- music ----------

## The win jingle or the fail sting, with the music ducked under it.
func jingle(which: String) -> void:
	if _off:
		return
	played["jingle_" + which] = played.get("jingle_" + which, 0) + 1
	_jingle.stream = JINGLES[which]
	_jingle.volume_db = 0.0 if which == "win" else -3.0
	_jingle.play()
	var length: float = JINGLES[which].get_length()
	_duck_to(DUCK_JINGLE if which == "win" else DUCK_JINGLE * 0.5, 0.12, length * 0.8, 1.2)

## The music dips a little while the circle wipe closes and opens, then comes back
## (Game plays the wipe's whoosh).
func level_change() -> void:
	_duck_to(DUCK_WIPE, 0.35, 0.6, 1.0)

## Glides the music to `db`, holds it `hold` seconds, then back to normal over `back`.
func _duck_to(db: float, time: float, hold := -1.0, back := 1.0) -> void:
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_property(_music, "volume_db", db, time).set_trans(Tween.TRANS_SINE)
	if hold >= 0.0:
		_duck_tween.tween_interval(hold)
		_duck_tween.tween_property(_music, "volume_db", 0.0, back).set_trans(Tween.TRANS_SINE)

func music_playing() -> bool:
	return _music.playing

# ---------- sound on/off ----------

## The speaker button: mutes everything (Master), whatever the sliders say; unmuting
## brings back the slider levels.
func set_muted(on: bool) -> void:
	muted = on
	_apply_mute()
	if _button:
		_button.queue_redraw()
	save_settings()

## Sets a slider's volume (0..1) on the "Music" or "SFX" bus, live.
func set_volume(bus: StringName, value: float) -> void:
	value = clampf(value, 0.0, 1.0)
	if bus == &"Music":
		music_volume = value
	else:
		fx_volume = value
	_apply_volumes()

func _apply_mute() -> void:
	AudioServer.set_bus_mute(0, muted)

func _apply_volumes() -> void:
	for bus: StringName in [&"Music", &"SFX"]:
		var v := music_volume if bus == &"Music" else fx_volume
		var i := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_mute(i, v <= 0.0)
		if v > 0.0:
			AudioServer.set_bus_volume_db(i, float(_bus_base[bus]) + linear_to_db(v / VOLUME_DEFAULT))

## Saved in user://settings.cfg (never during autotests, unless one sets settings_path).
func save_settings() -> void:
	if _is_autotest() and settings_path == "user://settings.cfg":
		return
	var cfg := ConfigFile.new()
	cfg.load(settings_path)
	cfg.set_value("audio", "muted", muted)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "fx_volume", fx_volume)
	cfg.save(settings_path)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) == OK:
		muted = bool(cfg.get_value("audio", "muted", false))
		music_volume = clampf(float(cfg.get_value("audio", "music_volume", VOLUME_DEFAULT)), 0.0, 1.0)
		fx_volume = clampf(float(cfg.get_value("audio", "fx_volume", VOLUME_DEFAULT)), 0.0, 1.0)
	_apply_mute()
	_apply_volumes()
	if _button:
		_button.queue_redraw()

func _build_button() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90          # under the circle wipe (100)
	add_child(layer)
	_button = Node2D.new()
	_button.set_script(preload("res://scripts/sound_button.gd"))
	layer.add_child(_button)
	Game.screen_fitted.connect(_place_button.bind(layer))
	_place_button(layer)

## Top right corner of the real screen, also on a 4:3 iPad.
func _place_button(layer: CanvasLayer) -> void:
	layer.offset = Game.margin
	_button.position = Vector2(1856 + Game.margin.x, 66 - Game.margin.y)

## Taps on the speaker button never reach the level underneath.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _button and _button.hit(_button.get_global_mouse_position()):
			get_viewport().set_input_as_handled()
			set_muted(not muted)
			_button.bump()
