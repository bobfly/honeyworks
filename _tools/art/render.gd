extends SceneTree
## Renders SVG files to PNG with Godot's own SVG rasteriser (the one the game uses).
## godot --headless --path game -s ../_tools/art/render.gd -- <scale> <in.svg> <out.png> [<in.svg> <out.png> ...]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var scale := float(args[0])
	var i := 1
	while i + 1 < args.size():
		var img := Image.new()
		var err := img.load_svg_from_string(FileAccess.get_file_as_string(args[i]), scale)
		if err != OK:
			printerr("failed: ", args[i])
		else:
			img.save_png(args[i + 1])
		i += 2
	quit()
