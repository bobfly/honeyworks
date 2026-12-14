# Layout - where everything starts

As built (2026-12-14). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/15-bucket-lift.tscn`, script `game/scripts/level_15.gd`; the pulley is `game/scripts/pulley.gd`.

- Fixed:
  - Pip's shelf (620,430) to (990,460); Pip at (760,448) facing right, ball at (900,412). He taps it (330,-10).
  - A tall post at x 1300 with a beam at y 140 reaching left to the empty hook (the pulley's spot).
  - Moss's treehouse floor (1300,600) to (1900,600); Moss on it at x 1680; catch area 260x320 centred at (1660,436).
  - Two wooden buckets on a red rope over the hook: the empty one hangs at (1070,560) under Pip's shelf's end; the honey one, with the pot in it, stands on the grass at (1230,978).
- Placeable (tray (40,1060) 560x126):
  - The pulley (new, [part](../../parts/pulley.md)), tray (330,1120) at 50%, goal (1150,205) on the hook. Snap within 200 px. Once it's on, the rope runs over its groove.
- No hint hand; quiet sparkle at the hook after 20 s.
- Run: the ball rolls off Pip's shelf and plops into the empty bucket; creak, squeak, the wheel turns and the ball's bucket sinks to the grass while the honey bucket rises to the treehouse (2.4 s, Pip cheers as it goes by); it tips and the pot hops out into Moss's paws. About 6 s.
- Fail (resets by itself): no pulley -> the rope slips off the bare hook, the ball's bucket thuds to the grass, the honey stays down.
- Not built yet: a roof for the treehouse (it's just a floor on posts for now).
- Checks: `--autotest=solve15`, `fail15`.
