# Layout - where everything starts

As built (2026-12-14). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/14-big-honey-machine.tscn`, script `game/scripts/level_14.gd`.

- Fixed:
  - Pip's shelf (60,560) to (420,590); Pip at (190,577) facing right, ball at (340,544). He taps it (330,-10).
  - A tall post at x 680 with a peg reaching left to the bumper's spot (520,200).
  - The block shelf (760,330) to (1240,330) with 4 slots at x 930, 1015, 1100, 1185; slot 2 is empty and marked.
  - The cart table (1420,880) to (1810,880); the sail cart at (1520,821) with the pot; it sails to (1588,821) and bumps the stopper. (2026-12-15, Bob: it bumps into something) A wooden stopper with a red rubber bumper stands at the table's right end: the cart rolls faster and faster, BONKs into it, jolts back, and the pot flies on out of it in an arc into Moss's paws. The cart is drawn behind Moss.
  - Moss on the grass at x 1800; catch area 260x480 centred at (1830,800).
- Placeable (tray (40,1060) 860x126), snap within 150 px, each on its own spot:
  - Pip's tail springboard, tray (200,1124), goal (530,955). Bounce top (522,60).
  - The bumper, tray (420,1118), goal (520,200). Ping arc top (690,160).
  - One block, tray (590,1122), goal: slot 2.
  - The paddle fan, tray (760,1120), goal (1310,904) on the grass below the block shelf's end.
- No hint hand; quiet sparkle after 20 s at the first empty spot.
- Run: drop, BOING (Pip: eep), DING onto the block shelf, boop, tok, tok, tok, the last block tumbles off the end onto the paddles (clonk), the fan whirrs, the cart sails, the pot drops to Moss. About 10 s.
- The big win: the star is 1.5 times bigger, Pip dances, and Moss hops and sways three times.
- Fails (reset by themselves): no springboard -> the ball rolls away; no bumper -> boing... boing.. boing; no block -> the row stops; no fan -> the last block falls on the grass and the cart stays put.
- Checks: `--autotest=solve14`, `fail14a` .. `fail14d` (each piece missing in turn).
