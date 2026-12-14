# parts - one note per contraption part

One job: describe each part once, so every level links to the same definition.

## Inputs
- Working (this part): `parts/<slug>.md`, copied from `_templates/part.md`
- Reference (every part): `_shared/game-pillars.md`
- Reference (every part): `_shared/tech.md`

Do NOT load: levels, characters, the other parts.

## Process
1. Copy `_templates/part.md` to `parts/<slug>.md` and fill it.
2. When built, set `status: built` and link the scene.
3. Run `python -I _tools/index.py parts`.

## Check
Bob reads the note and confirms the behavior is what was pictured, before it is built.
