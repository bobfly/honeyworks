# Layout - where everything starts

As built (2026-12-14). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/12-bumper-blocks.tscn`, script `game/scripts/level_12.gd`.

- Fixed (left part as in level 04):
  - Pip's shelf (60,400) to (560,436); Pip at (270,423) facing right, ball at (440,383). He taps it (430,-20).
  - A tall post at x 500 with a peg at height 200 (the bumper's spot).
  - The high shelf (980,330) to (1730,330) with 5 block slots at x 1150, 1235, 1320, 1405, 1490. Four blocks stand; the middle slot is empty and marked.
  - The pot at (1680,274) at the shelf's end. Moss on the grass at x 1800; catch area 300x480 centred at (1810,800).
- Placeable (tray (40,1060) 790x126), snap within 150 px, each on its own spot:
  - Pip's tail springboard, tray (200,1124), goal (720,955). Bounce top (705,60).
  - The bumper, tray (680,1118), goal (690,200) on the peg. Ping arc top (900,150).
  - One block, tray (450,1122), goal: the middle gap.
- No hint hand; quiet sparkle after 20 s (springboard, then bumper, then block).
- Run: drop, BOING straight up (Pip: eep), DING, the bumper pings the ball onto the high shelf, it boops the first block, tok, tok, tok, CLONK, the pot flies off to Moss. About 6 s. The last block's top hits the pot's side mid-fall and shoves it off the end (CLONK), then the block falls on down flat where the pot stood, like a real domino (changed 2026-12-15 after Bob's play: it used to lie down on the pot first).
- Fails (reset by themselves): no springboard -> the ball rolls away on the grass; no bumper -> boing... boing.. boing; no block -> the row stops at the gap.
- Checks: `--autotest=solve12`, `fail12a` (no bumper), `fail12b` (no block), `fail12c` (no springboard).
