# Layout - where everything starts

As built (2026-12-14). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/07-windy-sail.tscn`, script `game/scripts/level_07.gd`.

- Fixed:
  - Pip's shelf, high on the left: (60,400) to (560,436). Pip at (270,423) facing right, ball at (440,383). He taps it (430,-20).
  - The cart table: (860,880) to (1500,880) on two posts.
  - The sail cart on the table, deck centre (1010,821), with the pot at (1060,765) and a twig mast with a cloth sail.
  - Moss on the grass at x 1665; catch area 330x480 centred at (1720,800).
- Placeable (tray (40,1060) 560x126):
  - The paddle fan (new, [part](../../parts/paddle-fan.md)), tray (330,1120) at 42%, goal (720,904) on the grass below Pip's shelf. Snaps within 200 px.
- No hint hand; quiet sparkle at the fan's spot after 20 s.
- Run: the ball rolls off Pip's shelf and drops onto the paddle wheel: clack-clack, the wheel and fan spin, the fan whirrs and curly wind lines blow right. The sail puffs out and the cart glides along the table (2.4 s), Pip's hat and Moss's leaf flutter; at the end the cart bumps the stopper and the pot flies out into Moss's paws. (2026-12-15, Bob: it bumps into something) A wooden stopper with a red rubber bumper stands at the table's right end: the cart rolls faster and faster, BONKs into it, jolts back, and the pot flies on out of it in an arc into Moss's paws. The ball never touches the pot. About 7 s.
- Fail (resets by itself): no fan -> the ball lands on the grass and rolls away; the cart never moves.
- After the win: the big green button plays again (level 07 is the last level built so far).
- Checks: `--autotest=solve7` (sloppy drop snaps, far drop slides back, the ball never touches the pot), `fail7` (no fan, reset, then add it and win).
