# Layout - where everything starts

As built (2026-12-15). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/16-bucket-bounce.tscn`, script `game/scripts/level_16.gd` (level 15's lift with a springboard in front).

- Fixed:
  - Pip's low shelf (60,700) to (470,730); Pip at (220,716) facing right, ball at (380,683). He taps it (330,-10).
  - The post at x 1300 with its beam and the pulley wheel at (1150,205), as in level 15.
  - Moss's treehouse floor (1300,600) to (1900,600); Moss on it at x 1680.
  - The rope's left end is an empty hook at (1070,500), higher than Pip's shelf; its right end holds the honey bucket on the grass at (1230,978).
- Placeable (tray (40,1060) 560x126), each on its own spot; a piece on the wrong spot slides back:
  - Pip's tail springboard, tray (200,1124), goal (640,955) on the grass under the shelf's end.
  - The bucket, tray (460,1120), goal (1070,560) on the hook.
- No hint hand; quiet sparkle at the first empty spot after 20 s, and the hint button.
- Run: the ball rolls off Pip's shelf, BOING off the springboard (Pip eeps) in an arc topping out at (927,440), and drops into the hung bucket; creak, squeak, the honey rises to the treehouse (2.6 s, Pip cheers), tips, and the pot hops into Moss's paws. About 7 s.
- Fails (reset by themselves): no springboard -> the ball rolls off along the grass; no bucket -> the ball flies up past the empty hook and falls to the grass by the post.
- Checks: `--autotest=solve16`, `fail16a`, `fail16b`, `hint16`.
