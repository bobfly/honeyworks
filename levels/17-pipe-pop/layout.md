# Layout - where everything starts

As built (2026-12-15). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/17-pipe-pop.tscn`, script `game/scripts/level_17.gd`; the pipe is `game/scripts/pipe.gd`, `game/parts/pipe.tscn`.

- Changed while building: mirrored from the concept (Pip on the right facing left, Moss on the right like most levels), and the pipe has no windows: the ball hides inside and the pipe bulges as it goes round.
- Fixed:
  - Pip's high shelf (1060,440) to (1850,440); Pip at (1700,448) facing left, ball at (1560,396). He taps it (-330,-10).
  - A lower shelf (1080,650) to (1440,672) under it, the pot at (1394,622) near its right end.
  - Moss on the grass at x 1690, under Pip's shelf; catch area 360x420 centred at (1710,840), clear of the pot's start.
- Placeable (tray (40,1060) 560x126):
  - The pipe (new, [part](../../parts/pipe.md)), tray (300,1120) at 42%, goal (919,502) at the high shelf's left end, mouths facing right: top mouth (1050,396), bottom mouth (1050,606). Snap within 220 px.
- No hint hand; quiet sparkle at the pipe's spot after 20 s, and the hint button.
- Run: the ball rolls left into the top mouth (Pip looks after it), rumbles round the bend (0.9 s) and pops out of the bottom mouth rolling right (Pip jumps); it bumps the pot, which hops off the shelf into Moss's paws. About 6 s.
- Fail (resets by itself): no pipe -> the ball drops off the high shelf onto the grass, past the lower shelf.
- The ball has no continuous collision in this level (on a retry it once pushed the ball through Pip's shelf).
- Checks: `--autotest=solve17`, `fail17`, `hint17`.
