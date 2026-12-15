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
- Turning round (medium levels): a turnable springboard's tail tilts up toward the side it throws to, like a little ramp; a tap on its badge turns it round.
- Used in: [level 02](../levels/02-pips-bouncy-tail/CONTEXT.md), [level 04](../levels/04-bumper-bounce/CONTEXT.md) (there it throws the ball almost straight up, and boings it again lower each time if nothing catches it); planned for levels [09](../levels/09-breezy-bounce/CONTEXT.md), [12](../levels/12-bumper-blocks/CONTEXT.md), [13](../levels/13-four-piece-puzzle/CONTEXT.md) (bounces the pot), [14](../levels/14-big-honey-machine/CONTEXT.md); medium: [level 21](../levels/21-pick-one/CONTEXT.md), [level 23](../levels/23-spare-spring/CONTEXT.md), [level 25](../levels/25-turn-the-springboard/CONTEXT.md), [level 31](../levels/31-lever-up-high/CONTEXT.md), [level 32](../levels/32-two-honey-pots/CONTEXT.md), [level 40](../levels/40-medium-parade/CONTEXT.md); hard: [level 41](../levels/41-faint-spots/CONTEXT.md), [level 46](../levels/46-down-and-up/CONTEXT.md), [level 54](../levels/54-bridge-or-seesaw/CONTEXT.md), [level 59](../levels/59-almost-there/CONTEXT.md), [level 60](../levels/60-grand-finale/CONTEXT.md).
