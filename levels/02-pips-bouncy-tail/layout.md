# Layout - where everything starts

As built (2026-12-14). Screen 1920x1200, ground top at y=1040. Same sky, ground and Go button as level 01; different clouds and hills. Godot: `game/levels/02-pips-bouncy-tail.tscn`, script `game/scripts/level_02.gd` (all numbers below are constants at its top).

- Fixed:
  - Start shelf (60,380) to (580,420), 30 thick, sloped down to the right. Post at x 90.
  - Middle shelf (900,470) to (1060,474), almost flat so the ball arrives slowly. Post at x 1010. It ends in mid-air.
  - High honey shelf (1330,326) to (1620,362), sloped down to the right. Post at x 1460.
  - Ball at (440,363) on the start shelf. Honey pot at (1580,300), at the right end of the high shelf.
  - The spring box: a wooden block with a spring and a round red pad on the start shelf, left of the ball (block corner at (310,399)). When Pip whacks it, the pad snaps forward and the ball gets an impulse of (560,-40).
  - Pip stands on the start shelf at (160,394), facing right, behind the spring box, and stays there the whole level. When the ball lands on the springboard he feels it from up there: a sympathetic "boing" (squash, hop, surprised face, hat pops off), then a cheer.
  - Moss stands on the ground at x 1665, below the right end of the high shelf. Catch area: 440x520 centred at (1680,780).
- Placeable (tray (40,1060) 790x126, two pieces side by side):
  - Plank (`game/parts/plank.tscn`): starts at (250,1124). Goal centre (740,443): bridges the start shelf (ends x 580) and the middle shelf (starts x 900).
  - Pip's tail springboard (`game/parts/pip-tail-spring.tscn`): starts at (640,1124), shown at 62% size in the tray, full size when picked up. Goal centre (1200,955), standing on the ground below and just past the end of the middle shelf.
  - Both snap in when dropped within 140 px of their spot; anywhere else they slide back to the tray. A piece dropped on the other piece's spot also slides back.
  - The outlines stay hidden; one fades in only while its piece is dragged within ~420 px of its spot.
- No hint hand. Quiet backup: after 20 s with no correct placement (`HINT_SPARKLE_AFTER`, 0 = off) one faint sparkle blinks at the spot of the first missing piece (plank first), then waits another 20 s.
- Go is grey until both pieces are in; pressing it early gives a "not yet" wiggle.
- Intended solution: plank across the gap; springboard under the end of the middle shelf. Go -> Pip lines his stick up like a pool cue and whacks the spring box (0.85 s after Go) -> the pad snaps out and knocks the ball (about 1 s after Go) -> the ball rolls across the plank, drops onto the middle shelf, rolls off its end -> lands on Pip's tail springboard -> the tail squashes, and up on his shelf Pip goes "boing" (squash, hop, surprised face, hat pops off, then a cheer) -> the ball flies up and right over the high shelf's left end (top of the arc at (1372,120)) -> lands on the high shelf, rolls into the pot -> the pot tips off to Moss, who catches and chugs it (same win as level 01). About 6 s.
- Scripted assist on the bounce: once the falling ball is below the middle shelf and within 230 px of the springboard, its sideways speed is steered so it lands on the middle of the tail; the launch is a fixed arc to (1372,120). Every snapped placement gives the same result, so it wins every time.
- Fails (both reset by themselves 2 s after Moss shrugs; placed pieces stay):
  - Only the plank: the ball rolls off the middle shelf to the ground and rolls away.
  - Only the springboard: the ball drops into the gap and rolls along the ground into the side of the springboard (no bounce from the side).
- After the win: big green "play again" button (circular arrow) replays level 02 (there is no level 03 yet); a small orange house button next to it goes to the [title screen](../../screens/title.md) (it went to level 01 before the title screen existed). Both are wordless and only appear after the win. A small house in the top-right corner (next to the speaker) also goes to the title, at any time.
- Sound cues (see [audio](../../_shared/audio.md)): the same piece, button, roll, pot and chug sounds as level 01, plus: the stick whacks the spring box and the glove punches out with a boing; the ball lands on the tail springboard with a big BOING, and up on his shelf Pip goes "eep!" as his hat pops off, then cheers. The quiet hint sparkle twinkles softly. The play-again button plays a little marimba run; the house button taps.
- Checks: `godot --headless --path game -- --autotest=solve2`, `--autotest=fail2a`, `--autotest=fail2b` (each also checks Pip never leaves the top shelf and every event made its sound), plus the memory soak `--autotest=soak`.
- Look (art v4): a storybook meadow baked into one picture, `game/art/bg/level-02.svg` (soft sky, inked clouds, far hills, a tree line, grass tufts and flowers along the ground). Shelves are chunky wooden boards with grain and nails, posts have metal brackets, and the tray is an open wooden toolbox. Shelves and posts in the picture come from the level's own shapes, so they always match the physics; rebake with `python3 -I _tools/art/build.py background` after moving any of them. Preview: [art-v4-level02.png](../../previews/art-v4-level02.png).
