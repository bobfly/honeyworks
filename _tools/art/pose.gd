extends SceneTree
## Records poses of a character's animation with the real renderer (use with Movie Maker):
## godot --path game --write-movie out/f.png --fixed-fps 10 -s <abs>/_tools/art/pose.gd -- <moss|pip> <anim> <t1,t2,...>
var rig: Node2D
var times: Array = []
var anim := ""
var i := -3

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	RenderingServer.set_default_clear_color(Color("f3ead8"))
	var scene := "res://characters/moss-bear.tscn" if a[0] == "moss" else "res://characters/pip-beaver.tscn"
	rig = load(scene).instantiate()
	rig.size = 1.0
	rig.position = Vector2(640, 760)
	root.add_child(rig)
	anim = a[1]
	for t in a[2].split(","):
		times.append(float(t))

func _process(_delta: float) -> bool:
	if i == -1 and anim == "shot":
		rig.setup_shot(rig.to_global(Vector2(330, -150)))
	if i >= 0 and i < times.size():
		rig.action.play(anim)
		rig.action.seek(times[i], true)
		rig.action.pause()
	i += 1
	return i > times.size() + 1
