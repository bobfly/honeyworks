---
title: Lever
description: a little wooden lever with a red knob; the ball (or a falling block) presses the knob down, click, and a rope pulls a gate open somewhere else
status: built
---
# Lever

- What it does: a short wooden arm on a hinge, its red knob up. When the ball rolls over the knob, or the last block of a row falls on it, the arm snaps down with a click. A rope runs from the lever to a wooden gate in front of the honey pot: the rope goes tight, the gate swings up with a creak and the pot slides out to Moss.
- What triggers it / what it triggers: the ball or a falling block pressing the knob; it opens the level's gate (the gate is part of the level, not a piece).
- Size and look: a small wooden base with a metal pin, a 128 px arm, a red round knob. The gate is a few wooden slats on a hinge hanging from a peg. Inked, three tones. The rope shows only while the lever is placed, so the child sees what joins to what. The ball rolls straight through the lever (it only feels the knob being passed).
- Sound: a wooden "click" when it is pressed (lever_click), and a slow creak as the gate swings up (gate_creak). Both new, synthesized.
- How the child places it: drag from the tray, drop near the marked spot, it snaps in. The level decides which way it faces.
- Scene: `game/parts/lever.tscn`, scripts `game/scripts/lever.gd` and `game/scripts/gate.gd`.
- Used in: [29 Lever Gate](../levels/29-lever-gate/CONTEXT.md), [30 Gate and Blocks](../levels/30-gate-and-blocks/CONTEXT.md), [31 Lever Up High](../levels/31-lever-up-high/CONTEXT.md), [36 Windy Gate](../levels/36-windy-gate/CONTEXT.md), [40 Medium Parade](../levels/40-medium-parade/CONTEXT.md); hard: [level 47](../levels/47-faint-lever/CONTEXT.md), [level 48](../levels/48-double-honey/CONTEXT.md), [level 49](../levels/49-two-gates/CONTEXT.md), [level 53](../levels/53-two-balls/CONTEXT.md), [level 57](../levels/57-faint-four/CONTEXT.md), [level 60](../levels/60-grand-finale/CONTEXT.md).
