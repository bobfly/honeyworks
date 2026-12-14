# Layout - where everything starts

As built (2026-12-14). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/06-slingshot-fling.tscn`, script `game/scripts/level_06.gd`.

- Fixed:
  - Pip's flat shelf (820,720) to (1120,720); Pip at (1030,728) facing left, ball at (860,676). He taps it (-300,-10).
  - A long ramp from Pip's shelf down to the grass: (820,720) to (330,1012).
  - A little wooden stake in the grass at x 200: where the slingshot goes.
  - Moss's honey shelf (slope 0.0667): left part (1000,300) to (1300,320), gap 1300-1620, right part (1620,341) to (1800,353). Pot at (1760,294); Moss at x 1790; catch area 420x480 centred at (1790,800).
- Placeable (tray (40,1060) 790x126):
  - The slingshot (new, [part](../../parts/slingshot.md)), tray (660,1122) at 45%, goal (200,920) on the stake.
  - A plank, tray (280,1122), goal (1460,349) tilted with the shelf.
  - Snap within 180 px.
- No hint hand; quiet sparkle after 20 s (slingshot first).
- Run: the ball rolls down the ramp to the LEFT, along the grass, hops into the slingshot's pouch; the band stretches back (creak), TWANG: flung on a fixed arc (top (800,80)) high over Pip, who spins round and cheers; it lands on the honey shelf, rolls over the plank and knocks the pot to Moss. About 7 s.
- Fails (reset by themselves): no slingshot -> the ball rolls to the left edge; no plank -> flung, lands, drops through the gap.
- After the win: the big green button replays level 06 (the last level for now).
- Checks: `--autotest=solve6`, `fail6a` (plank only), `fail6b` (slingshot only).
