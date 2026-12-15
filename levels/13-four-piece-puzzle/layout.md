# Layout - where everything starts

As built (2026-12-14). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/13-four-piece-puzzle.tscn`, script `game/scripts/level_13.gd`.

- Fixed:
  - Pip's shelf (1120,740) to (1450,740); Pip at (1360,748) facing LEFT, ball at (1170,696). He taps it (-300,-10).
  - A gap left of his shelf (plank spot), with a little pit under it (walls at x 880 and 1144): without the plank the ball drops in.
  - The ramp (780,760) down to (330,1012), and the slingshot's stake at x 200.
  - The high shelf (700,330) to (1505,330) with 5 block slots at x 950, 1035, 1120, 1205, 1290; slot 4 is empty and marked. The pot at (1480,274) after the last block.
  - Moss up on a big round rock (centre x 1790, 300 high); catch area 220x340 centred at (1820,520), above the rock.
- Placeable (tray (40,1060) 860x126), snap within 170 px, each on its own spot:
  - A plank, tray (230,1122), goal (950,770) tilted -0.06 (left end lower).
  - The slingshot, tray (520,1122), goal (200,920). Fling arc top (610,120).
  - One block, tray (660,1122), goal: slot 4.
  - Pip's tail springboard, tray (800,1124), goal (1560,955) under the high shelf's end. Armed for the POT: its arc top (1700,420).
- No hint hand; quiet sparkle after 20 s at the first empty spot (plank, slingshot, block, springboard).
- Run: left over the bridge, down the ramp, into the slingshot, TWANG up onto the high shelf (Pip spins round), boop, tok, tok, tok, CLONK: the pot is pushed off the end, lands on Pip's tail, BOING (Pip's eep), the pot flies up onto the rock into Moss's paws. About 11 s. The last block's top hits the pot's side mid-fall and shoves it off the end (CLONK), then the block falls on down flat where the pot stood, like a real domino (changed 2026-12-15 after Bob's play: it used to lie down on the pot first).
- Fails (reset by themselves): no plank -> into the pit; no slingshot -> to the left edge; no block -> the row stops; no springboard -> the pot lands on the grass by the rock.
- Checks: `--autotest=solve13`, `fail13a` .. `fail13d` (each piece missing in turn).
