class_name IconFit
## Sizes and centres icons on round buttons by one rule (see _shared/art-style.md):
## the icon's painted area fills FILL of the button's inner circle at its longest side,
## centred on the button (a play triangle is nudged right a little so it looks centred,
## and arrows are drawn a little bigger so they look the same size as round icons).

const Boxes := preload("res://art/ui/icon_boxes.gd")
## Share of the button's inner diameter the icon's longest side takes.
const FILL := 0.58
## Inner diameter of a round button face of radius 100 (the face picture's ring is ~10 px).
const INNER_100 := 180.0
const NUDGE := {"play": Vector2(5, 0)}
## Optical size: flat, wide shapes (arrows) look smaller than round ones at the same width.
const OPTICAL := {"continue": 1.14, "back": 1.1, "next": 1.1, "play": 0.96}

## Scale for icon `name` on a button whose inner diameter is `inner` px.
static func scale_for(name: String, inner: float) -> float:
	var box: Rect2 = Boxes.BOX.get(name, Rect2(0, 0, 220, 220))
	return inner * FILL * OPTICAL.get(name, 1.0) / maxf(box.size.x, box.size.y)

## Where to draw the texture's top-left (in icon pixels) so the painted area is centred.
static func origin(name: String) -> Vector2:
	var box: Rect2 = Boxes.BOX.get(name, Rect2(0, 0, 220, 220))
	return -box.get_center() + NUDGE.get(name, Vector2.ZERO) / scale_for(name, INNER_100)
