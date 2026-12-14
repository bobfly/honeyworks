# characters - one note per original character

One job: describe each original cartoon character once, so levels link to the same definition.

## Inputs
- Working (this character): `characters/<slug>.md`, copied from `_templates/character.md`
- Reference (every character): `_shared/game-pillars.md`
- Reference (every character): `_shared/art-style.md`

Do NOT load: levels, parts, the other characters.

## Process
1. Copy `_templates/character.md` to `characters/<slug>.md` and fill it.
2. When built, set `status: built` and link the scene.
3. Run `python -I _tools/index.py characters`.

## Check
Bob confirms the character is original (not a lookalike of an existing cartoon) and fits the art style.
