---
title: Level picker
description: Continue opens it - every level as a picture card, stars on won levels, padlocks on later ones, the next level already picked
status: built
---
# Level picker

As built (2026-12-15), at Bob's request: with 15 levels the row of yellow dots on Continue was no good. Godot: `game/scenes/levels.tscn`, scripts `game/scripts/level_picker.gd` and `game/scripts/level_card.gd`. Continue on the [title](title.md) opens it.

- Look: the title's meadow. One card per level in rows of 5, each a picture of the level as it opens (`game/art/ui/thumbs/level-NN.png`, made by `_tools/art/thumbs.sh`) in a cream frame with a big number in a honey badge on the bottom left. Up to 15 levels: a 5 x 3 grid of 300 x 212 px cards. With 20 levels (since 2026-12-15): a 5 x 4 grid, the cards drawn at 80 % (240 x 170 px, still over the 160 px touch rule).
  - Won at least once: a gold star (the win star) on the top right corner.
  - Not reached yet: the picture goes grey with a honey-coloured padlock, the badge is grey. Tapping it gives a little shake and the "not yet" sound.
  - The level to play next (where Continue used to go: the highest reached): a thick green frame, gently pulsing, and a green arrow bouncing above it pointing down. So a child who just wants to go on taps the bouncing one.
- Tap a reached card: it squashes, the circle wipe closes on it and the level opens. Won levels can be played again any time.
- Back: the green back arrow (top left) or the back gesture goes to the title.
- Progress: `user://progress.cfg` gains `won` (levels won at least once). Saves from before it count every level below the highest reached as won.
- Checks: `godot --headless --path game -- --autotest=menu` covers it (level 01 starred, 02 picked, 03 locked and only wiggles, back to the title, a won level replays, the picked card opens).
