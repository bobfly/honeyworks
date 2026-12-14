# screens - one note per menu screen

One job: describe each screen outside the levels (the title screen and its panels) once, so the code and the design agree.

## Inputs
- Working (this screen): `screens/<slug>.md`
- Reference (every screen): `_shared/game-pillars.md` (the player is 5 and can't read: icons first, labels only for grown-ups; touch targets of at least 160 px)
- Reference (every screen): `_shared/art-style.md`, `_shared/palette.md`, `_shared/audio.md`

Do NOT load: levels, parts, characters (beyond the ones the screen shows).

## Process
1. Write `screens/<slug>.md`: what is on it, what every button does, how back works.
2. Build it in `game/scenes/` and `game/scripts/`, with an autotest.
3. Set `status: built` once the autotest passes and it has been clicked through on the emulator.

## Check
Bob tries every button on the tablet (or the emulator) and says yes.
