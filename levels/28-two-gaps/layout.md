# Layout - where everything starts

As built (2026-12-15). Godot: `game/levels/28-two-gaps.tscn`, script `game/scripts/level_28.gd`.

- Fixed: Pip's shelf (40,380) to (420,410), Pip (190,400), ball (330,351); middle shelf (740,470) to (1000,480); pot shelf (1320,540) to (1580,550), pot (1530,501); low shelves (540,760) to (860,772) and (1180,800) to (1480,812); Moss at x 1740.
- Placeable (tray (40,1060) 780x126): two planks, trays (250,1122) and (600,1122). Gaps: A (580,433), B (1160,503) in the road; C (1020,795) low.
- Win needs A and B covered, by either plank (the level overrides `all_right()` and `hint_spot()`).
- Pip taps the ball (780,-40).
- Checks: `--autotest=solve28`, `fail28`, `hint28`.
