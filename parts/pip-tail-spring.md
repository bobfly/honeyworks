---
title: Pip's tail springboard
description: Pip's flat tail on a spring; a ball that lands on it bounces up and forward
status: built
---
# Pip's tail springboard

- What it does: anything that lands on it is launched up and to the right with a consistent, tuned arc.
- Triggered by: a falling ball. Triggers: whatever the ball lands on next.
- Size and look: Pip's brown cross-hatched tail on a coiled spring with a small wooden base, ~220 px wide. Squashes on impact, wobbles after.
- Tunables (in the scene): `launch_apex` (top of the arc; level 02 sets (1372,120)), `catch_half_width` 230 and `catch_height` 300 (how far off a falling ball still gets guided onto the tail), `squash_depth` 22. Picked-up size 236x166; shown at 62% in the tray.
- Behaviour as built: a ball falling onto it (from above, not rolling into its side) is guided to the middle of the tail, squashes it, and leaves on a fixed arc. Scripted, so the same placement always gives the same bounce.
- Art: `game/art/tail-spring/` (tail.svg, coil.svg, base.svg; separate so the tail and coil can squash), drawn by `_tools/art/props.py` in the v4 storybook style. Script `game/scripts/tail_spring.gd`.
- Godot scene: `game/parts/pip-tail-spring.tscn`
- Used in: [level 02](../levels/02-pips-bouncy-tail/CONTEXT.md), [level 04](../levels/04-bumper-bounce/CONTEXT.md) (there it throws the ball almost straight up, and boings it again lower each time if nothing catches it); planned for levels [09](../levels/09-breezy-bounce/CONTEXT.md), [12](../levels/12-bumper-blocks/CONTEXT.md), [13](../levels/13-four-piece-puzzle/CONTEXT.md) (bounces the pot), [14](../levels/14-big-honey-machine/CONTEXT.md)
