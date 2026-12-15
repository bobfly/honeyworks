# Layout - where everything starts

As built (2026-12-15). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/23-spare-spring.tscn`, script `game/scripts/level_23.gd`.

- Fixed: one shelf (60,380) to (1060,470), Pip (160,393) behind the spring box (310,398), ball (440,366); honey shelf (1330,326) to (1620,362), pot (1580,300); a peg on a post at x 700 ends at (860,220); Moss at x 1665.
- Placeable (tray (40,1060) 720x126): springboard, tray (250,1124), goal (1200,955), needed; bumper, tray (560,1120), goal (860,220), spare.
- Run: the box pushes the ball (560,-40); the springboard throws it to apex (1372,120).
- The ball's continuous collision is off in this level (after a reset it pushed the ball through the long shelf).
- Checks: `--autotest=solve23`, `fail23`, `hint23`.
