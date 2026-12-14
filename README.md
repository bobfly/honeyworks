# Moss & Pip's Honeyworks

An original cartoon chain-reaction puzzle game for a young child, made in Godot 4.8 for an
Android tablet (an iPad version is next). Moss the bear wants his honey; Pip the beaver
helps. The player drags a few parts into place, presses Go and watches the contraption
roll the honey pot to Moss. Two levels so far, a title screen with settings, original
art, music and sounds (all made by code in `_tools/`).

How the folders are organised, and how designs move from idea to game: [AGENTS.md](AGENTS.md).

## Open and run

1. Install Godot 4.8 (stable) from godotengine.org.
2. Open `game/project.godot` in Godot. The first time, it re-imports all the art and sound (a minute).
3. Press Play. The game opens on the title screen.

## Self-checks

Headless, from the project folder (each prints `AUTOTEST PASS` and exits 0):

```bash
for m in audio menu solve fail solve2 fail2a fail2b; do godot --headless --path game -- --autotest=$m; done
godot --headless --path game --fixed-fps 60 -- --autotest=soak
```

## Android

The export preset is `Android` in `game/export_presets.cfg`. `setup/run-on-emulator.sh`
starts the tablet emulator, installs `build/honeyworks-debug.apk` and launches the game.
Setup details (SDK, JDK, debug keystore, emulator): [setup/dev-environment.md](setup/dev-environment.md).

## iPad / iOS

Exporting for iPad needs a Mac with Xcode and Godot 4.8 (with its iOS export templates),
plus an Apple developer account to sign and install on a device. Set up on Bob's Mac
(Xcode 27.2, Godot 4.8 from Homebrew, team QY76X6Z282). The "iOS" export preset writes an
Xcode project to `build/ios/`. With the iPad plugged in and unlocked:

```bash
setup/run-on-ipad.sh
```

The game is laid out on a 1920x1200 stage. On the iPad's 4:3 screen the stage sits in
the middle and sky and grass fill the extra space (`Game.margin`); the top corner buttons
move to the real screen corners. The official templates have no arm64 simulator build,
so test on the real iPad rather than the iOS Simulator.

## Tools

The art, logo, icon and sound generators live in `_tools/` (Python). The sound and logo
tools make their own virtual environments on first use with `uv`
(`_tools/audio/run.sh`, `_tools/art/run.sh`). `.mcp.json` points the Godot MCP server at
Godot through `GODOT_PATH`; on a Mac set it, for example
`export GODOT_PATH=/Applications/Godot.app/Contents/MacOS/Godot`.

## Credits

Everything in the game is original, except the Fredoka font (SIL Open Font License).
See [game/CREDITS.md](game/CREDITS.md).
