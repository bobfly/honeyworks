# Layout - where everything starts

As built (2026-12-15). Godot: `game/levels/24-turn-the-fan.tscn`, script `game/scripts/level_24.gd`.

- Fixed: Pip's shelf (60,400) to (560,436), ball (440,383); cart shelf (820,880) to (1500,880); cart starts at (1050,821) with a back stopper 40 px behind it (`LeafBoat.add_back_stop()`), sails to (1278,821); Moss at x 1665.
- Placeable (tray (40,1060) 560x126): paddle fan, tray (330,1120), goal (720,904), turnable, starts facing left.
- Wrong way: `LeafBoat.sail_back()`; miss 2.2 s after the blow.
- Checks: `--autotest=solve24`, `fail24`, `hint24`.
