# Layout - where everything starts

As built (2026-12-14). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/11-slingshot-sail.tscn`, script `game/scripts/level_11.gd`.

- Fixed (left half as in level 06):
  - Pip's flat shelf (820,720) to (1120,720); Pip at (1030,728) facing LEFT, ball at (860,676). He taps it (-300,-10).
  - The long ramp (820,720) down to (330,1012), and the stake in the grass at x 200 (slingshot spot).
  - High on the right: the fan's ledge (1180,480) to (1390,480), then the boat shelf (1390,480) to (1740,480) with the leaf boat at (1540,421) carrying the pot; it sails to (1660,421) and tips.
  - Moss on the grass at x 1790; catch area 420x480 centred at (1790,800).
- Placeable (tray (40,1060) 790x126), snap within 180 px, each on its own spot:
  - The slingshot, tray (660,1122), goal (200,920) on the stake. Fling arc top (880,80).
  - The paddle fan, tray (300,1120), goal (1255,344) on the ledge. Here it lets the ball drop off to the LEFT (away from the boat).
- No hint hand; quiet sparkle after 20 s (slingshot's spot first, then the fan's).
- Run: Pip sends the ball left down the ramp into the slingshot, creak... TWANG, a huge arc over Pip (he spins round and cheers), onto the paddles: clack-clack, whirr, the boat sails, the pot drops to Moss. About 9 s.
- Fails (reset by themselves): no slingshot -> the ball rolls to the left edge; no fan -> flung onto the ledge, it rolls off; the boat stays put.
- Checks: `--autotest=solve11`, `fail11a` (fan only), `fail11b` (slingshot only).
