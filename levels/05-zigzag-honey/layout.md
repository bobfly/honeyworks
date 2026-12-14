# Layout - where everything starts

As built (2026-12-14). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/05-zigzag-honey.tscn`, script `game/scripts/level_05.gd` (numbers are constants at its top).

- Fixed:
  - Pip's shelf (600,320) to (1460,234), sloping down to the LEFT. Pip at (1380,250), turned round to face left; ball at (1210,215). He taps it (-480,-10).
  - Lower shelf, sloping down to the RIGHT (slope 0.1): left part (350,485) to (800,530), gap 800-1120, right part (1120,562) to (1600,610).
  - Stop post at the lower shelf's left end, sticking up above it (x 318-350, top y 400). Springy: on a bonk it plays `stop_tok` and sends the ball back right at (330,-60).
  - Honey pot at (1560,549); Moss at x 1665; catch area 440x400 centred at (1680,840).
- Placeable: one plank, tray (300,1122), goal (960,564) tilted with the shelf. Snap within 200 px.
- No hint hand; quiet sparkle at the bridge after 20 s.
- Run: the ball rolls left (Moss watches it go), drops onto the lower shelf, bonks the post (tok), rolls back right (Moss glances, perks up), over the plank, knocks the pot to Moss. About 8 s.
- Fail: no plank -> the ball drops through the gap; Moss shrugs; resets itself.
- After the win: the green arrow goes on to level 06.
- Checks: `--autotest=solve5`, `--autotest=fail5`.
