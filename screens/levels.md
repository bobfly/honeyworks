---
title: Level picker
description: Continue opens it - every level as a picture card, stars on won levels, padlocks on later ones, the next level already picked
status: built
---
# Level picker

As built (2026-12-15), at Bob's request: with 15 levels the row of yellow dots on Continue was no good. Godot: `game/scenes/levels.tscn`, scripts `game/scripts/level_picker.gd` and `game/scripts/level_card.gd`. Continue on the [title](title.md) opens it.

- Look: the title's meadow. One card per level in rows of 5, each a picture of the level as it opens (`game/art/ui/thumbs/level-NN.png`, made by `_tools/art/thumbs.sh`) in a cream frame with a big number in a honey badge on the bottom left. Up to 15 levels: a 5 x 3 grid of 300 x 212 px cards. With 20 levels (since 2026-12-15): a 5 x 4 grid, the cards drawn at 80 % (240 x 170 px, still over the 160 px touch rule).
  - Won at least once: a gold star (the win star) on the top right corner.
  - Not reached yet: the picture goes grey with a honey-coloured padlock, the badge is grey. Tapping it gives a little shake and the "not yet" sound.
  - The level to play next (where Continue used to go: the highest reached): a thick green frame, gently pulsing, and a green arrow bouncing above it pointing down. So a child who just wants to go on taps the bouncing one.
- Tap a reached card: it squashes, the circle wipe closes on it and the level opens. Won levels can be played again any time.
- Back: the green back arrow (top left) or the back gesture goes to the title.
- Progress: `user://progress.cfg` gains `won` (levels won at least once). Saves from before it count every level below the highest reached as won.
- Checks: `godot --headless --path game -- --autotest=menu` covers it (level 01 starred, 02 picked, 03 locked and only wiggles, back to the title, a won level replays, the picked card opens).

## The dice meadow (2026-12-15)

At Bob's request (level maker stage 4): a fourth, teal meadow after the beginner, medium and hard ones, with the made levels (`game/levels/data/gen-*.json`, listed in `game/levels/data/deck.json`, made and checked by `_tools/levelgen.py`).

- A big teal button with a die on the left; a big card (1.9 x) on the right with the picture of the dealt level (`game/art/ui/dice-thumbs/<name>.jpg`, made by `_tools/art/dice_thumbs.sh`), green-framed and pulsing; a gold star with the number of made levels won at the bottom. No numbers on the cards.
- Tap the die: it spins, the card flicks through pictures, then lands on a new level not won yet. Tap the card: that level opens.
- After a win the big button shows "next" and deals another level straight away; the house goes to the title. Continue then opens the picker on the dice meadow.
- The meadow is open from the start (made levels use beginner pieces only).
- Progress: `user://progress.cfg` gains `dice_won` (made levels won) and `dice_pick` (the dealt one, shown again until won). New game clears both.
- Checks: `godot --headless --path game -- --autotest=dicecheck`.
