# Audio - how the game sounds, and the rules for every sound

status: active (2026-12-14)

## What it sounds like
- Music: one gentle, cheerful storybook loop that plays all the time, "Meadow Tea": an original tune in F major at 100 BPM, 32 bars (76.8 s), looping seamlessly. Marimba melody, a soft marimba counter-line in broken chords, a little glockenspiel in the middle section and the last eight bars, plucked bass, a warm pad, shaker and brushes, a very soft kick. Calm enough to hear all day: no harsh highs (everything above about 8.5 kHz is rolled off), a gentle dynamic range.
- Stings: a short win jingle (a marimba run up and a sparkling chord, about 2.8 s) and a soft "aww" fail sting (a falling hummed tone over two drooping notes, about 1.7 s). The music ducks under both.
- Sound effects: cartoon, soft, non-verbal, never scary. Characters "talk" only in synth squeaks and hums (Pip's "eep" and cheer, Moss's "hmm?", yawn, burp, "nom nom" and "mm-yum"), never words.
- Wordless speaker button in the top-right corner turns all sound on and off; the choice is remembered (`user://settings.cfg`).

## Licensing rules (never bend)
1. First choice: sounds we synthesize ourselves with code. The project owns them outright. The generators live in `_tools/audio/`, so every sound can be regenerated and tweaked.
2. Allowed supplement: CC0 / public-domain audio only (for example Kenney.nl audio packs, which are CC0). Write the exact URL and the license for each file in `game/audio/CREDITS.md`.
3. Not allowed: anything CC-BY-NC, "free for personal use", unknown or unclear licenses, and AI models whose outputs or weights carry non-commercial terms (for example MusicGen's weights are CC-BY-NC, so it is out). Before using any AI audio tool, check its output license and write it down here; if it is unclear, don't use it.
4. Every file in `game/audio/` has a line in `game/audio/CREDITS.md`: the file, what it is, how it was made, its source and license. `_tools/audio/build.py` writes that file.
5. Tools are installed user-level only, never with sudo.

Today every sound is rule 1: synthesized by our own code. No samples, recordings, sound libraries or AI models were used. The tools that made them (numpy, scipy, ffmpeg with libvorbis) put no license on what they output.

## How it is made
- `_tools/audio/synth.py`: the synthesis kit (oscillators, envelopes, filters, noise, a convolution reverb, and the instruments: marimba, glockenspiel, plucked bass, pad, shaker, brush, soft kick).
- `_tools/audio/music.py`: the music loop and the two stings (the tune is written out note by note there).
- `_tools/audio/fx.py`: every sound effect, one function each, and the table of them.
- `_tools/audio/build.py`: renders everything into `game/audio/`, levels the FX (each to the same loudness, peaks under -1 dBFS), writes `CREDITS.md` and reimports in Godot.
- `_tools/audio/preview.py`: renders `previews/audio-preview.ogg`, a 40 s montage of the music with the main FX at the game's own levels, to listen to without the emulator.
- Run: `_tools/audio/run.sh build.py` (all), `... build.py fx pip_eep moss_gulp` (some FX), `... build.py music`, `_tools/audio/run.sh preview.py`. `run.sh` makes its own venv in `_tools/audio/.venv` (numpy, scipy, with `uv`) the first time. ffmpeg (with libvorbis) must be installed.

## Formats and size
- Music and stings: Ogg Vorbis, 44.1 kHz stereo (`game/audio/music/`). The loop is set to loop in code (`Audio`).
- FX: short mono 16-bit WAV at 32 kHz (`game/audio/sfx/`), imported by Godot with QOA compression. The rolling sound is a WAV loop (its `.import` has `edit/loop_mode=2`, set by `build.py`).
- APK growth with all audio: about 1.2 MB (music 0.8 MB, the other 0.4 MB).

## In the game
- Autoload `Audio` (`game/scripts/audio.gd`): the music player (never restarts on a level change), the jingle player, a fixed pool of 14 FX players, the rolling loop, the speaker button. Its `BANK` lists every FX with its level in the mix (`db`), how many voices of it may play at once (`max`, a new one takes over the oldest), and the shortest gap between two starts (`gap`). Every repeated FX gets a random pitch of +-5%.
- Buses (`game/default_bus_layout.tres`): Master (hard limiter at -0.5 dB), Music (-16 dB), SFX (0 dB). Jingles play on SFX so they are as clear as the FX.
- Mix: every FX file is levelled to the same loudness (-15 dB RMS); the music sits about 13-17 dB under the main FX, idle character sounds a little closer. The music ducks 14 dB under the win jingle, 7 dB under the fail sting, and 7 dB while the circle wipe changes level, then glides back.
- Character sounds are keyed in their animations (`"sfx": [[time, "id"], ...]` in `anim()`, see `game/characters/character_rig.gd`), so they always line up with the move.
- The ball: the rolling loop follows its speed (higher and louder when faster) and goes quiet when it is in the air; bounces are louder the faster it hit.
- Checks: `godot --headless --path game -- --autotest=audio` (buses; every sound loads; every Moss and Pip animation has a sound or a written reason to be silent; every sound the code plays exists and every sound in the bank is used; the pool never grows). Each level autotest also checks that every event of its run made its sound, and the soak test checks the level-change and button sounds and that the audio players never grow.

## Every sound and when it plays

| Sound | When |
|---|---|
| music loop | always (fades in at app start) |
| win jingle | the star bounces in after Moss's chug |
| fail sting ("aww") | a run misses; Moss shrugs |
| `ball_roll` (loop) | the ball rolls on something; pitch and volume follow its speed |
| `ball_bounce` | the ball hits something (volume by impact speed) |
| `ball_squeak` | the ball squashes hard (cue strike, hard hits, the springboard) |
| `piece_pick`, `piece_lift` | a piece is picked up (pop and a small rising whoosh) |
| `piece_snap` | a piece snaps in (click, pop, sparkle twinkle) |
| `piece_back` | a piece slides back to the tray; ball and pot glide back after a miss (softer) |
| `piece_wrong` | a piece is dropped out in the machine, not in its spot (soft bonk, then it slides back) |
| `ui_go` | Go pressed |
| `ui_denied` | grey Go pressed ("nuh-uh" bonks with the wiggle) |
| `ui_again` | play-again button |
| `ui_tap` | next-level arrow and house buttons |
| `ui_pop` | a button pops in |
| `ui_wipe` | the circle wipe between levels |
| `pip_aim` | Pip's two aiming wiggles (tiny wooden rattle) |
| `pip_strike` | Pip's cue strike (wooden tock) |
| `box_whack`, `glove_boing` | level 02: the stick whacks the spring box; the glove punches out |
| `tail_boing` | level 02: the ball lands on Pip's tail springboard |
| `bumper_ding` | level 04: the ball hits the honey bumper (bright two-note bell over a short rubbery boing) |
| `stop_tok` | level 05: the ball bonks the stop post and turns round |
| `sling_stretch` | level 06: the slingshot's band stretches back (rubbery creak) |
| `sling_twang` | level 06: the slingshot lets go (TWANG, then an airy fwip) |
| `seesaw_thump` | level 03: the ball slams the seesaw's raised end down (big hollow wooden thump) |
| `pot_launch` | level 03: the seesaw flings the honey pot up (rising slide-whistle "fwoop") |
| `pip_eep`, `hat_pop` | Pip's boing reaction (synth squeak, hat pops up); `hat_pop` also when he pushes his hat back up (idle) |
| `pip_cheer` | a piece snaps in; Pip's happy dance starts |
| `pip_gnaw` | idle: four crunches as he gnaws his stick |
| `pip_tail_pat` | idle: his tail slaps the ground |
| `moss_lick` | idle: licks honey off his paw (two slurps) |
| `moss_yawn` | idle: big yawn (soft low hum) |
| `moss_tap` | idle: foot taps |
| `moss_catch` | Moss catches the pot (soft thump) |
| `honey_glug`, `moss_gulp` | the chug: glug-gulp three times |
| `pot_clink` | the ball hits the pot (wobble); the pot lands; Moss sets the empty pot down |
| `moss_burp` / `moss_nom` / `moss_yum`, `moss_pat` | after the chug, one of three at random (never the same twice in a row): a little real burp (the only recording in the game: CC0, pitched up to sound like a kid, see `_tools/audio/sources/`), "nom nom nom" munches, or a happy wordless "mm-YUM!" hum; then three belly pats |
| `moss_hmm` | Moss shrugs after a miss ("hmm?") |
| `pot_fall` | the pot starts to fall (gentle slide-whistle whoosh) |
| `hint_tap` | level 01: the hint hand taps (picking up the ghost plank, tapping Go) |
| `hint_twinkle` | level 02: the quiet hint sparkle blinks |

Silent on purpose: Moss's glance and Pip's peek (only the eyes move), and Pip's looping happy dance (he cheers once as it starts).
