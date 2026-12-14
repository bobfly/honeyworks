extends Node
## Memory soak test: plays both levels over and over the way a child would and
## checks that nothing piles up.
##   godot --headless --path game --fixed-fps 60 -- --autotest=soak [--soak-cycles=50]
## One cycle: level 01 miss, retry with the plank, win, next button ->
## level 02 miss with one piece, add the other, win, next button ->
## level 03 miss with one plank, add the other, win, next button ->
## level 04 miss with one piece, add the other, win, next button ->
## levels 05 and 06 the same way (06 ends with play again) ->
## level 06 again, quick win, house button -> title screen: Settings, move both
## sliders, back, New game, yes -> level 01.
## Every time a level opens it logs the object counts; it passes only if the counts
## settle (no upward trend from the early cycles to the last) and orphans stay at 0.
## Sound effects are stopped before each count (Audio.quiet_fx()), and each screen is
## judged by the LOWEST count in an early window of cycles against the lowest in the
## last cycles: what is alive at a given moment (an idle timer, a blink) moves a single
## count by a few objects either way, but a leak lifts the floor.

const SETTLE_FRAMES := 30
## Allowed drift between the early floor and the late floor: 10 objects and 80 KB of
## static memory. With four levels the counts jitter by up to ~10 objects from run to
## run (timing, Moss's random sound); a 150-cycle run showed the floors flat
## (2057 -> 2059 objects on level 01, 97.68 -> 97.68 MB). A leak of 1 object or 3 KB per
## cycle still crosses this within the 36 cycles between the windows.
const OBJECT_SLACK := 10
const MEM_SLACK_MB := 0.08

var cycles := 50
## "L1".."L6"/"L6b"/"T" -> {early, last, peak}: the floors (lowest counts) of the two
## windows. Only these few are kept: storing every sample would itself grow memory
## and hide (or fake) a leak.
var _samples := {}
const EARLY_FROM := 3    # the early window starts after first-time caches have filled
const WINDOW := 12       # cycles in each window (wider = steadier floors)
var _errors: Array[String] = []

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--soak-cycles="):
			cycles = maxi(1, int(a.get_slice("=", 1)))
	_run.call_deferred()

var _audio_children := 0

func _run() -> void:
	var started := Time.get_ticks_msec()
	_audio_children = Audio.get_child_count()
	for c in range(1, cycles + 1):
		# level 01: miss, retry, win, next
		var l1 := await _level_opened("L1", c)
		await _miss_then_win(l1, c)
		l1.press_again()
		# level 02: miss with one piece, add the other, win, next
		var l2 := await _level_opened("L2", c)
		await _miss_then_win(l2, c)
		l2.press_again()
		# level 03: miss with one plank, add the other, win, next
		var l3 := await _level_opened("L3", c)
		await _miss_then_win(l3, c)
		l3.press_again()
		# level 04: miss with one piece, add the other, win, next
		var l4 := await _level_opened("L4", c)
		await _miss_then_win(l4, c)
		l4.press_again()
		# level 05: miss without the plank, add it, win, next
		var l5 := await _level_opened("L5", c)
		await _miss_then_win(l5, c)
		l5.press_again()
		# level 06: miss with one piece, add the other, win, play again
		var l6 := await _level_opened("L6", c)
		await _miss_then_win(l6, c)
		l6.press_again()
		# level 06 replayed: straight win, then the house button
		var l6b := await _level_opened("L6b", c)
		await _place(l6b, l6b.soak_pieces())
		l6b.press_go()
		await _run_over(l6b)
		_expect(l6b.state == LevelBase.State.WON, "cycle %d L6 replay won" % c)
		await _until(func(): return l6b.home_button.visible, 10.0)
		l6b.press_home()
		# title screen: open Settings, move both sliders, back; New game, yes -> level 01
		var t := await _title_opened(c)
		t.open_settings()
		await _frames(20)
		for sl in [t.music_slider, t.fx_slider]:
			sl.grab(sl.to_global(sl.knob_pos()))
			sl.drag_to(sl.to_global(Vector2(sl.TRACK_X + 0.4 * sl.TRACK_LEN, 0)))
			await _frames(5)
			sl.drag_to(sl.to_global(Vector2(sl.TRACK_X + Audio.VOLUME_DEFAULT * sl.TRACK_LEN, 0)))
			sl.release()
		await _frames(10)
		t.go_back()
		t.press_new()
		_expect(t.confirm.visible, "cycle %d: New game with progress asks first" % c)
		t.answer(true)
		if not _errors.is_empty():
			break
	# the final New game opens level 01 once more: one last sample
	await _level_opened("L1", cycles + 1)
	_finish(Time.get_ticks_msec() - started)

## Waits for the level change, lets it settle, then counts.
func _level_opened(tag: String, cycle: int) -> LevelBase:
	await _until(func(): return not Game.busy and get_tree().current_scene is LevelBase, 30.0)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	await Audio.quiet_fx()
	_sample(tag, cycle)
	return get_tree().current_scene

## The lowest of each count seen so far in a window.
func _floor(low: Dictionary, s: Dictionary) -> Dictionary:
	if low.is_empty():
		return s.duplicate()
	var out := {}
	for k in s:
		out[k] = minf(low[k], s[k]) if k == "mem" else mini(low[k], s[k])
	return out

func _sample(tag: String, cycle: int) -> void:
	var s := {
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"mem": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
	}
	if not _samples.has(tag):
		_samples[tag] = {"early": {}, "last": {}, "peak": s.objects, "count": 0}
	var rec: Dictionary = _samples[tag]
	rec.count += 1
	if cycle >= EARLY_FROM and cycle < EARLY_FROM + WINDOW:
		rec.early = _floor(rec.early, s)
	if cycle > cycles - WINDOW and cycle <= cycles:
		rec.last = _floor(rec.last, s)
	rec.peak = maxi(rec.peak, s.objects)
	print("SOAK cycle=%d level=%s objects=%d nodes=%d orphans=%d resources=%d mem_mb=%.2f" % [
		cycle, tag, s.objects, s.nodes, s.orphans, s.resources, s.mem])
	_expect(s.orphans == 0, "cycle %d %s orphan nodes = %d" % [cycle, tag, s.orphans])

## Waits for the title screen, lets it settle, then counts.
func _title_opened(cycle: int) -> Node:
	await _until(func(): return (not Game.busy and get_tree().current_scene != null
		and get_tree().current_scene.has_method("press_new")), 30.0)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	await Audio.quiet_fx()
	_sample("T", cycle)
	return get_tree().current_scene

## A run with a piece missing (a miss and the automatic reset), then the full machine.
func _miss_then_win(lvl: LevelBase, cycle: int) -> void:
	var pieces := lvl.soak_pieces()
	var missing := cycle % pieces.size()   # levels 02-04 alternate which piece is left out
	var first := pieces.duplicate()
	first.remove_at(missing)
	await _place(lvl, first)
	lvl.start_run()
	await _run_over(lvl)
	_expect(lvl.state != LevelBase.State.WON, "cycle %d level %d: missing piece still won" % [cycle, lvl.level_number])
	await _until(func(): return lvl.state == LevelBase.State.EDIT, 10.0)
	await _place(lvl, [pieces[missing]])
	lvl.press_go()
	await _run_over(lvl)
	_expect(lvl.state == LevelBase.State.WON, "cycle %d level %d: full machine won" % [cycle, lvl.level_number])
	await _until(func(): return lvl.again_button.visible, 10.0)

func _place(lvl: LevelBase, pairs: Array) -> void:
	for pair in pairs:
		lvl.test_drop(pair[0], pair[1])
		await _frames(30)

func _run_over(lvl: LevelBase) -> void:
	await _until(func(): return lvl.state != LevelBase.State.RUNNING, 20.0)

func _until(cond: Callable, limit_s: float) -> void:
	var frames := int(limit_s * 60.0)
	while frames > 0 and not cond.call():
		await get_tree().process_frame
		frames -= 1
	if frames <= 0:
		_expect(false, "timed out after %.0f s" % limit_s)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _expect(ok: bool, what: String) -> void:
	if not ok:
		_errors.append(what)
		print("SOAK FAIL ", what)

func _finish(ms: int) -> void:
	for tag in _samples:
		var rec: Dictionary = _samples[tag]
		if rec.early.is_empty() or rec.last.is_empty():
			continue
		var early: Dictionary = rec.early
		var last: Dictionary = rec.last
		var peak: int = rec.peak
		print("SOAK %s: objects early=%d last=%d peak=%d | nodes %d -> %d | resources %d -> %d | mem %.2f -> %.2f MB" % [
			tag, early.objects, last.objects, peak, early.nodes, last.nodes,
			early.resources, last.resources, early.mem, last.mem])
		for key in ["objects", "nodes", "resources"]:
			_expect(last[key] <= early[key] + OBJECT_SLACK, "%s %s grew %d -> %d" % [tag, key, early[key], last[key]])
		_expect(last.mem <= early.mem + MEM_SLACK_MB, "%s static memory grew %.2f -> %.2f MB" % [tag, early.mem, last.mem])
	var heard := ["ui_wipe", "ui_tap", "ui_again", "ui_go", "piece_snap", "jingle_win", "jingle_fail", "tail_boing", "moss_gulp"]
	var silent := heard.filter(func(id): return not Audio.played.has(id))
	_expect(silent.is_empty(), "level changes and buttons made no sound: %s" % [silent])
	var pool_ok := Audio.get_child_count() == _audio_children
	_expect(pool_ok, "audio players grew %d -> %d" % [_audio_children, Audio.get_child_count()])
	print("SOAK audio: players %d -> %d, sound calls %d" % [_audio_children, Audio.get_child_count(),
		Audio.played.values().reduce(func(a, b): return a + b, 0)])
	var ok := _errors.is_empty()
	print("AUTOTEST %s mode=soak cycles=%d wall_s=%.1f" % ["PASS" if ok else "FAIL", cycles, ms / 1000.0])
	Game.quit(0 if ok else 1)
