# Layout - where everything starts

As built (2026-12-14). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/10-bridge-and-blocks.tscn`, script `game/scripts/level_10.gd` (block row: `domino_row.gd`).

- Fixed:
  - Pip's shelf (60,400) to (580,440), as in level 01. Pip at (270,423) facing right, ball at (440,383). He taps it (780,-40).
  - The row shelf (900,500) to (1700,500) with 6 block slots at x 1000, 1090, 1180, 1270, 1360, 1450. Four blocks stand; slots 2 and 5 are empty and marked.
  - The pot at (1640,444) at the shelf's end. Moss on the grass at x 1780; catch area 300x480 centred at (1800,800).
- Placeable (tray (40,1060) 700x126):
  - A plank, tray (250,1122), goal (740,463) across the gap (as in level 01). Snap within 200 px.
  - Two blocks, trays (540,1122) and (660,1122); either block in either gap. Snap within 160 px. A block can't go on the plank's spot or the plank in a block gap: it slides back.
- No hint hand; quiet sparkle after 20 s at the first empty spot (the plank's first).
- Run: the ball rolls over the plank, boops the first block, tok, tok, tok down the row, CLONK, the pot flies off to Moss. About 6 s. The last block's top hits the pot's side mid-fall and shoves it off the end (CLONK), then the block falls on down flat where the pot stood, like a real domino (changed 2026-12-15 after Bob's play: it used to lie down on the pot first).
- Fails (reset by themselves, blocks hop back up): no plank -> the ball drops through the gap and rolls away under the shelf; a gap empty -> the row stops there.
- Checks: `--autotest=solve10`, `fail10a` (no plank), `fail10b` (second gap empty).
