---
title: Honey bumper
description: a round springy bumper that hangs on a peg; a ball that hits it is pinged away in a new direction
status: built
---
# Honey bumper

- What it does: a ball that hits it bounces off much faster than it came, with a fixed, tuned direction per level (in level 04: up-and-right onto the honey shelf). Like a pinball bumper, but in our own storybook look.
- Triggered by: the ball hitting it from any side. Triggers: whatever the ball flies to next.
- How the child places it: drag it from the tray and drop it near the peg; it snaps on and hangs there. Anywhere else it slides back to the tray, like every other piece.
- Size and look: about 140 px round. A chunky honey-yellow drum with a fat red rubber ring around it and a little cartoon bee light on top. Inked, three tones, from the palette (honey, ball red, star yellow for the light). On a hit it squashes toward the ball, the ring flashes bright, the bee light blinks twice, and it wobbles back.
- Sound: a bright "DING-boing" (a soft bell plus a short rubbery boing), new and made by our own synth code.
- Tunables (in the scene): the kick direction and speed (scripted per level so the same placement always works), squash amount, flash time.
- Behaviour as built: while armed for a run, a ball that comes within its ring (70 px + the ball's 44) is put just outside the ring and sent along a fixed arc to `kick_apex` (level 04 sets (1080,120)). Scripted, so the same placement always gives the same ping. It has no real collision (a 1 px box), so it never deflects the ball by itself.
- Art: `game/art/bumper/` (bumper.svg, flash.svg, bee.svg), drawn by `_tools/art/props.py`. Script `game/scripts/honey_bumper.gd`. Shown at 75% in the tray; round outline (`ghost_round`).
- Godot scene: `game/parts/honey-bumper.tscn`
- Used in: [level 04](../levels/04-bumper-bounce/CONTEXT.md); planned for levels [12](../levels/12-bumper-blocks/CONTEXT.md), [14](../levels/14-big-honey-machine/CONTEXT.md); medium: [level 23](../levels/23-spare-spring/CONTEXT.md) (a spare there), [level 37](../levels/37-long-way-round/CONTEXT.md); hard: [level 51](../levels/51-little-maze/CONTEXT.md), [level 58](../levels/58-trick-shot/CONTEXT.md).
