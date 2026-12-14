# levels - one folder per level

One job: hold each level's design, from idea to playtested, one folder per level.

A level folder is a copy of `_templates/level/`, named `NN-slug` (`01-first-bounce`). Its `CONTEXT.md` carries `status:` and the files for each step.

## Inputs
- Working (this level): `levels/NN-slug/` (the folder being worked on only)
- Reference (every level): `_shared/game-pillars.md`
- Reference (every level): `_shared/tech.md`
- Reference (as needed): the `parts/` and `characters/` notes the level names, nothing else

Do NOT load: other levels' folders, the whole `parts/` shelf, the skill folders under `.agents/` or `.claude/`.

## Process, by status
1. `idea`: fill `concept.md` (goal, parts given, the "aha"). Check: Bob reads it and says yes.
2. `designed`: fill `layout.md` (where everything starts, which parts are fixed vs. placeable, the intended solution). Check: Bob traces the solution on paper.
3. `built`: make `game/levels/NN-slug.tscn` from `layout.md`. Check: the level loads in Godot and the intended solution works.
4. `playtested`: play on the tablet, write `playtest.md`. Check: the player solved it (or the fix is noted and the level goes back to `designed`).
5. `done`.

Update `status:` only when that step's check passes. Then run `python -I _tools/index.py levels`.

## Rule for every level: Pip starts the puzzle
Pip the beaver stands at the start of every chain. When Go is pressed he starts it with an animation: he uses his stick like a pool cue (lean in, line up, two little aiming wiggles, draw back, strike, about 0.85 s from Go to the hit) on the ball itself or on a gadget that then moves the ball. Keep Go-to-ball-moving between about 1 and 1.5 s. `layout.md` says where Pip stands and what he hits. In code, the level calls `add_pip()` and returns the hit point from `_pip_shot_target()`; `game/scripts/level_base.gd` refuses a level without them.

## Check
The person named for each step above. A check by a script writes `check.md` in the level folder, first line `pass` or `fail: <why>`.
