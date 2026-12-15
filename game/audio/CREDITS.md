# Audio credits

Every sound in the game but one was synthesized from scratch by code in this project
(`_tools/audio/`, run `_tools/audio/run.sh build.py`). No AI models were used. The one
recording (Moss's burp) is CC0 public domain, listed at the bottom. All of it is
royalty-free and safe to ship. Rules: `_shared/audio.md`.

Tools used to make the files (none of them puts a license on what they output):
numpy and scipy (BSD-3-Clause) for the maths, ffmpeg with libvorbis (BSD-style) to
encode Ogg Vorbis.

| File | What it is | Made by | Source | License |
|---|---|---|---|---|
| `music/meadow-tea.ogg` | background music loop, 'Meadow Tea', 100 BPM, 32 bars, 76.8 s, seamless | `_tools/audio/music.py` `render_loop()` | original, synthesized | owned by the project |
| `music/win.ogg` | win jingle, about 2.8 s | `_tools/audio/music.py` `win_jingle()` | original, synthesized | owned by the project |
| `music/fail.ogg` | soft 'aww' fail sting, about 1.7 s | `_tools/audio/music.py` `fail_sting()` | original, synthesized | owned by the project |
| `sfx/ball-roll.wav` | ball rolling loop (pitch and volume follow speed) | `_tools/audio/fx.py` `ball_roll()` | original, synthesized | owned by the project |
| `sfx/ball-bounce.wav` | ball bounce / thud (volume follows impact) | `_tools/audio/fx.py` `ball_bounce()` | original, synthesized | owned by the project |
| `sfx/ball-squeak.wav` | rubber squeak when the ball squashes hard | `_tools/audio/fx.py` `ball_squeak()` | original, synthesized | owned by the project |
| `sfx/piece-pick.wav` | pick up a piece: pop | `_tools/audio/fx.py` `piece_pick()` | original, synthesized | owned by the project |
| `sfx/piece-lift.wav` | piece lifts: small rising whoosh | `_tools/audio/fx.py` `piece_lift()` | original, synthesized | owned by the project |
| `sfx/piece-snap.wav` | piece snaps in: click, pop and sparkle twinkle | `_tools/audio/fx.py` `piece_snap()` | original, synthesized | owned by the project |
| `sfx/piece-back.wav` | piece slides back to the tray: falling whoosh | `_tools/audio/fx.py` `piece_back()` | original, synthesized | owned by the project |
| `sfx/piece-wrong.wav` | piece dropped in the wrong place: soft bonk | `_tools/audio/fx.py` `piece_wrong()` | original, synthesized | owned by the project |
| `sfx/ui-go.wav` | Go button press: chunky boop | `_tools/audio/fx.py` `ui_go()` | original, synthesized | owned by the project |
| `sfx/ui-denied.wav` | grey Go pressed: two low 'nuh-uh' bonks | `_tools/audio/fx.py` `ui_denied()` | original, synthesized | owned by the project |
| `sfx/ui-again.wav` | play-again button: marimba run | `_tools/audio/fx.py` `ui_again()` | original, synthesized | owned by the project |
| `sfx/ui-tap.wav` | arrow and house buttons: wooden tap | `_tools/audio/fx.py` `ui_tap()` | original, synthesized | owned by the project |
| `sfx/ui-pop.wav` | a button pops in | `_tools/audio/fx.py` `ui_pop()` | original, synthesized | owned by the project |
| `sfx/ui-wipe.wav` | circle wipe between levels: whoosh in, whoosh out | `_tools/audio/fx.py` `ui_wipe()` | original, synthesized | owned by the project |
| `sfx/pip-aim.wav` | Pip's aiming wiggle: tiny wooden rattle | `_tools/audio/fx.py` `pip_aim()` | original, synthesized | owned by the project |
| `sfx/pip-strike.wav` | Pip's cue strike: wooden tock | `_tools/audio/fx.py` `pip_strike()` | original, synthesized | owned by the project |
| `sfx/box-whack.wav` | stick whacks the spring box | `_tools/audio/fx.py` `box_whack()` | original, synthesized | owned by the project |
| `sfx/glove-boing.wav` | spring glove punches out: boing | `_tools/audio/fx.py` `glove_boing()` | original, synthesized | owned by the project |
| `sfx/tail-boing.wav` | ball lands on Pip's tail springboard: big BOING | `_tools/audio/fx.py` `tail_boing()` | original, synthesized | owned by the project |
| `sfx/bumper-ding.wav` | level 04: the ball hits the honey bumper: DING-boing | `_tools/audio/fx.py` `bumper_ding()` | original, synthesized | owned by the project |
| `sfx/stop-tok.wav` | level 05: the ball bonks the stop post and turns round | `_tools/audio/fx.py` `stop_tok()` | original, synthesized | owned by the project |
| `sfx/sling-stretch.wav` | level 06: the slingshot's band stretches back | `_tools/audio/fx.py` `sling_stretch()` | original, synthesized | owned by the project |
| `sfx/sling-twang.wav` | level 06: the slingshot flings the ball | `_tools/audio/fx.py` `sling_twang()` | original, synthesized | owned by the project |
| `sfx/rope-creak.wav` | level 15: the rope takes the bucket's weight | `_tools/audio/fx.py` `rope_creak()` | original, synthesized | owned by the project |
| `sfx/wheel-squeak.wav` | level 15: the pulley wheel turns | `_tools/audio/fx.py` `wheel_squeak()` | original, synthesized | owned by the project |
| `sfx/puddle-splash.wav` | level 22: the ball lands in a muddy puddle | `_tools/audio/fx.py` `puddle_splash()` | original, synthesized | owned by the project |
| `sfx/piece-turn.wav` | medium levels: a placed piece is tapped and turns round | `_tools/audio/fx.py` `piece_turn()` | original, synthesized | owned by the project |
| `sfx/pipe-bonk.wav` | medium levels: the ball bonks the back of a pipe turned the wrong way | `_tools/audio/fx.py` `pipe_bonk()` | original, synthesized | owned by the project |
| `sfx/lever-click.wav` | medium levels: the ball presses the lever down | `_tools/audio/fx.py` `lever_click()` | original, synthesized | owned by the project |
| `sfx/gate-creak.wav` | medium levels: the little gate swings open | `_tools/audio/fx.py` `gate_creak()` | original, synthesized | owned by the project |
| `sfx/belt-whirr.wav` | hard levels: the ball rides the conveyor belt | `_tools/audio/fx.py` `belt_whirr()` | original, synthesized | owned by the project |
| `sfx/hedge-rustle.wav` | level 09: the ball flies over the hedge | `_tools/audio/fx.py` `hedge_rustle()` | original, synthesized | owned by the project |
| `sfx/bird-peep.wav` | level 09: a bird pops out of the hedge | `_tools/audio/fx.py` `bird_peep()` | original, synthesized | owned by the project |
| `sfx/block-tok-0.wav` | level 08: domino block 1 of the row falls | `_tools/audio/fx.py` `<lambda>()` | original, synthesized | owned by the project |
| `sfx/block-tok-1.wav` | level 08: domino block 2 of the row falls | `_tools/audio/fx.py` `<lambda>()` | original, synthesized | owned by the project |
| `sfx/block-tok-2.wav` | level 08: domino block 3 of the row falls | `_tools/audio/fx.py` `<lambda>()` | original, synthesized | owned by the project |
| `sfx/block-tok-3.wav` | level 08: domino block 4 of the row falls | `_tools/audio/fx.py` `<lambda>()` | original, synthesized | owned by the project |
| `sfx/block-tok-4.wav` | level 08: domino block 5 of the row falls | `_tools/audio/fx.py` `<lambda>()` | original, synthesized | owned by the project |
| `sfx/block-tok-5.wav` | level 08: domino block 6 of the row falls | `_tools/audio/fx.py` `<lambda>()` | original, synthesized | owned by the project |
| `sfx/block-clonk.wav` | level 08: the last block falls on the honey pot | `_tools/audio/fx.py` `block_clonk()` | original, synthesized | owned by the project |
| `sfx/fan-clack.wav` | level 07: the ball lands on the paddle wheel and spins it | `_tools/audio/fx.py` `fan_clack()` | original, synthesized | owned by the project |
| `sfx/fan-whirr.wav` | level 07: the fan blows the leaf boat along | `_tools/audio/fx.py` `fan_whirr()` | original, synthesized | owned by the project |
| `sfx/seesaw-thump.wav` | level 03: the ball slams the seesaw's end down | `_tools/audio/fx.py` `seesaw_thump()` | original, synthesized | owned by the project |
| `sfx/pot-launch.wav` | level 03: the seesaw flings the honey pot up | `_tools/audio/fx.py` `pot_launch()` | original, synthesized | owned by the project |
| `sfx/pip-eep.wav` | Pip's surprised 'eep' (synth squeak) | `_tools/audio/fx.py` `pip_eep()` | original, synthesized | owned by the project |
| `sfx/hat-pop.wav` | Pip's hat pops up | `_tools/audio/fx.py` `hat_pop()` | original, synthesized | owned by the project |
| `sfx/pip-cheer.wav` | Pip cheers: three rising squeaks | `_tools/audio/fx.py` `pip_cheer()` | original, synthesized | owned by the project |
| `sfx/pip-gnaw.wav` | Pip gnaws his stick: one crunch | `_tools/audio/fx.py` `pip_gnaw()` | original, synthesized | owned by the project |
| `sfx/pip-tail-pat.wav` | Pip's tail pats the ground | `_tools/audio/fx.py` `pip_tail_pat()` | original, synthesized | owned by the project |
| `sfx/moss-lick.wav` | Moss licks honey off his paw: slurp | `_tools/audio/fx.py` `moss_lick()` | original, synthesized | owned by the project |
| `sfx/moss-yawn.wav` | Moss yawns: soft low hum | `_tools/audio/fx.py` `moss_yawn()` | original, synthesized | owned by the project |
| `sfx/moss-tap.wav` | Moss taps his foot | `_tools/audio/fx.py` `moss_tap()` | original, synthesized | owned by the project |
| `sfx/moss-catch.wav` | Moss catches the pot: soft thump | `_tools/audio/fx.py` `moss_catch()` | original, synthesized | owned by the project |
| `sfx/moss-gulp.wav` | Moss gulps honey | `_tools/audio/fx.py` `moss_gulp()` | original, synthesized | owned by the project |
| `sfx/honey-glug.wav` | honey glugs out of the pot | `_tools/audio/fx.py` `honey_glug()` | original, synthesized | owned by the project |
| `sfx/moss-pat.wav` | Moss pats his belly | `_tools/audio/fx.py` `moss_pat()` | original, synthesized | owned by the project |
| `sfx/moss-burp.wav` | after the chug (random pick): a big friendly burp | `_tools/audio/fx.py` `moss_burp()` (trims and pitches up a recording) | BigSoundBank "Burp #6" (sound 3250) | CC0 |
| `sfx/moss-nom.wav` | after the chug (random pick): nom nom nom munches | `_tools/audio/fx.py` `moss_nom()` | original, synthesized | owned by the project |
| `sfx/moss-yum.wav` | after the chug (random pick): a happy 'mm-YUM!' hum, no words | `_tools/audio/fx.py` `moss_yum()` | original, synthesized | owned by the project |
| `sfx/moss-hmm.wav` | Moss shrugs: puzzled 'hmm?' | `_tools/audio/fx.py` `moss_hmm()` | original, synthesized | owned by the project |
| `sfx/pot-clink.wav` | honey pot wobbles / is set down: clay clink | `_tools/audio/fx.py` `pot_clink()` | original, synthesized | owned by the project |
| `sfx/pot-fall.wav` | honey pot falls: gentle slide-whistle whoosh | `_tools/audio/fx.py` `pot_fall()` | original, synthesized | owned by the project |
| `sfx/hint-twinkle.wav` | hint sparkle twinkle | `_tools/audio/fx.py` `hint_twinkle()` | original, synthesized | owned by the project |
| `sfx/hint-tap.wav` | hint glove taps | `_tools/audio/fx.py` `hint_tap()` | original, synthesized | owned by the project |
| `sfx/pipe-rumble.wav` | level 17: the ball rolls round inside the pipe | `_tools/audio/fx.py` `pipe_rumble()` | original, synthesized | owned by the project |
| `sfx/pipe-pop.wav` | level 17: the ball pops out of the pipe | `_tools/audio/fx.py` `pipe_pop()` | original, synthesized | owned by the project |

Third-party audio (CC0 / public domain only, with exact URL):

- `sfx/moss-burp.wav` starts from "Burp #6" by BigSoundBank, https://bigsoundbank.com/burp-6-s3250.html,
  CC0 (public domain), no credit required. Downloaded 2026-12-14; the trimmed source is
  `_tools/audio/sources/burp-6-bigsoundbank-3250.wav`.
