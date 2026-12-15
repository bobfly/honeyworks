# Layout - where everything starts

As built (2026-12-15). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/19-up-and-over.tscn`, script `game/scripts/level_19.gd` (level 11's slingshot and fan, level 15's pulley turned into a lowering lift).

- Fixed:
  - Pip's shelf (560,800) to (840,800); Pip at (740,808) facing LEFT, ball at (600,756). He taps it (-300,-10).
  - A ramp (270,1012) to (560,800) down to the slingshot's stake.
  - The fan's ledge (790,480) to (1000,480), and the cart shelf on from it to (1410,480), with the sail cart (start (1120,421), stopper at the end) carrying the pot.
  - The pulley at (1600,190) on the post at x 1840; its hook hangs empty at (1520,370); the rope's other end is tied round a peg on the post.
  - Moss on the grass at x 1730.
- Placeable (tray (40,1060) 600x126), each on its own spot; a piece on the wrong spot slides back:
  - The slingshot, tray (150,1122), goal (200,920) on its stake.
  - The paddle fan, tray (330,1120), goal (865,344) on the ledge.
  - The bucket, tray (520,1120), goal (1520,430) on the hook.
- No hint hand; quiet sparkle at the first empty spot after 20 s, and the hint button.
- Run: down the ramp, TWANG up and over Pip (he turns round and cheers) onto the paddles; clack, whirr, the cart sails, BONK on the stopper and the pot flies into the hung bucket; creak, squeak, the bucket sinks (2.2 s) and Moss takes the honey out of it. About 10 s.
- Fails (reset by themselves): no slingshot -> the ball rolls into the corner; no fan -> the ball falls past the empty ledge and the cart stays; no bucket -> the pot flies past the empty hook onto the grass.
- Checks: `--autotest=solve19`, `fail19a`, `fail19b`, `fail19c`, `hint19`.
