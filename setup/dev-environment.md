# Dev environment (set up 2026-12-14)

Everything needed to build the Godot game and run it on an emulated Galaxy Tab A9+ (SM-X210). Nothing needed sudo.

| What | Version | Where |
|---|---|---|
| Godot (standard, not .NET) | 4.8.stable.official.6b1d9928d (latest stable, released 2026-12-10) | `~/.local/opt/godot-4.8/`, run as `godot` (`~/.local/bin/godot`) |
| Android export templates | 4.8.stable | `~/.local/share/godot/export_templates/4.8.stable/` (android_debug.apk, android_release.apk, android_source.zip, version.txt) |
| Android SDK | from Android Studio | `~/Android/Sdk` |
| JDK | JetBrains Runtime 25.0.4.1 (bundled with Android Studio) | `/opt/android-studio/jbr` |
| Android Studio | build AI-262.10968.63 | `/opt/android-studio` |
| Debug keystore | alias `androiddebugkey`, store and key password `android` | `~/.local/share/godot/keystores/debug.keystore` |

Both Godot downloads were checked against the release's `SHA512-SUMS.txt` (OK). Only the Android templates were unpacked from the `.tpz`; desktop and web templates were left out because the game targets Android only.

## SDK packages

- platform-tools 37.0.1, emulator 37.2.12, cmdline-tools latest
- build-tools 34.0.0, 36.0.0, 36.1.0; platforms android-35, 36, 37.0; NDK 28.2.13676358
- Added today: system image `android-34;google_apis;x86_64`

## Emulator: `TabA9Plus`

- Android 14 (API 34), Google APIs, x86_64; 1920x1200, 240 dpi, landscape, 4 GB RAM, 8 GB data
- KVM works: `/dev/kvm` is open to all users, so no group change was needed
- First boot (headless): `sys.boot_completed = 1`, `wm size` 1920x1200, `wm density` 240. Then shut down.
- AVDs on this machine live in `~/.config/.android/avd`, not `~/.android/avd`. The command-line emulator only finds them with `ANDROID_AVD_HOME` set:

```bash
ANDROID_AVD_HOME=~/.config/.android/avd ~/Android/Sdk/emulator/emulator -avd TabA9Plus
```

Android Studio's Device Manager already sees it.

## Things to know

- **In Godot, set these once** under Editor Settings > Export > Android: Android SDK path `~/Android/Sdk`, Java SDK path `/opt/android-studio/jbr`, and the debug keystore above. I didn't write these settings yet.
- **The JDK may need changing.** Godot's docs ask for JDK 17, and Android Studio bundles JDK 25. The plain APK export only needs keytool and apksigner, so 25 is fine for it. If a Gradle build fails, point Godot at Temurin 21 instead (`~/.local/share/mise/installs/java/temurin-21`).
- The real SM-X210 runs Android 14 or newer, so API 34 matches it. The tablet's GPU (Adreno 610) is modest, so use Godot's Mobile or Compatibility renderer, and test speed on the real tablet as well.

## How to run (level 01, set up 2026-12-14)

Godot's editor settings now point at `~/Android/Sdk`, `/opt/android-studio/jbr` and the debug keystore. The old file is kept as `~/.config/godot/editor_settings-4.8.tres.bak-2026-12-14`. The export preset is `game/export_presets.cfg` ("Android": arm64-v8a + x86_64, no Gradle).

**Quickest way:** `setup/run-on-emulator.sh` starts TabA9Plus on Hyprland workspace 5 if it isn't running, moves its windows there, waits for boot, installs the APK if it changed, and launches the game. Use `WORKSPACE=3 setup/run-on-emulator.sh` for another workspace. Hyprland 0.57 takes Lua in `hyprctl dispatch` (e.g. `hl.dsp.exec_cmd(..., { workspace = '5 silent' })`); the old `exec [workspace 5 silent] ...` form no longer works, and the exec rule only catches the emulator's first window, so the script moves the rest.

```bash
setup/run-on-emulator.sh
```

The individual steps:

Check the levels without a window (each must print `AUTOTEST PASS`; add `--soak-cycles=150` for a long leak hunt; level 01 is `solve` and `fail`, level 02 is `solve2`, `fail2a` and `fail2b`):

```bash
for m in audio menu solve fail solve2 fail2a fail2b; do godot --headless --path game -- --autotest=$m | grep AUTOTEST; done
```

Memory soak (50 rounds of both levels and the title screen in about 70 s; must print `AUTOTEST PASS`; add `--soak-cycles=150` for a long leak hunt):

```bash
godot --headless --path game --fixed-fps 60 -- --autotest=soak | grep -E "^SOAK L|AUTOTEST"
```

The emulator runs on the computer's real graphics card (`-gpu host`). The software renderer (`EMU_GPU=swiftshader_indirect setup/run-on-emulator.sh`) runs at about 9 fps and looks choppy; it is only a fallback. Frame rate on the emulator is a rough guide only: the real tablet has a different GPU and possibly a 90/120 Hz screen. The debug APK logs a `PERF` line every 2 s: `adb logcat -s godot | grep PERF`.

The app opens on the title screen; Continue goes to the highest level reached. To start completely fresh (no Continue, default volumes) on the emulator, clear the app's data: `adb shell pm clear org.mossandpip.honeyworks`.

Start the emulator with a window:

```bash
ANDROID_AVD_HOME=~/.config/.android/avd ~/Android/Sdk/emulator/emulator -avd TabA9Plus -no-snapshot-save &
```

Export the debug APK (lands in `build/` at the repo root):

```bash
godot --headless --path game --export-debug Android ../build/honeyworks-debug.apk
```

Install and launch:

```bash
adb install -r build/honeyworks-debug.apk && adb shell monkey -p org.mossandpip.honeyworks -c android.intent.category.LAUNCHER 1
```

On first launch Android shows a "Viewing full screen" tip; tap "Got it". A SystemUI crash in logcat on boot is an emulator quirk, not the game.

## Audio tools (added 2026-12-14)

The sound generators in `_tools/audio/` need numpy and scipy. They live in their own venv, `_tools/audio/.venv`, made with `uv` (user-level, no sudo); `_tools/audio/run.sh` makes it on first use. ffmpeg (system, with libvorbis) encodes the Ogg files. Recording what the emulator plays, for checking: `parecord -d "$(pactl get-default-sink).monitor" --file-format=wav out.wav`.

## Art tools (logo added 2026-12-14)

`python3 -I _tools/art/build.py [characters] [props] [ui] [logo] [background]` draws the art (system Python, plus `rsvg-convert` and ImageMagick). The title logo needs fontTools, so it runs in its own venv, `_tools/art/.venv`, made with `uv` by `_tools/art/run.sh` on first use: `_tools/art/run.sh logo.py [preview.png]`. The font is Fredoka (SIL OFL), kept as the variable font with its license in `_tools/art/fonts/`; `_tools/art/run.sh make_font.py` writes the game's static `game/fonts/Fredoka-SemiBold.ttf`. App icon: `python3 -I _tools/art/icon.py`.

## Godot MCP (added 2026-12-14)

The open-source Coding-Solo Godot MCP server (`@coding-solo/godot-mcp` 0.1.1, MIT, github.com/Coding-Solo/godot-mcp) is registered for this project in `.mcp.json`, pinned to that version, with `GODOT_PATH` pointing at the Godot 4.8 binary. It runs through `npx` and needs no account or key. Tools: launch_editor, run_project, get_debug_output, stop_project, get_godot_version, list_projects, get_project_info, create_scene, add_node, load_sprite, save_scene, get_uid, update_project_uids, export_mesh_library.

Claude Code asks once to approve project MCP servers: start `claude` in this folder and accept `godot`. Remove it with `claude mcp remove godot -s project`.

For Codex or Gemini CLI, add the same command (`npx -y @coding-solo/godot-mcp@0.1.1`, env `GODOT_PATH=...`) under `[mcp_servers.godot]` in `~/.codex/config.toml` or `mcpServers` in `~/.gemini/settings.json`. Those configs were not changed.
