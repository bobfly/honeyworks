# Layout - where everything starts

As built (2026-12-15). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/18-pipe-and-blocks.tscn`, script `game/scripts/level_18.gd` (the pipe from level 17, the block row from levels 08-14).

- Fixed:
  - Pip's high shelf (1060,300) to (1660,300); Pip at (1500,308) facing left, ball at (1360,256). He taps it (-330,-10).
  - The middle shelf (1080,560) to (1750,560), a step below the pipe's bottom mouth. A row of five blocks at x 1250, 1335, 1420, 1505, 1590, the middle one missing; the pot at (1700,504) after the last block.
  - Moss on the grass at x 1800; catch area 300x480 centred at (1810,800).
- Placeable (tray (40,1060) 560x126), each on its own spot; a piece on the wrong spot slides back:
  - The pipe, tray (280,1120), goal (919,362) at Pip's shelf's left end, mouths facing right (top (1050,256), bottom (1050,466)).
  - One block, tray (500,1122), goal the gap at x 1420.
- No hint hand; quiet sparkle at the first empty spot after 20 s, and the hint button.
- Run: the ball rolls left into the pipe (Pip looks after it), rumbles round and pops out going right (Pip jumps), drops onto the middle shelf, boops the first block and bounces back; tok, tok, tok, the last block shoves the pot off the end (POT_KNOCK (220,-140)) into Moss's paws. About 7 s.
- Fails (reset by themselves): no pipe -> the ball drops off Pip's shelf onto the grass; no block -> the row stops at the gap.
- The ball has no continuous collision here, as in level 17.
- Checks: `--autotest=solve18`, `fail18a`, `fail18b`, `hint18`.
