# Layout - where everything starts

As built (2026-12-14). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/15-bucket-lift.tscn`, script `game/scripts/level_15.gd`; the pulley wheel is `game/scripts/pulley.gd`, the bucket piece `game/parts/bucket.tscn`.

- Fixed:
  - Pip's shelf (620,430) to (990,460); Pip at (760,448) facing right, ball at (900,412). He taps it (330,-10).
  - A tall post at x 1300 with a beam at y 140 reaching left to the pulley wheel (axle at (1150,205)), always there.
  - Moss's treehouse floor (1300,600) to (1900,600); Moss on it at x 1680; catch area 260x320 centred at (1660,436).
  - A red rope over the wheel: its left end is an empty hook at (1070,500) under the end of Pip's shelf; its right end holds the honey bucket, with the pot in it, standing on the grass at (1230,978).
- Placeable (tray (40,1060) 560x126):
  - The bucket (new, [part](../../parts/bucket.md)), tray (330,1120) at 80%, goal (1070,560) hanging on the hook. Snap within 200 px.
- No hint hand; quiet sparkle at the hook after 20 s.
- Run: the ball rolls off Pip's shelf and plops into the hung bucket; creak, squeak, the wheel turns and the ball's bucket sinks to the grass while the honey bucket rises to the treehouse (2.4 s, Pip cheers as it goes by); it tips and the pot hops out into Moss's paws. About 6 s.
- Fail (resets by itself): no bucket -> the ball drops past the empty hook onto the grass, the honey stays down.
- Not built yet: a roof for the treehouse (it's just a floor on posts for now).
- Checks: `--autotest=solve15`, `fail15`.
