# Layout - where everything starts

As built (2026-12-15). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/22-which-way-down.tscn`, script `game/scripts/level_22.gd`; the puddle is `game/scripts/puddle.gd` (picture only, the level calls splash()).

- Fixed: Pip's shelf (60,400) to (580,440), Pip (270,423), ball (440,383); the pot's shelf (900,500) to (1340,520) on a post at x 1300, pot (1284,470); puddle 440 wide at x 1340 on the grass; Moss at x 1730.
- Placeable (tray (40,1060) 420x126): the plank, tray (250,1122). Spots: high (740,463) wins; low (880,720) sends the ball into the puddle.
- Run: Pip taps the ball (780,-40). About 4 s.
- Checks: `--autotest=solve22`, `fail22`, `hint22`.
