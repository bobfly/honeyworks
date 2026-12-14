extends Node
## The audio check: every scripted event has a sound hooked up, and every sound is used.
##   godot --headless --path game -- --autotest=audio
## It checks:
##  - the Music and SFX buses exist; the music plays on Music, looping; FX play on SFX
##  - every sound in Audio.BANK loads (and the rolling loop loops)
##  - every animation of Moss and Pip (idle moves and reactions, Pip's cue shot too)
##    plays at least one sound, unless it is listed in SILENT with the reason
##  - every sound id the code or the animations play exists in Audio.BANK, and every
##    sound in Audio.BANK is played from somewhere (no forgotten files)
## The level autotests (solve, fail, solve2, ...) and the soak test also check that the
## events of a real run actually made their sounds (LevelBase.check_sounds()).

## Animations that are silent on purpose.
const SILENT := {
	"glance": "Moss only moves his eyes",
	"peek": "Pip only moves his eyes",
	"happy_dance": "loops for the whole win screen; Pip cheers once from do_happy_dance()",
	"RESET": "the rest pose",
}
const CODE_DIRS := ["res://scripts", "res://characters"]

var _checks := []

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	await _until_level()
	var lvl: LevelBase = get_tree().current_scene
	_check("bus 'Music' exists", AudioServer.get_bus_index(&"Music") > 0)
	_check("bus 'SFX' exists", AudioServer.get_bus_index(&"SFX") > 0)
	_check("music plays on the Music bus", Audio._music.bus == &"Music" and Audio._music.playing)
	_check("music loops", (Audio._music.stream as AudioStreamOggVorbis).loop)
	_check("all FX players are on the SFX bus", Audio._pool.all(func(p): return p.bus == &"SFX"))
	_check("jingles play on the SFX bus", Audio._jingle.bus == &"SFX")
	var missing := []
	for id: String in Audio.BANK:
		if not (Audio._streams.get(id) is AudioStream):
			missing.append(id)
	_check("every sound in the bank loads %s" % [missing if missing else ""], missing.is_empty())
	var roll: AudioStreamWAV = Audio._streams["ball_roll"]
	_check("the rolling sound loops", roll.loop_mode == AudioStreamWAV.LOOP_FORWARD and roll.loop_end > 0)

	# --- animations ---
	var used := {}
	var quiet := []
	for rig: CharacterRig in [lvl.moss, lvl.pip]:
		for a in rig.action.get_animation_list():
			var ids := rig.sounds_of(a)
			for id in ids:
				used[id] = "%s:%s" % [rig.slug, a]
			if ids.is_empty() and not SILENT.has(String(a)):
				quiet.append("%s:%s" % [rig.slug, a])
	_check("every character animation has a sound (or a reason to be silent) %s" % [quiet if quiet else ""], quiet.is_empty())

	# --- Moss's after-chug sound: a random one of three, never the same twice in a row ---
	var picks := []
	for i in 30:
		lvl.moss._sfx("moss_yum")
		picks.append(lvl.moss._last_after_chug)
	var repeats := 0
	for i in range(1, picks.size()):
		if picks[i] == picks[i - 1]:
			repeats += 1
	_check("after the chug Moss burps, nom-noms or yums at random, never twice the same in a row",
		picks.has(0) and picks.has(1) and picks.has(2) and repeats == 0)

	# --- code ---
	var re := RegEx.create_from_string("Audio\\.(?:play|loop|stop_loop)(?:\\.bind)?\\(\"([a-z0-9_]+)\"")
	for dir in CODE_DIRS:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd") or f == "audio_check.gd":
				continue
			var src := FileAccess.get_file_as_string(dir.path_join(f))
			for m in re.search_all(src):
				used[m.get_string(1)] = f
	var unknown := used.keys().filter(func(id): return not Audio.BANK.has(id))
	_check("every sound the game plays is in the bank %s" % [unknown if unknown else ""], unknown.is_empty())
	var unused := Audio.BANK.keys().filter(func(id): return not used.has(id))
	_check("every sound in the bank is played somewhere %s" % [unused if unused else ""], unused.is_empty())

	# --- the pool never grows ---
	var before := Audio.get_child_count()
	for i in 60:
		Audio.play(Audio.BANK.keys()[i % Audio.BANK.size()])
	for i in 20:
		Audio.play("pip_gnaw")
	var gnaws := 0
	for i in Audio._pool.size():
		if Audio._pool[i].playing and Audio._owner_id[i] == "pip_gnaw":
			gnaws += 1
	_check("60 sounds at once reuse the pool (no new players)", Audio.get_child_count() == before)
	_check("a sound never plays more voices than its limit (pip_gnaw: %d)" % gnaws, gnaws <= int(Audio.BANK["pip_gnaw"].get("max", 2)))
	_finish()

func _until_level() -> void:
	while not (get_tree().current_scene is LevelBase) or Game.busy:
		await get_tree().process_frame
	for i in 10:
		await get_tree().process_frame

func _check(what: String, ok: bool) -> void:
	_checks.append([what, ok])

func _finish() -> void:
	var ok := true
	for c in _checks:
		print("  %s %s" % ["ok  " if c[1] else "FAIL", c[0]])
		ok = ok and c[1]
	print("AUTOTEST %s mode=audio" % ("PASS" if ok else "FAIL"))
	Game.quit(0 if ok else 1)
