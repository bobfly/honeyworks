# Layout - where everything starts

As built (2026-12-14). Stage 1920x1200, ground top at y=1040. Godot: `game/levels/03-honey-seesaw.tscn`, script `game/scripts/level_03.gd` (all numbers below are constants at its top). Previews: [start](../../previews/level03-start.png), [the pot flies](../../previews/level03-launch.png).

- Fixed:
  - Start shelf (60,400) to (580,440), sloped down to the right, post at x 90 (same as level 01). Pip at (270,423) with his stick lined up behind the ball at (440,383).
  - Middle shelf (900,500) to (1100,510), post at x 960. It ends in mid-air.
  - The rock: a round grey boulder on the grass, centre x 1330, 184 wide, 72 high. Collision is a half oval; the picture is baked into the background.
  - Honey pot on the grass at (1500,984), right of the rock.
  - Moss on the ground at x 1720. Catch area 260x220 centred on his paws (1720,640): the pot has to come down into them.
- Placeable (tray (40,1060) 860x126): two identical planks (`game/parts/plank.tscn`) at (255,1124) and (665,1124). Either plank goes in either spot; a held plank aims for the free spot nearest to it.
  - Bridge spot: centre (740,463), flat, across the gap between the start shelf and the middle shelf.
  - Seesaw spot: centre (1330,950) on top of the rock, tilted about 22° so the left end is up and the right end rests on the grass. When a plank snaps in here the pot hops onto its right end; when it is picked up again the pot hops back onto the grass.
  - Snap within 150 px; anywhere else (or on the spot that is already taken) the plank slides back to the tray, level again.
  - Outlines stay hidden; one fades in only while a plank is dragged within ~420 px of a free spot (the seesaw outline is tilted).
- No hint hand. Quiet backup: after 20 s with no correct placement (`HINT_SPARKLE_AFTER`, 0 = off) one faint sparkle blinks at the first empty spot (bridge first).
- Go is grey until both planks are in.
- Intended solution: one plank across the gap, the other over the rock. Go -> Pip lines up his stick and strikes the ball (0.85 s after Go) -> the ball rolls across the bridge and the middle shelf and drops off its end -> lands on the seesaw's raised left end: THUMP, the ball squashes, up on his shelf Pip flinches (boing face, hat pops) and cheers -> the plank tips the other way in 0.12 s -> the pot flies up in a fixed arc (top at (1640,330)), spinning a little, with a rising "fwoop", then whistles down into Moss's paws -> catch and chug, star, play-again button. About 3.5 s from Go.
- Scripted assist: once the falling ball is past the middle shelf's end, its sideways speed is steered so it lands on the seesaw's left end, and the pot's flight is a fixed arc. Every snapped placement gives the same win.
- Fails (reset by themselves 2 s after Moss shrugs; placed planks stay, the seesaw tips back under the pot):
  - Only the bridge: the ball drops off the middle shelf beside the bare rock and rolls away.
  - Only the seesaw: the ball drops into the gap.
- After the win: the big green arrow goes on to [level 04](../04-bumper-bounce/CONTEXT.md); the small orange house goes to the title. The house in the top-right corner works any time.
- Sound cues: the same piece, button, roll and chug sounds as levels 01 and 02, plus a pot clink when it hops on or off the seesaw, a big wooden `seesaw_thump`, Pip's "eep" and hat pop, a rising `pot_launch` "fwoop", and the falling `pot_fall` whistle into Moss's paws.
- Checks: `godot --headless --path game -- --autotest=solve3` (planks swapped: the second plank on the rock, the first on the bridge, sloppy drops, taken spot refused, Go waits, Pip stays on his shelf, win, sounds), `--autotest=fail3a` (bridge only), `--autotest=fail3b` (seesaw only); both fails then add the missing plank and must win. The memory soak plays level 03 too.
