extends CharacterRig
## Pip the beaver. See characters/pip-beaver.md.

const Parts := preload("res://art/rigs/pip-beaver/parts.gd")

func _init() -> void:
	slug = "pip-beaver"
	origin = Vector2(260, 520)
	crop = Parts.CROP
	idle_moves = ["gnaw", "tail_slap", "push_hat", "peek"]
	eye_range = Vector2(7, 6)

func _build() -> void:
	var P: Dictionary = Parts.PIVOT
	add_part("Shadow", "@root", P["shadow"], "shadow")
	add_part("Tail", "", P["tail"], "tail")
	add_part("Feet", "", P["feet"], "feet")
	add_part("Breath", "", origin)
	add_part("Body", "Breath", P["body"], "body")
	add_part("Neck", "Breath", P["head"])
	add_part("Head", "Neck", P["head"], "head")
	add_states("Mouth", "Head", P["mouth"], {"smile": "mouth_smile", "open": "mouth_open", "gulp": "mouth_gulp", "wince": "mouth_wince"})
	add_part("Teeth", "Head", P["teeth"], "teeth")
	add_part("Pupils", "Head", P["pupils"], "pupils")
	add_part("LidL", "Head", P["lid_l"], "lid_l")
	add_part("LidR", "Head", P["lid_r"], "lid_r")
	add_part("EyesHappy", "Head", P["eyes_happy"], "eyes_happy")
	add_part("EyesWide", "Head", P["eyes_wide"], "eyes_wide")
	add_part("Brows", "Head", P["brows"], "brows")
	add_part("Hat", "Head", P["hat"], "hat")
	add_part("Stick", "Breath", P["stick"], "stick")
	# real arms: shoulder -> elbow -> paw; _process() keeps the paws on the stick
	for side in ["L", "R"]:
		add_part("Arm" + side, "Breath", P["arm_" + side.to_lower()], "arm_" + side.to_lower())
		add_part("Fore" + side, "Arm" + side, P["fore_" + side.to_lower()], "fore_" + side.to_lower())
	add_part("Chips", "Breath", P["chips"], "chips")

## Two-bone arms: each paw stays on its grip on the stick, the elbows bend outwards.
## If the stick goes further than the arms reach, the forearm stretches (cartoon style).
func _process(delta: float) -> void:
	super(delta)
	var stick: Node2D = nodes["Stick"]
	for side in ["L", "R"]:
		var upper: Node2D = nodes["Arm" + side]
		var fore: Node2D = nodes["Fore" + side]
		var grip: Vector2 = Parts.GRIP_L if side == "L" else Parts.GRIP_R
		var target: Vector2 = (upper.get_parent() as Node2D).to_local(stick.to_global(grip))
		var d: Vector2 = target - upper.position
		var dist: float = d.length()
		var base: float = d.angle()
		var bend := 1.0 if side == "L" else -1.0
		if dist >= Parts.UPPER + Parts.FOREARM:
			upper.rotation = base
			fore.rotation = 0.0
			fore.scale.x = (dist - Parts.UPPER) / Parts.FOREARM
		else:
			dist = maxf(dist, absf(Parts.UPPER - Parts.FOREARM) + 1.0)
			var a: float = acos(clampf((Parts.UPPER * Parts.UPPER + dist * dist - Parts.FOREARM * Parts.FOREARM) / (2.0 * Parts.UPPER * dist), -1.0, 1.0))
			upper.rotation = base + bend * a
			var elbow: Vector2 = upper.position + Vector2.from_angle(upper.rotation) * Parts.UPPER
			fore.rotation = (target - elbow).angle() - upper.rotation
			fore.scale.x = 1.0

func _build_animations() -> void:
	anim(breath, "breathe", 2.6, {
		"Breath:scale": [[1.3, Vector2(1.015, 1.03)], [2.6, Vector2.ONE]],
	}, true)
	anim(blink, "blink", 0.2, {".:blink_amount": [[0.08, 1.0]]})
	var stick: Vector2 = nodes["Stick"].position
	var hat: Vector2 = nodes["Hat"].position
	var chips: Vector2 = nodes["Chips"].position
	# --- idle moves ---
	var up := stick + Vector2(0, -42)
	var chew := [[0.3, up]]
	for i in 4:
		chew.append([0.45 + i * 0.3, up + Vector2(0, 9)])
		chew.append([0.6 + i * 0.3, up])
	chew.append([1.9, stick])
	var crunch := []
	for i in 4:
		crunch.append([0.45 + i * 0.3, "pip_gnaw"])   # teeth meet the stick
	anim(action, "gnaw", 2.6, {
		"Stick:position": chew,
		"Head:rotation": [[0.3, 0.05], [1.5, 0.05]],
		".:look": [[0.3, Vector2(0, 0.6)], [1.5, Vector2(0, 0.6)]],
		"Chips:position": [[1.0, chips], [1.6, chips + Vector2(70, -110)], [2.0, chips]],
		"Chips:rotation": [[1.0, 0.0], [1.6, 2.5], [2.0, 0.0]],
		"Chips:modulate": [[1.0, Color.WHITE], [1.6, Color(1, 1, 1, 0)], [2.0, Color(1, 1, 1, 0)], [2.6, Color.WHITE]],
		"sfx": crunch,
	})
	var slap := []
	var bump := []
	for i in 3:
		slap.append([0.15 + i * 0.35, -0.45])
		slap.append([0.3 + i * 0.35, 0.08])
		bump.append([0.3 + i * 0.35, Vector2(0, -6)])
		bump.append([0.4 + i * 0.35, Vector2.ZERO])
	var pats := []
	for i in 3:
		pats.append([0.3 + i * 0.35, "pip_tail_pat"])
	anim(action, "tail_slap", 1.6, {
		"Tail:rotation": slap,
		"sfx": pats,
		"Rig:position": bump,
		".:look": [[0.2, Vector2(0.8, 0.5)], [1.2, Vector2(0.8, 0.5)]],
	})
	anim(action, "push_hat", 2.2, {
		"Hat:position": [[0.4, hat + Vector2(0, 16)], [1.0, hat + Vector2(0, 16)], [1.3, hat + Vector2(0, -14)], [1.55, hat]],
		"Hat:rotation": [[0.4, 0.12], [1.0, 0.12], [1.3, -0.06], [1.6, 0.0]],
		"Head:rotation": [[0.9, -0.05], [1.15, 0.06], [1.45, 0.0]],
		".:look": [[0.4, Vector2(0, -1)], [1.3, Vector2(0, -1)]],
		"Stick:position": [[0.9, stick + Vector2(0, -20)], [1.4, stick]],
		"sfx": [[1.28, "hat_pop"]],
	})
	anim(action, "peek", 2.6, {
		".:look": [[0.4, Vector2(-1, -0.6)], [1.0, Vector2(-1, -0.6)], [1.5, Vector2(1, -0.6)], [2.1, Vector2(1, -0.6)]],
		"Head:rotation": [[0.4, -0.06], [1.0, -0.06], [1.5, 0.06], [2.1, 0.06]],
	})
	# --- reactions ---
	anim(action, "slap", 0.75, {
		"Rig:position": [[0.18, Vector2(0, -40)], [0.33, Vector2.ZERO]],
		"Rig:rotation": [[0.33, 0.0], [0.41, 0.25], [0.75, 0.0]],
		"Tail:rotation": [[0.3, -0.5], [0.45, 0.1]],
		"sfx": [[0.33, "pip_tail_pat"]],
	})
	var hops := {
		".:mouth": [[0.0, "open"], [1.0, "smile"]],
		".:eyes": [[0.0, "happy"], [1.0, "open"]],
		"Rig:position": [[0.2, Vector2(0, -50)], [0.4, Vector2.ZERO], [0.6, Vector2(0, -50)], [0.8, Vector2.ZERO]],
		"Rig:scale": [[0.4, Vector2(1.1, 0.9)], [0.5, Vector2.ONE], [0.8, Vector2(1.1, 0.9)], [0.9, Vector2.ONE]],
		"Hat:position": [[0.2, hat + Vector2(0, -90)], [0.5, hat + Vector2(0, -140)], [0.8, hat]],
		"Hat:rotation": [[0.5, 0.6], [0.8, 0.0]],
		"Stick:position": [[0.2, stick + Vector2(0, -45)], [0.8, stick + Vector2(0, -45)], [1.1, stick]],
		".:look": [[0.2, Vector2(0, -1)], [1.0, Vector2(0, -1)]],
	}
	var cheer := hops.duplicate()
	cheer["sfx"] = [[0.05, "pip_cheer"]]
	anim(action, "cheer", 1.4, cheer)
	var brows: Vector2 = nodes["Brows"].position
	# the ball lands on his tail: squash, then shoot up with a surprised face, hat popping off
	anim(action, "boing", 1.1, {
		"Rig:scale": [[0.08, Vector2(1.18, 0.78)], [0.2, Vector2(0.88, 1.16)], [0.45, Vector2(0.96, 1.05)], [0.62, Vector2(1.12, 0.88)], [0.78, Vector2.ONE]],
		"Rig:position": [[0.08, Vector2(0, 6)], [0.3, Vector2(0, -70)], [0.62, Vector2.ZERO]],
		"Rig:rotation": [[0.2, -0.08], [0.45, 0.06], [0.7, 0.0]],
		"Tail:rotation": [[0.06, 0.35], [0.2, -0.5], [0.4, 0.25], [0.6, -0.12], [0.8, 0.0]],
		"Brows:position": [[0.1, brows + Vector2(0, -18)], [0.85, brows + Vector2(0, -18)]],
		".:eyes": [[0.0, "open"], [0.08, "wide"], [0.9, "open"]],
		".:mouth": [[0.0, "smile"], [0.08, "gulp"], [0.9, "smile"]],
		"Hat:position": [[0.12, hat + Vector2(0, -20)], [0.4, hat + Vector2(0, -120)], [0.7, hat]],
		"Hat:rotation": [[0.4, -0.5], [0.7, 0.0]],
		".:look": [[0.1, Vector2(0.5, -1)], [0.9, Vector2(0.6, -1)]],
		"sfx": [[0.1, "pip_eep"], [0.3, "hat_pop"]],
	})
	anim(action, "happy_dance", 1.2, hops, true)
	# placeholder so RESET knows every track the start shot uses; setup_shot() builds the real one
	anim(action, "shot", SHOT_LENGTH, {
		"Rig:rotation": [[0.3, 0.0]], "Rig:scale": [[0.3, Vector2.ONE]], "Stick:position": [[0.3, stick]],
		"Stick:rotation": [[0.3, 0.0]], ".:look": [[0.3, Vector2.ZERO]], "Brows:position": [[0.3, nodes["Brows"].position]],
		"Tail:rotation": [[0.3, 0.0]], "Hat:rotation": [[0.3, 0.0]],
		".:eyes": [[0.0, "open"]], ".:mouth": [[0.0, "smile"]],
	})

# ---------- Pip starts every puzzle ----------
# On Go, Pip uses his stick like a pool cue: leans in, lines it up, wiggles it to aim,
# draws back and strikes `target` (the ball in level 01, the spring box in level 02).
# Every level must call setup_shot() (LevelBase does it with the level's _pip_shot_target()).

const SHOT_LENGTH := 1.5
const SHOT_HIT := 0.85   # seconds from Go to the stick touching the target

## Where the stick's two ends are, from its pivot (drawing units).
const STICK_RIGHT_END := Vector2(167, -14)
const STICK_LEFT_END := Vector2(-165, 11)

func setup_shot(target_global: Vector2) -> void:
	var stick_node: Node2D = nodes["Stick"]
	var pivot: Vector2 = stick_node.get_meta("pivot")
	var rest: Vector2 = stick_node.position
	var t := to_local(target_global) + origin          # target in drawing units
	var e := STICK_RIGHT_END if t.x >= pivot.x else STICK_LEFT_END
	var dir := signf(e.x)
	var need := t - pivot
	# lower the paws for part of the drop, tilt the stick for the rest
	var drop := clampf(need.y - e.y, -60.0, 180.0)
	var lower := clampf(drop * 0.75, 0.0, 95.0)
	var s := clampf((e.y + drop - lower) / e.length(), -0.85, 0.85)
	var phi := asin(s) if dir > 0 else PI - asin(s)
	var tilt := phi - atan2(e.y, e.x)
	var reach := need.x - e.length() * cos(phi)       # slide along x so the tip meets the target
	var hit := rest + Vector2(reach + 30.0 * dir, lower)
	var aim := rest + Vector2(reach - 60.0 * dir, lower)
	var cocked := rest + Vector2(reach - 135.0 * dir, lower)
	var brows: Vector2 = nodes["Brows"].position
	var look := Vector2(dir, 0.55)
	var lib := action.get_animation_library("")
	lib.remove_animation("shot")
	anim(action, "shot", SHOT_LENGTH, {
		# lean in and crouch a little, eyes on the target, brows down: concentrating
		"Rig:rotation": [[0.25, 0.05 * dir], [0.75, 0.07 * dir], [SHOT_HIT, 0.02 * dir], [1.1, 0.03 * dir]],
		"Rig:scale": [[0.25, Vector2(1.04, 0.95)], [0.75, Vector2(1.06, 0.93)], [SHOT_HIT, Vector2(0.97, 1.04)], [1.1, Vector2.ONE]],
		# line the cue up, wiggle it twice, draw back, strike, hold the follow-through
		"Stick:position": [[0.25, aim], [0.38, aim + Vector2(14 * dir, 0)], [0.5, aim], [0.62, aim + Vector2(14 * dir, 0)],
			[0.72, cocked], [SHOT_HIT - 0.05, hit], [1.15, hit]],   # the tip is already there when the hit is reported
		"Stick:rotation": [[0.25, tilt], [1.15, tilt]],
		".:look": [[0.2, look], [1.2, look]],
		"Brows:position": [[0.25, brows + Vector2(0, 8)], [0.8, brows + Vector2(0, 8)], [0.95, brows + Vector2(0, -10)], [1.3, brows + Vector2(0, -10)]],
		"Tail:rotation": [[0.25, -0.15], [0.75, -0.35], [SHOT_HIT, 0.2], [1.1, 0.0]],
		"Hat:rotation": [[0.75, 0.0], [0.92, -0.18 * dir], [1.2, 0.0]],
		# squint while aiming, grit teeth on the strike, grin after
		".:eyes": [[0.0, "open"], [0.25, "half"], [SHOT_HIT, "open"]],
		".:mouth": [[0.0, "smile"], [0.7, "wince"], [1.05, "open"], [1.35, "smile"]],
		# two aiming wiggles, then the wooden tock as the tip meets the target
		"sfx": [[0.36, "pip_aim"], [0.6, "pip_aim"], [SHOT_HIT - 0.05, "pip_strike"]],
	})

## Plays the shot; returns when the stick hits.
func do_shot() -> void:
	react("shot", true)
	await Delay.on(self, SHOT_HIT)

func do_cheer() -> void:
	react("cheer", true)

## Boing! Then a cheer, then back to idling.
func do_boing() -> void:
	react("boing")
	var token := _token
	await action.animation_finished
	if token == _token:
		react("cheer", true)

## The happy dance loops for as long as the win screen shows, so it is silent; he
## cheers once as it starts.
func do_happy_dance() -> void:
	react("happy_dance")
	Audio.play("pip_cheer")
