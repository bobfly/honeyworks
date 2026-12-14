# Layout - where everything starts

As built (2026-12-14). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/09-breezy-bounce.tscn`, script `game/scripts/level_09.gd`. The leaf boat is `game/scripts/leaf_boat.gd` (shared with levels 07, 11 and 14).

- Fixed:
  - Pip's high shelf (60,430) to (440,460). Pip at (190,445) facing right, ball at (350,414). He taps it (330,-10).
  - A tall hedge on the grass, centred at x 860, 400 high, solid. A little blue bird hides in its top.
  - The boat table (1220,880) to (1660,880); the leaf boat at (1390,821) with the pot; it sails to (1580,821) and tips.
  - Moss on the grass at x 1770; catch area 300x480 centred at (1790,800).
- Placeable (tray (40,1060) 560x126), snap within 190 px, each on its own spot (a piece on the wrong spot slides back):
  - Pip's tail springboard, tray (200,1124), goal (560,955) below the shelf's end. Launch arc top (830,380).
  - The paddle fan, tray (450,1120), goal (1090,904) beyond the hedge.
- No hint hand; quiet sparkle after 20 s (springboard's spot first, then the fan's).
- Run: the ball drops off the shelf, BOING off Pip's tail (eep, hat pops), flies high over the hedge (rustle, the bird pops out and peeps), lands on the paddles: clack-clack, the fan whirrs, the boat sails, the pot slides off to Moss. About 7 s.
- Fails (reset by themselves): no springboard -> the ball rolls into the hedge and stops; no fan -> over the hedge onto the grass, the boat never moves.
- Checks: `--autotest=solve9`, `fail9a` (fan only), `fail9b` (springboard only).
