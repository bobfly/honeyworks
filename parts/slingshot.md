---
title: Slingshot
description: a forked branch with a stretchy band; a ball that rolls into the band is flung back the other way, high
status: built
---
# Slingshot

- What it does: a ball that rolls or falls into its band pushes the band back, stops, and is flung back out the way it came in, up in a big, fixed, tuned arc (scripted, so the same placement always gives the same fling).
- Triggered by: the ball reaching the band. Triggers: wherever the ball lands.
- How the child places it: drag it from the tray and drop it near the stake in the corner; it snaps upright onto the stake. Anywhere else it slides back to the tray.
- Size and look: about 150 px tall. A chunky Y-shaped branch (bark, from the palette, with a leaf sprouting on one prong), a thick red rubber band between the prongs with a leather pouch in the middle. Inked, three tones. When the ball hits, the band stretches back in a V with the ball in the pouch, the prongs bend a little, then it snaps forward and wobbles.
- Sound: a rubbery creak while it stretches, then a twangy "TWANG-fwip". New, made by our own synth code.
- Tunables (in the scene): the fling's apex (the level sets it), how far the band stretches, how long it holds.
- As built: the ball counts as arrived within 125 px to its right; it hops into the pouch (0.28 s), the band stretches back-left (0.5 s, `sling_stretch`), holds 0.15 s, then is flung on a fixed arc to `fling_apex` (`sling_twang`), and the band snaps forward and wobbles. No real collision (1 px box).
- Art: `game/art/slingshot/` (branch.svg, pouch.svg) from `_tools/art/props.py`; the band is two Line2Ds. Script `game/scripts/slingshot.gd`.
- Godot scene: `game/parts/slingshot.tscn`
- Used in: [level 06](../levels/06-slingshot-fling/CONTEXT.md); planned for levels [11](../levels/11-slingshot-sail/CONTEXT.md), [13](../levels/13-four-piece-puzzle/CONTEXT.md); medium: [level 27](../levels/27-spare-and-turn/CONTEXT.md), [level 35](../levels/35-slingshot-aim/CONTEXT.md); hard: [level 58](../levels/58-trick-shot/CONTEXT.md).
