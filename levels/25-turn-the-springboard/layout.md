# Layout - where everything starts

As built (2026-12-15). Godot: `game/levels/25-turn-the-springboard.tscn`, script `game/scripts/level_25.gd`.

- Fixed: Pip's shelf (60,400) to (580,440), Pip (270,423), ball (440,383); honey shelf (1330,326) to (1620,362), pot (1580,300); Moss at x 1665.
- Placeable (tray (40,1060) 420x126): springboard, tray (250,1124), goal (760,955), turnable, starts tilted left.
- Throws: right to apex (1240,140); left to apex (560,150). Pip taps the ball (420,-40).
- Checks: `--autotest=solve25`, `fail25`, `hint25`.
