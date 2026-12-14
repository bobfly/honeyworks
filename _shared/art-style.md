# Art style - how things look and sound

status: active

- Look: a hand-inked storybook cartoon, made for a 5-year-old. Warm, round, friendly, never scary.
- Lines: varied line weight. A thick outer silhouette line (about 8-10 px on screen) that gets heavier on the side away from the sun and thinner on the lit side, and thinner inner lines (3-5 px) with tapered ends, like a brush. Lines are drawn as filled shapes, not uniform strokes. No flat "vector clip-art" outlines.
- Shading: three tones per material from [the palette](palette.md): base, a cel shadow on the side away from the sun, and a highlight. A thin rim light runs along the sun's side (the sun is upper right). Every object that stands on something gets a soft contact shadow under it.
- Shapes: round, squashy, appealing, with a strong silhouette that reads at tablet size. Characters have big heads (about 1 : 1.3 head to body), large eyes with two highlights, small expressive mouths and rosy cheeks.
- Fur: a few little tufts break the silhouette on cheeks, head and elbows; fur texture is just a few inner strokes, never noisy.
- Colour: only [the palette](palette.md). Characters are the most saturated things on screen; the background is calmer and softer so the gameplay reads.
- Background: a layered storybook meadow (sky gradient, inked clouds, soft far hills, a tree line, grass tufts and a few flowers along the ground). It is baked into one texture, not drawn every frame.
- Props and UI are drawn in the same style: chunky, inked, three tones, glossy buttons with a bevel and shine.
- Icon padding on buttons: an icon's longest side takes 58 % of the button's inner circle (inside the ink ring), centred on what it paints, so every round button has the same breathing room. Wide flat shapes (arrows) are drawn about 10-15 % bigger and a play triangle sits a few px right, so they look the same size and centred. Code: `game/scripts/icon_fit.gd`, painted areas from `_tools/art/build.py ui` (`game/art/ui/icon_boxes.gd`).
- How it is made: every asset is generated from code by `_tools/art/` (shapes, brush lines and shading helpers in `_tools/art/ink.py`), so a change to the style or the palette is one edit and a rerun: `python3 -I _tools/art/build.py`. Characters are drawn as separate rig parts that drop into the Godot rigs.
- Characters have a small set of idle animations (see `game-pillars.md`, Feel) plus reaction animations for being hit, bounced or surprised.
- Sounds: cartoon effects (boing, whoosh, pop), short and clear but never harsh, under a gentle storybook music loop. No voice lines with words. All of it is made by our own code; see [audio](audio.md) for the rules, the list of sounds and how they are made.
- Who makes the art: Claude generates it with the tools above; Bob approves the look. The previous art (v3) is kept in `game/art/_v3/` (ignored by Godot).
