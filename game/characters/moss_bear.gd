extends CharacterRig
## Moss the bear. See characters/moss-bear.md.

const Parts := preload("res://art/rigs/moss-bear/parts.gd")

## Where Moss catches the honey pot, relative to his feet (drawing units).
const CATCH := Vector2(0, -410)
## Arms swing out and up (shoulder), forearms fold in to hold the pot (elbow).
const ARM_CATCH := 2.45
const ARM_CHUG := 2.0
const FORE_CATCH := 2.3
const FORE_CHUG := 2.8

func _init() -> void:
	slug = "moss-bear"
	origin = Vector2(260, 600)
	crop = Parts.CROP
	idle_moves = ["lick", "glance", "tap_foot", "yawn"]
	eyes = "half"          # sleepy lids are his normal look

func _build() -> void:
	var P: Dictionary = Parts.PIVOT
	add_part("Shadow", "@root", P["shadow"], "shadow")
	add_part("Breath", "", origin)
	add_part("Body", "Breath", P["body"], "body")
	add_part("Neck", "Breath", P["head"])
	add_part("Head", "Neck", P["head"], "head")
	add_part("Leaf", "Head", P["leaf"], "leaf")
	add_states("Mouth", "Head", P["mouth"], {"smile": "mouth_smile", "open": "mouth_open", "gulp": "mouth_gulp", "wince": "mouth_wince"})
	add_part("Pupils", "Head", P["pupils"], "pupils")
	add_part("LidL", "Head", P["lid_l"], "lid_l")
	add_part("LidR", "Head", P["lid_r"], "lid_r")
	add_part("EyesHappy", "Head", P["eyes_happy"], "eyes_happy")
	add_part("EyesWide", "Head", P["eyes_wide"], "eyes_wide")
	add_part("Brows", "Head", P["brows"], "brows")
	# the honey pot he catches at the end (hidden until then)
	var pot := add_part("HeldPot", "Breath", origin + CATCH)
	var s := Sprite2D.new()
	s.texture = load("res://art/honey-pot.svg")
	s.scale = Vector2.ONE * 0.45
	s.position = Vector2(0, -4) * 0.9
	pot.add_child(s)
	pot.visible = false
	for side in ["L", "R"]:
		add_part("Arm" + side, "Breath", P["arm_" + side.to_lower()], "arm_" + side.to_lower())
		add_part("Fore" + side, "Arm" + side, P["fore_" + side.to_lower()], "fore_" + side.to_lower())
	# feet stand in front of the bottom of his body
	add_part("FootL", "", P["foot_l"], "foot_l")
	add_part("FootR", "", P["foot_r"], "foot_r")
	var drips := CPUParticles2D.new()
	drips.name = "HoneyDrips"
	drips.position = Vector2(0, -350)
	drips.emitting = false
	drips.amount = 12
	drips.lifetime = 0.5
	drips.direction = Vector2(0, 1)
	drips.spread = 25
	drips.initial_velocity_min = 60
	drips.initial_velocity_max = 140
	drips.gravity = Vector2(0, 900)
	drips.scale_amount_min = 7
	drips.scale_amount_max = 12
	drips.color = Color("ffb81f")
	nodes["Breath"].add_child(drips)
	nodes["HoneyDrips"] = drips

func _build_animations() -> void:
	anim(breath, "breathe", 3.2, {
		"Breath:scale": [[1.6, Vector2(1.012, 1.025)], [3.2, Vector2.ONE]],
	}, true)
	anim(blink, "blink", 0.2, {".:blink_amount": [[0.08, 1.0]]})
	var head_y: Vector2 = nodes["Head"].position
	var brows: Vector2 = nodes["Brows"].position
	# --- idle moves ---
	anim(action, "lick", 2.6, {
		"ArmR:rotation": [[0.6, 1.95], [0.85, 1.82], [1.1, 1.95], [1.35, 1.82], [1.6, 1.95], [2.1, 0.0]],
		"ForeR:rotation": [[0.6, -0.5], [1.6, -0.5], [2.1, 0.0]],
		".:mouth": [[0.0, "smile"], [0.55, "open"], [1.7, "smile"]],
		"Mouth:scale": [[0.6, Vector2.ONE], [0.85, Vector2(1, 1.25)], [1.1, Vector2.ONE], [1.35, Vector2(1, 1.25)], [1.6, Vector2.ONE]],
		"Head:rotation": [[0.6, 0.06], [1.8, 0.06]],
		".:look": [[0.5, Vector2(0.6, 0.6)], [1.8, Vector2(0.6, 0.6)]],
		"Leaf:rotation": [[1.0, 0.15], [1.5, -0.05]],
		"sfx": [[0.72, "moss_lick"], [1.22, "moss_lick"]],
	})
	anim(action, "glance", 3.0, {
		".:look": [[0.4, Vector2(-1, -0.7)], [1.2, Vector2(-1, -0.7)], [1.7, Vector2(1, -0.7)], [2.4, Vector2(1, -0.7)]],
		"Head:rotation": [[0.4, -0.05], [1.2, -0.05], [1.7, 0.05], [2.4, 0.05]],
	})
	var tap := []
	for i in 4:
		tap.append([0.2 + i * 0.3, -0.2])
		tap.append([0.35 + i * 0.3, 0.0])
	var taps := []
	for i in 4:
		taps.append([0.3 + i * 0.3, "moss_tap"])   # the foot lands
	anim(action, "tap_foot", 1.8, {
		"FootR:rotation": tap,
		"sfx": taps,
		".:look": [[0.3, Vector2(0.8, -0.3)], [1.4, Vector2(0.8, -0.3)]],
		"Head:rotation": [[0.3, 0.04], [1.4, 0.04]],
		"Brows:position": [[0.3, brows + Vector2(0, 6)], [1.4, brows + Vector2(0, 6)]],
	})
	anim(action, "yawn", 2.8, {
		".:mouth": [[0.0, "smile"], [0.5, "open"], [2.0, "smile"]],
		"Mouth:scale": [[0.5, Vector2(0.7, 0.6)], [0.8, Vector2(1.1, 1.45)], [1.6, Vector2(1.1, 1.45)], [2.0, Vector2(0.8, 0.7)], [2.2, Vector2.ONE]],
		"Head:rotation": [[0.8, -0.09], [1.6, -0.09]],
		"Head:position": [[0.8, head_y + Vector2(0, -10)], [1.6, head_y + Vector2(0, -10)]],
		"ArmL:rotation": [[0.8, 0.55], [1.6, 0.55]],
		"ArmR:rotation": [[0.8, -0.55], [1.6, -0.55]],
		".:look": [[0.6, Vector2(0, -1)], [1.8, Vector2(0, -1)]],
		"Leaf:rotation": [[1.0, -0.2], [1.8, 0.1]],
		"sfx": [[0.45, "moss_yawn"]],
	})
	# --- reactions ---
	anim(action, "shrug", 1.4, {
		"Rig:scale": [[0.2, Vector2(1.05, 0.95)], [1.0, Vector2(1.05, 0.95)]],
		"ArmL:rotation": [[0.25, 0.7], [1.0, 0.7]],
		"ArmR:rotation": [[0.25, -0.7], [1.0, -0.7]],
		"Head:rotation": [[0.3, -0.12], [0.65, 0.12], [1.0, 0.0]],
		"Brows:position": [[0.3, brows + Vector2(0, -10)], [1.0, brows + Vector2(0, -10)]],
		".:look": [[0.3, Vector2(0, -1)], [1.0, Vector2(0, -1)]],
		".:mouth": [[0.0, "smile"], [0.2, "wince"], [1.1, "smile"]],
		".:eyes": [[0.0, "half"], [0.2, "open"], [1.1, "half"]],
		"ForeL:rotation": [[0.25, 0.5], [1.0, 0.5]],
		"ForeR:rotation": [[0.25, -0.5], [1.0, -0.5]],
		"sfx": [[0.2, "moss_hmm"]],
	})
	# catch the pot, drink it all, put it down, pat belly, happy face (about 3.8 s)
	var pot_catch := CATCH
	var pot_chug := Vector2(20, -385)   # tipped, its rim at his mouth: face stays visible
	var pot_down := Vector2(195, -42)
	var gulps := [[0.3, Vector2.ONE], [0.4, Vector2(1.07, 0.9)], [0.6, Vector2.ONE]]
	for i in 3:
		gulps.append([1.1 + i * 0.35, Vector2(0.97, 1.045)])
		gulps.append([1.28 + i * 0.35, Vector2(1.02, 0.97)])
	gulps.append([2.25, Vector2.ONE])
	anim(action, "catch_eat", 3.8, {
		"ArmL:rotation": [[0.25, ARM_CATCH], [0.6, ARM_CATCH], [0.95, ARM_CHUG], [2.15, ARM_CHUG], [2.6, 0.0]],
		"ArmR:rotation": [[0.25, -ARM_CATCH], [0.6, -ARM_CATCH], [0.95, -ARM_CHUG], [2.15, -ARM_CHUG], [2.6, 0.0],
			[2.75, 0.3], [2.9, 0.0], [3.05, 0.3], [3.2, 0.0], [3.35, 0.3], [3.5, 0.0]],
		"ForeL:rotation": [[0.25, FORE_CATCH], [0.6, FORE_CATCH], [0.95, FORE_CHUG], [2.15, FORE_CHUG], [2.6, 0.0]],
		"ForeR:rotation": [[0.25, -FORE_CATCH], [0.6, -FORE_CATCH], [0.95, -FORE_CHUG], [2.15, -FORE_CHUG], [2.6, 0.0]],
		"HeldPot:visible": [[0.0, false], [0.24, true]],
		"HeldPot:position": [[0.25, pot_catch], [0.6, pot_catch], [0.95, pot_chug], [2.15, pot_chug], [2.4, pot_catch], [2.75, pot_down]],
		"HeldPot:rotation": [[0.6, 0.0], [0.95, -2.3], [2.15, -2.3], [2.45, 0.0]],
		"Rig:scale": gulps,
		"Head:position": [[0.6, head_y], [0.95, head_y + Vector2(0, -12)], [2.15, head_y + Vector2(0, -12)], [2.5, head_y]],
		"Head:rotation": [[0.6, 0.0], [0.95, -0.1], [1.6, -0.06], [2.15, -0.1], [2.5, 0.0], [2.8, 0.0], [3.1, 0.05], [3.5, -0.03], [3.8, 0.0]],
		".:mouth": [[0.0, "smile"], [0.2, "open"], [0.9, "gulp"], [2.2, "smile"], [2.7, "open"]],
		".:eyes": [[0.0, "half"], [0.2, "wide"], [0.6, "half"], [0.95, "happy"], [2.2, "half"], [2.7, "happy"]],
		"Mouth:scale": [[0.9, Vector2.ONE], [1.05, Vector2(1.2, 1.3)], [1.2, Vector2(0.9, 0.85)], [1.4, Vector2(1.2, 1.3)],
			[1.6, Vector2(0.9, 0.85)], [1.8, Vector2(1.2, 1.3)], [2.15, Vector2.ONE]],
		"HoneyDrips:emitting": [[0.0, false], [0.95, true], [2.1, false]],
		".:look": [[0.2, Vector2(0, -1)], [2.4, Vector2(0, -1)], [2.7, Vector2.ZERO]],
		"Leaf:rotation": [[0.4, 0.25], [0.8, -0.15], [1.2, 0.0], [3.0, 0.2], [3.4, -0.1], [3.8, 0.0]],
		# catch, glug-gulp three times while he chugs, set the pot down, mmm, pat-pat-pat
		"sfx": [[0.2, "moss_catch"], [0.95, "honey_glug"], [1.1, "moss_gulp"], [1.3, "honey_glug"], [1.45, "moss_gulp"],
			[1.65, "honey_glug"], [1.8, "moss_gulp"], [2.72, "pot_clink"], [2.75, "moss_yum"],
			[2.9, "moss_pat"], [3.2, "moss_pat"], [3.5, "moss_pat"]],
	}, false, false)

## Point in the world where the falling pot should go to be caught.
func catch_point_global() -> Vector2:
	return to_global(CATCH)

func do_shrug() -> void:
	react("shrug", true)

## After the chug Moss doesn't always say the same thing: a burp, "nom nom nom" or
## "mm-YUM!", picked at random, never the same one twice in a row (also across levels).
## The eat animation's track names "moss_yum"; this swaps in the pick.
static var _last_after_chug := -1

func _sfx(id: String) -> void:
	if id != "moss_yum":
		super(id)
		return
	var pick := randi() % 3
	if pick == _last_after_chug:
		pick = (pick + 1 + randi() % 2) % 3
	_last_after_chug = pick
	match pick:
		0:
			Audio.play("moss_burp")
		1:
			Audio.play("moss_nom")
		_:
			Audio.play("moss_yum")

func catch_and_eat() -> void:
	clear_look()
	react("catch_eat")
