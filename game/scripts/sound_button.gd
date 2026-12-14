extends Node2D
## The small speaker button in the top-right corner: sound on (speaker with waves) or
## off (speaker with a cross). Wordless. Audio (scripts/audio.gd) owns it and its taps.

const RADIUS := 46.0
const FACE := preload("res://art/ui/button-orange.svg")
const FACE_OFF := preload("res://art/ui/button-grey.svg")
const ON := preload("res://art/ui/icon-sound-on.svg")
const OFF := preload("res://art/ui/icon-sound-off.svg")

var _bump: Tween

func _draw() -> void:
	var k := RADIUS / 100.0
	var muted: bool = Audio.muted
	var face: Texture2D = FACE_OFF if muted else FACE
	draw_set_transform(Vector2(5, 10) * k, 0.0, Vector2.ONE * k)
	draw_texture(face, -face.get_size() / 2)
	var icon: Texture2D = OFF if muted else ON
	var name := "sound-off" if muted else "sound-on"
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k * IconFit.scale_for(name, IconFit.INNER_100))
	draw_texture(icon, IconFit.origin(name))

## Generous for small fingers: a 96 px wide circle around the button and a little more.
func hit(p: Vector2) -> bool:
	return visible and to_local(p).length() <= RADIUS + 14.0

func bump() -> void:
	queue_redraw()
	if _bump:
		_bump.kill()
	scale = Vector2.ONE * 0.85
	_bump = create_tween()
	_bump.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
