# Layout - where everything starts

As built (2026-12-15). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/21-pick-one.tscn`, script `game/scripts/level_21.gd` (level 1's geometry; shared medium helpers in `game/scripts/medium_level.gd`).

- Fixed: Pip's shelf (60,400) to (580,440), Pip at (270,423), ball (440,383); the pot's shelf (900,500) to (1330,520), pot at (1284,470); Moss at x 1560 on the grass.
- Placeable (tray (40,1060) 600x126): the plank, tray (250,1122), goal (740,463) over the gap (needed); the springboard, tray (530,1124), goal (740,955) on the grass under the gap (spare). Go lights up with one piece in.
- Run: Pip taps the ball (780,-40), it crosses the plank and knocks the pot to Moss. About 4 s.
- Miss: springboard only: BOING straight up to (746,60) and back down; resets after 2.4 s.
- Checks: `--autotest=solve21`, `fail21`, `hint21`.
