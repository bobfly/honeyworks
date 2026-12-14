---
title: Pip the beaver
description: busy little beaver who keeps building and gets caught up in chain reactions
status: built
---
# Pip the beaver

- Look (original design, art v4, 2026-12-14): a wiry, energetic orange-brown beaver with a big head, big eyes, two big buck teeth, whiskers, cheek tufts and a scruffy tuft sticking out under a scuffed yellow hard hat with a little star sticker (no text). A flat paddle tail with a scale pattern, dark webbed feet, and his chewed stick, which he now holds with real arms (shoulder, elbow, paw). Storybook ink and three-tone shading, see [art style](../_shared/art-style.md). Sheet: [art-v4-pip-sheet.png](../previews/art-v4-pip-sheet.png).
- Expressions: mouths smile, open, gulp (O), wince; eyes open, half (squint while aiming), happy (closed ^^), wide (surprised, on the boing).
- Personality: busy, eager, a bit clumsy, never sits still.
- Idle animations (while the player thinks, cycled):
  - gnaws a stick, spits out a chip
  - slaps tail on the ground in rhythm
  - pushes hard hat back up when it slips
  - peeks at a screen corner
- Starts every puzzle (rule for all levels, see `levels/CONTEXT.md`): on Go he uses his stick like a pool cue on the ball or on a gadget: leans in, lines it up, wiggles it twice to aim, draws back, strikes, holds the follow-through. Animation `shot`, built per level by `setup_shot(target)` in `pip_beaver.gd`; the hit lands 0.85 s after Go. He faces right at the start (mirrored, tail behind him).
- How they react in a chain: hit by a ball -> spins and hat flies off; plank snaps into place -> cheers (hops, hat toss); tail can act as a springboard (lands on it -> launches what dropped); win -> hat toss.
- Sounds (synthesized, no words; see [audio](../_shared/audio.md)): crunches while he gnaws, tail pats on the ground, a hat pop, a tiny wooden rattle as he wiggles to aim and a wooden tock on the strike, a surprised "eep" with the hat pop on the boing, cheers as three rising squeaks. Keyed in his animations (`"sfx"` tracks in `pip_beaver.gd`).
- Godot scene: `game/characters/pip-beaver.tscn` (script `game/characters/pip_beaver.gd`, built on `character_rig.gd`)
- Rig: separate SVG parts in `game/art/rigs/pip-beaver/`, drawn by `_tools/art/pip_beaver.py` and cut by `_tools/art/build.py`. His arms are two-bone IK in `pip_beaver.gd`: every frame the paws go to their grips on the stick and the elbows bend outwards, so whatever the stick does (aiming, the shot, gnawing) the paws hold it; if the stick goes further than he can reach, the forearms stretch a little, cartoon style. He holds the stick at his waist. Always on: breathing, blinks, eyes follow the dragged plank. Idle moves blend into each other: gnaw (chips fly), tail_slap, push_hat, peek. Reactions: shot (starts every puzzle), cheer (a piece snaps in), boing (level 02: the ball lands on his tail springboard; squash, hop, surprised brows and eyes, hat pops off, then a cheer), happy_dance (win).
