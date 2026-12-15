extends "res://scripts/menu_check.gd"
## The dice meadow check:
##   godot --headless --path game -- --autotest=dicecheck
## The picker's last meadow has the die and a card with the dealt level's picture. The
## die deals another level; the card plays it; a win stars it, and the big button after
## the win deals the next one. The house leads to the title, and Continue opens the
## picker on the dice meadow again, the tally counting one win.

func _run() -> void:
	Game.played = true
	await _title()
	Game.goto_picker()
	var pk := await _picker()
	_check("the picker has a dice meadow after the three meadows", pk != null and pk.dice_page == 3 and pk.pages == 4)
	pk.show_page(pk.dice_page, false)
	var first := Game.dice_pick
	_check("a level is dealt already, its picture on the card", first in Game.deck() and pk.dice_card.thumb != null)
	pk.roll_dice()
	await _until(func(): return not pk._rolling, 5.0)
	_check("the die deals another level, with its picture", Game.dice_pick != first and Game.dice_pick in Game.deck()
		and pk.dice_card.thumb == pk.dice_thumb(Game.dice_pick))
	var dealt := Game.dice_pick
	pk.play_dealt()
	var lv := await _data_level()
	_check("the card plays the dealt level", lv != null and Game.data_level == dealt and Game.in_dice)
	await get_tree().create_timer(0.5).timeout
	for p in lv.needed:
		lv.test_drop(p, p.goal_pos + Vector2(-30, 40), p.right_facing)
		await get_tree().create_timer(0.3).timeout
	lv.press_go()
	await _until(func(): return lv.state == LevelBase.State.WON, 25.0)
	_check("it can be won", lv.state == LevelBase.State.WON)
	_check("a win stars it", dealt in Game.dice_won and Game.dice_pick == "")
	await _until(func(): return lv.again_button.visible, 10.0)
	_check("the big button after a win is 'next'", lv.again_button.icon == "next")
	lv.press_again()
	await _until(func(): return Game.busy, 2.0)
	var lv2 := await _data_level()
	_check("next deals and plays another made level", lv2 != null and lv2 != lv and Game.data_level != dealt
		and Game.data_level == Game.dice_pick)
	lv2.press_title(lv2.corner_home)
	var t := await _title()
	t.press_continue()
	pk = await _picker()
	_check("Continue opens the picker on the dice meadow", pk != null and pk.page == pk.dice_page)
	_check("the star tally counts one win", pk.tally.count == 1)
	_finish()

func _data_level() -> DataLevel:
	await _until(func(): return (not Game.busy and get_tree().current_scene is DataLevel), 10.0)
	await _frames(10)
	var s := get_tree().current_scene
	return s if s is DataLevel else null

func _finish() -> void:
	var ok := true
	for c in _checks:
		print("  %s %s" % ["ok  " if c[1] else "FAIL", c[0]])
		ok = ok and c[1]
	print("AUTOTEST %s mode=dicecheck" % ("PASS" if ok else "FAIL"))
	Game.quit(0 if ok else 1)
