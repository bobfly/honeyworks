---
title: Moss the bear
description: sleepy, hungry bear who waits for the contraption with a honey pot
status: built
---
# Moss the bear

- Look (original design, art v4, 2026-12-14): a chubby, soft brown bear with sleepy charm: half-lidded eyes, a fluffy cream belly patch with tufted edges, a cream muzzle, fur tufts on his cheeks, head and elbows, a green leaf stuck on his right ear (where the name comes from), big padded feet with toe beans. His arms rest on his belly; the right paw is stained with honey. Storybook ink (heavier lines on the shadow side, tapered inner lines), three-tone cel shading with a rim light, see [art style](../_shared/art-style.md). Sheet: [art-v4-moss-sheet.png](../previews/art-v4-moss-sheet.png).
- Expressions: mouths smile, open, gulp (O), wince; eyes half (his normal look), open, happy (closed ^^), wide (surprised).
- Personality: slow, sleepy, always a little hungry, cheerful when food shows up.
- Idle animations (while the player thinks, cycled, never the same twice in a row):
  - licks the dab of honey off his paw (arm raises to his mouth)
  - glances to a screen corner, then the other
  - taps a foot, getting impatient
  - big yawn and a sway
- How they react in a chain: bonked -> wobbles and sees stars; something lands near -> sniffs it; honey or food arrives -> the win: reaches up and catches the pot in both paws (knees squash), tips it over his mouth and chugs it (gulping squash and stretch, honey drips), puts the empty pot down, pats his belly, and smiles with eyes closed and a big blush (about 3.8 s). Fails -> shrugs.
- Sounds (synthesized, no words; see [audio](../_shared/audio.md)): slurp when he licks his paw, a soft low yawn hum, foot taps, a soft thump when he catches the pot, glug-gulp three times while he chugs, then one of three at random (a friendly burp, "nom nom nom", or a happy wordless "mm-YUM!", never the same twice in a row) and three belly pats, a puzzled "hmm?" when he shrugs. Keyed in his animations (`"sfx"` tracks in `moss_bear.gd`).
- Godot scene: `game/characters/moss-bear.tscn` (script `game/characters/moss_bear.gd`, built on `character_rig.gd`)
- Rig: separate SVG parts in `game/art/rigs/moss-bear/`, drawn by `_tools/art/moss.py` and cut by `_tools/art/build.py` (head, body, ears and leaf, upper arm and forearm with paw for each side, feet, lids, pupils, brows, four mouths, happy and surprised eyes). Face states are the rig's `mouth` and `eyes` (animated tracks). For the catch and chug his arms swing out and up from the shoulders and the forearms fold in to hold the pot. Always on: slow breathing, blinks every 2-5 s, eyes and neck follow what he looks at (the dragged plank too). Idle moves blend into each other: lick, glance, tap_foot, yawn.
