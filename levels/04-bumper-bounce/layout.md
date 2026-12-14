# Layout - where everything starts

As built (2026-12-14). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/04-bumper-bounce.tscn`, script `game/scripts/level_04.gd` (all numbers below are constants at its top). Previews: [start](../../previews/level04-start.png), [the bumper pings the ball](../../previews/level04-bumper.png).

- Fixed:
  - Start shelf (60,400) to (560,436), post at x 90. Pip at (270,423), ball at (440,383). Pip gives the ball a gentle tap (430,-20) so it just rolls off the shelf's end and drops.
  - A tall post at x 500 with a wooden peg sticking out to the right at y 200, ending at x 690 with a round knob: where the bumper hangs. Picture only (baked into the background).
  - High honey shelf (1330,326) to (1620,362), post at x 1460, honey pot at (1580,300) (same as level 02).
  - Moss on the ground at x 1665; catch area 440x520 centred at (1680,780).
- Placeable (tray (40,1060) 790x126):
  - Pip's tail springboard (`game/parts/pip-tail-spring.tscn`), in the tray at (250,1124). Goal (720,955), on the grass under the drop.
  - The honey bumper (`game/parts/honey-bumper.tscn`, new, see [the part](../../parts/honey-bumper.md)), in the tray at (640,1118) at 75% size. Goal (690,200), on the peg's knob. Round outline.
  - Snap within 150 px; anywhere else (or on the other piece's spot) it slides back. Outlines stay hidden until a piece is dragged within ~420 px.
- No hint hand. Quiet backup: after 20 s with no correct placement one faint sparkle blinks at the first missing spot (springboard first).
- Go is grey until both pieces are in.
- Intended solution: springboard under the drop, bumper on the peg. Go -> Pip strikes the ball (0.85 s) -> it rolls off the shelf's end and drops onto the tail -> BOING, Pip goes "eep!" up on his shelf -> the ball shoots almost straight up (aimed at (705,60)) -> hits the bumper: DING-boing, the bumper squashes toward the ball, its ring flashes, the bee light blinks -> the ball flies in a fixed arc (top at (1080,120)) onto the honey shelf -> bumps the pot off -> Moss catches and chugs. About 3.2 s from Go.
- Scripted assists: the springboard guides the falling ball onto its tail and launches it on a fixed arc; the bumper pings any ball that reaches it along a fixed arc. Every snapped placement wins.
- Fails (reset by themselves 2 s after Moss shrugs; placed pieces stay):
  - Springboard only: boing up high, back down onto the tail, boing lower (top at y 420), boing lower again (y 640), then the ball settles on the tail.
  - Bumper only: the ball drops onto the grass and rolls away.
- After the win: the big green button replays level 04 (the last level for now); the small house goes to the title.
- Sound cues: the same piece, button, roll, pot and chug sounds as before, plus `tail_boing` with Pip's "eep" and hat pop, and the new `bumper_ding` (a bright two-note bell over a short rubbery boing).
- Checks: `godot --headless --path game -- --autotest=solve4` (sloppy drops, wrong spot refused, Go waits, one boing then a ping, Pip stays on his shelf, win, sounds), `--autotest=fail4a` (springboard only: exactly three boings, no win, reset), `--autotest=fail4b` (bumper only); both fails then add the missing piece and must win. The memory soak plays level 04 too.
