# Layout - where everything starts

As built (2026-12-14). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/08-tumbling-blocks.tscn`, script `game/scripts/level_08.gd`; the row itself is `game/scripts/domino_row.gd` (reused by later levels).

- Fixed:
  - Pip's shelf, sloping gently down: (60,650) to (600,700). Pip at (230,652) facing right, ball at (400,630). He taps it (330,-10).
  - The row shelf (600,700) to (1660,700), with 8 block slots at x 665, 770, 875, 980, 1085, 1190, 1295, 1400. Six blocks stand there (red, yellow, green dots in turn); slots 3 and 6 are empty and marked.
  - The pot at (1590,644) at the shelf's right end, a block's height from the last block. Moss on the grass at x 1730; catch area 220x480 centred at (1790,800).
- Placeable (tray (40,1060) 520x126):
  - Two blocks (new, [part](../../parts/block.md)), trays (220,1122) and (380,1122). Either block goes in either gap: a block aims for the free gap nearest to where it is dropped. Snap within 160 px.
- No hint hand; quiet sparkle at the first empty gap after 20 s.
- Run: the ball rolls into the first block and bounces back a little. Tok, tok, tok: each block tips onto the next (scripted lean, a little faster each time, the tok a little higher). The last block falls against the pot: CLONK, the pot is shoved off the end into Moss's paws; The last block's top hits the pot's side mid-fall and shoves it off the end (CLONK), then the block falls on down flat where the pot stood, like a real domino (changed 2026-12-15 after Bob's play: it used to lie down on the pot first). Pip jumps at the loud clonk. About 6 s.
- Fails (reset by themselves): a gap empty -> the block before it falls flat on the shelf and the row stops there; Moss glances. Then the blocks stand back up one by one with a little hop.
- Checks: `--autotest=solve8` (Go denied, sparkle, block dropped on the full gap slides back, sloppy drops snap), `fail8a` (second gap empty: stops at slot 6), `fail8b` (first gap empty: stops at slot 3).
