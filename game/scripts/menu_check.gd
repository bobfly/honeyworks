extends Node
## The title screen check:
##   godot --headless --path game -- --autotest=menu
## Fresh data: no Continue; New game goes straight to level 01. After a level-01 win the
## house button leads to the title; Continue opens the level picker (level 01 starred, 02
## picked, 03 locked and only wiggles); a card opens its level, back goes to the title.
## New game with progress asks first: the cross keeps the progress, the check resets it
## and opens level 01. Back goes level -> title, closes Settings, asks to exit. The
## sliders change the bus volumes live and are still there after a reload; the speaker
## mute overrides them. Exit (confirmed) asks the app to close.
## Progress is never saved during autotests; the volume test uses its own settings file.

const TEST_SETTINGS := "user://settings-menu-test.cfg"

var _checks := []

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var t := await _title()
	_check("fresh data: no Continue button", t.continue_button == null)
	_check("fresh data: New game is the big green button", t.new_button.visible and t.new_button.tone == "green")
	_check("Settings (gear) and Exit (door) buttons", t.settings_button.icon == "gear" and t.exit_button.icon == "door")
	t.press_new()
	_check("New game with no progress asks nothing", not t.confirm.visible)
	var l1 := await _level(1)
	_check("New game opens level 01", l1 != null)
	_check("the level has a small house button in the corner", l1.corner_home.visible)

	# win level 01, then the corner house goes to the title
	for pair in l1.soak_pieces():
		l1.test_drop(pair[0], pair[1])
	await _frames(30)
	l1.press_go()
	await _until(func(): return l1.state == LevelBase.State.WON, 20.0)
	_check("level 01 won", l1.state == LevelBase.State.WON)
	l1.press_title(l1.corner_home)
	t = await _title()
	_check("after a level-01 win: Continue shows, with no dots", t.continue_button != null and t.continue_button.dots == 0)
	_check("after a win: New game is the second (orange) button", t.new_button.tone == "orange")
	t.press_continue()
	var pk := await _picker()
	_check("Continue opens the level picker, a card for every level", pk != null and pk.cards.size() == Game.LEVELS.size())
	_check("level 01 wears a star, level 02 is picked, level 03 is locked", pk.cards[0].won and not pk.cards[0].locked
		and pk.cards[1].picked and not pk.cards[1].won and not pk.cards[1].locked and pk.cards[2].locked)
	pk.press_card(3)
	await _frames(10)
	_check("a locked card only wiggles", get_tree().current_scene == pk and not Game.busy)
	if pk.pages > 1:
		_check("past 20 levels: the beginner meadow shows first, with a next arrow and a dot per meadow",
			pk.page == 0 and pk.next_button.visible and not pk.prev_button.visible and pk.dots.size() == pk.pages)
		pk.turn_page(1)
		await get_tree().create_timer(0.7).timeout
		_check("the arrow slides to the medium meadow (orange arrow back)", pk.page == 1 and absf(pk.strip.position.x + 1920.0) < 1.0
			and pk.prev_button.visible and pk.dots[1].current)
		pk.turn_page(-1)
		await get_tree().create_timer(0.7).timeout
		_check("and back again", pk.page == 0 and absf(pk.strip.position.x) < 1.0)
	await _back()
	t = await _title()
	_check("back from the picker goes to the title", t != null)
	t.press_continue()
	pk = await _picker()
	pk.press_card(1)
	var l1b := await _level(1)
	_check("a won level can be played again from the picker", l1b != null)
	l1b.press_title(l1b.corner_home)
	t = await _title()
	t.press_continue()
	pk = await _picker()
	pk.press_card(2)
	var l2 := await _level(2)
	_check("the picked card opens level 02", l2 != null)

	# back from a level: the title
	await _back()
	t = await _title()
	_check("back from a level goes to the title", t != null)

	# New game with progress: asks first
	t.press_new()
	_check("New game with progress asks first (start over?)", t.confirm.visible and t.asking == "new")
	t.answer(false)
	await _frames(5)
	_check("the cross keeps the progress and stays on the title", not t.confirm.visible
		and Game.unlocked == 2 and get_tree().current_scene == t)
	t.press_new()
	t.answer(true)
	l1 = await _level(1)
	_check("the check resets the progress and opens level 01", l1 != null and Game.unlocked == 1)
	await _back()
	t = await _title()

	# settings: sliders change the buses live, persist, mute overrides
	Audio.settings_path = TEST_SETTINGS
	t.open_settings()
	_check("the gear opens Settings with two sliders", t.settings.visible and t.music_slider.visible and t.fx_slider.visible)
	var music_bus := AudioServer.get_bus_index(&"Music")
	var sfx_bus := AudioServer.get_bus_index(&"SFX")
	var base_music: float = Audio._bus_base[&"Music"]
	_drag(t.music_slider, 0.3)
	var want := base_music + linear_to_db(0.3 / Audio.VOLUME_DEFAULT)
	_check("music slider at 30%% sets the Music bus to %.1f dB" % want, absf(AudioServer.get_bus_volume_db(music_bus) - want) < 0.6
		and not AudioServer.is_bus_mute(music_bus))
	_drag(t.music_slider, 1.0)
	_check("music slider at the top is louder than the default", AudioServer.get_bus_volume_db(music_bus) > base_music + 2.0)
	_drag(t.music_slider, 0.3)
	_drag(t.fx_slider, 0.0)
	_check("FX slider at the left end silences the SFX bus", AudioServer.is_bus_mute(sfx_bus))
	Audio.set_muted(true)
	_check("the speaker button mutes everything over the sliders", AudioServer.is_bus_mute(0))
	Audio.set_muted(false)
	_check("unmuting brings back the slider levels", not AudioServer.is_bus_mute(0) and AudioServer.is_bus_mute(sfx_bus)
		and absf(Audio.music_volume - 0.3) < 0.03)
	# reload: set other values, then load the file back
	Audio.set_volume(&"Music", Audio.VOLUME_DEFAULT)
	Audio.set_volume(&"SFX", Audio.VOLUME_DEFAULT)
	Audio.load_settings()
	_check("slider levels persist after a reload (music %.2f, fx %.2f)" % [Audio.music_volume, Audio.fx_volume],
		absf(Audio.music_volume - 0.3) < 0.03 and Audio.fx_volume == 0.0 and AudioServer.is_bus_mute(sfx_bus))
	await _back()
	_check("back closes Settings", not t.settings.visible)
	Audio.set_volume(&"Music", Audio.VOLUME_DEFAULT)
	Audio.set_volume(&"SFX", Audio.VOLUME_DEFAULT)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS))
	Audio.settings_path = "user://settings.cfg"

	# back on the title asks to exit; Exit asks too
	await _back()
	_check("back on the title asks to exit", t.confirm.visible and t.asking == "exit")
	await _back()
	_check("back again closes the question", not t.confirm.visible)
	t.press_exit()
	_check("the door asks to exit", t.confirm.visible and t.asking == "exit")
	t.answer(true)
	_check("the check closes the app (quit requested)", Game.exit_requested)
	_finish()

## Waits for the title screen to be open and settled.
func _title() -> Node2D:
	await _until(func(): return (not Game.busy and get_tree().current_scene != null
		and get_tree().current_scene.has_method("press_new")), 10.0)
	await _frames(10)
	return get_tree().current_scene

func _picker() -> Node2D:
	await _until(func(): return (not Game.busy and get_tree().current_scene != null
		and get_tree().current_scene.has_method("press_card")), 10.0)
	await _frames(10)
	var s := get_tree().current_scene
	return s if s.has_method("press_card") else null

func _level(n: int) -> LevelBase:
	await _until(func(): return (not Game.busy and get_tree().current_scene is LevelBase
		and get_tree().current_scene.level_number == n), 10.0)
	await _frames(10)
	var s := get_tree().current_scene
	return s if s is LevelBase else null

## The back gesture (spaced out: two presses closer than 0.3 s count as one).
func _back() -> void:
	await Delay.on(self, 0.35)
	Game.go_back()
	await _frames(5)

## Drags a slider's knob to `v` as a finger would.
func _drag(s: Node2D, v: float) -> void:
	var p: Vector2 = s.to_global(Vector2(s.TRACK_X + v * s.TRACK_LEN, 0))
	s.grab(s.to_global(s.knob_pos()))
	s.drag_to(p)
	s.release()

func _until(cond: Callable, limit_s: float) -> void:
	var frames := int(limit_s * 60.0)
	while frames > 0 and not cond.call():
		await get_tree().process_frame
		frames -= 1
	if frames <= 0:
		_check("timed out after %.0f s" % limit_s, false)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _check(what: String, ok: bool) -> void:
	_checks.append([what, ok])

func _finish() -> void:
	var ok := true
	for c in _checks:
		print("  %s %s" % ["ok  " if c[1] else "FAIL", c[0]])
		ok = ok and c[1]
	print("AUTOTEST %s mode=menu" % ("PASS" if ok else "FAIL"))
	Game.quit(0 if ok else 1)
