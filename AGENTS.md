# Moss & Pip's Honeyworks

An original cartoon chain-reaction puzzle game for a child's Android tablet, built in Godot. Levels, parts and characters are designed here as plain files, then built in the Godot project.

## Where things live

| Folder | What it holds |
|---|---|
| `_shared/` | factory: game pillars, art style and rules every design reads |
| `levels/` | one folder per level (record library), each with its own status |
| `parts/` | one note per contraption part (ball, ramp, fan, rope...) |
| `characters/` | one note per original cartoon character |
| `screens/` | one note per menu screen (title, settings) |
| `_templates/` | blank starters: a new level, part or character is a copy |
| `_tools/` | `links.py` checks links, `index.py` rebuilds `_index.md`, `viz.py` draws the graph |
| `setup/` | one-time questions that fill `_shared/` |
| `game/` | the Godot project, once it exists (code lives there, designs live here) |

## Route by what just happened

| If | Go to | Then stop at |
|---|---|---|
| first time here, `_shared/` still has `TODO`s | [questionnaire](setup/questionnaire.md) | answers written to `_shared/` |
| new level idea | copy `_templates/level/` to `levels/NN-slug/`, then [levels contract](levels/CONTEXT.md) | status `idea` |
| working on an existing level | that level's `CONTEXT.md` | the check for its current status |
| new part or character | [parts](parts/CONTEXT.md) or [characters](characters/CONTEXT.md) | Bob approves the note |
| new or changed menu screen | [screens](screens/CONTEXT.md) | Bob tries every button |
| asked for status | run `python -I _tools/index.py levels parts characters`, read the `_index.md` files | report what exists |

## The rules

- Nothing moves to the next status until its check passes.
- Everything is original: no characters, art, sounds, names or level layouts from existing games. See [pillars](_shared/game-pillars.md).
