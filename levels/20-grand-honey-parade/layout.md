# Layout - where everything starts

As built (2026-12-15). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/20-grand-honey-parade.tscn`, script `game/scripts/level_20.gd` (level 14's block shelf, fan and cart, with level 17's pipe and level 16's springboard in front).

- Fixed:
  - Pip's shelf (420,420) to (700,420); Pip at (620,428) facing LEFT, ball at (520,376). He taps it (-330,-10).
  - The block shelf (850,330) to (1300,330) with blocks standing at x 1010 and 1265; the spots at 1095 and 1180 are empty.
  - The cart shelf (1480,880) to (1870,880) with the sail cart (start (1580,821), stopper at the end) carrying the pot. Moss on the grass at x 1800.
- Placeable (tray (40,1060) 860x126), each on its own spot; a piece on the wrong spot slides back:
  - The pipe, tray (140,1120), goal (279,482): its top mouth meets the left end of Pip's shelf.
  - Pip's tail springboard, tray (320,1124), goal (760,955) on the grass, just right of Pip's shelf.
  - Two blocks, trays (470,1122) and (550,1122), goals in the two gaps of the row.
  - The paddle fan, tray (730,1120), goal (1370,904) on the grass by the cart.
- No hint hand; quiet sparkle at the first empty spot after 20 s, and the hint button.
- Run: the ball rolls into the pipe (Pip looks after it), rumbles round and POPS out of the bottom mouth going right, fast, under Pip's shelf (he jumps); BOING off the springboard straight up past the block shelf's end, topping out at (860,40), and lands by the first block; tok-tok-tok, the last block tumbles off the end onto the paddles; clack, whirr, the cart sails, BONK, and the pot flies into Moss's paws. Big golden star, Pip and Moss dance, and a shower of little coloured stars. About 8 s.
- Fails (reset by themselves): no pipe -> the ball drops off Pip's shelf to the grass; no springboard -> the ball rolls along the grass; a missing block -> the row stops at the gap; no fan -> the block lands on the grass.
- Checks: `--autotest=solve20`, `fail20a` .. `fail20d`, `hint20`.
