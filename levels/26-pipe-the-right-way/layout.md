# Layout - where everything starts

As built (2026-12-15). Godot: `game/levels/26-pipe-the-right-way.tscn`, script `game/scripts/level_26.gd`.

- Fixed: as level 17 (Pip's shelf (1060,440) to (1850,440), low shelf (1080,650) to (1440,672), pot (1394,622), Moss at x 1690).
- Placeable (tray (40,1060) 560x126): pipe, tray (300,1120), goal (919,502), turnable, starts turned round.
- Bonk: a ball within 70 px of (1037,442) bounces back at (220,-260) (scaled); miss 2.4 s later. New sound `pipe_bonk`.
- The ball's continuous collision is off, as in level 17.
- Checks: `--autotest=solve26`, `fail26`, `hint26`.
