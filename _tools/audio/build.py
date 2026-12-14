"""Builds every sound in the game from code, and its credits.

    _tools/audio/run.sh build.py            (or: _tools/audio/.venv/bin/python -I _tools/audio/build.py)
    ... build.py fx ball_roll pip_eep       (only some FX)
    ... build.py music                      (only the music and stings)

Writes:
    game/audio/music/meadow-tea.ogg   background loop (Ogg Vorbis, seamless)
    game/audio/music/win.ogg          win jingle
    game/audio/music/fail.ogg         soft 'aww' fail sting
    game/audio/sfx/<name>.wav         every FX (mono 16-bit, 32 kHz)
    game/audio/CREDITS.md             every file, how it was made, its license
Then reimports the audio in Godot.

Needs: the venv in _tools/audio/.venv (numpy, scipy: `uv venv _tools/audio/.venv &&
VIRTUAL_ENV=_tools/audio/.venv uv pip install numpy scipy`), ffmpeg with libvorbis.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import fx  # noqa: E402
import music  # noqa: E402
from synth import convolve, fade, normalize, peak_db, reverb_ir, rms_db, write_wav, db  # noqa: E402

ROOT = HERE.parent.parent
OUT = ROOT / "game" / "audio"
MUSIC_FILES = {
    "meadow-tea.ogg": ("render_loop", "background music loop, 'Meadow Tea', 100 BPM, 32 bars, 76.8 s, seamless"),
    "win.ogg": ("win_jingle", "win jingle, about 2.8 s"),
    "fail.ogg": ("fail_sting", "soft 'aww' fail sting, about 1.7 s"),
}
# FX loudness: every effect is levelled to this RMS (while it sounds), peaks kept under -1 dBFS.
FX_RMS = -15.0
FX_PEAK = -1.0
# Loops get no room reverb (it would smear the loop point).
DRY = {"ball_roll"}


def encode_ogg(x, sr, path, quality):
    with tempfile.TemporaryDirectory() as d:
        wav = Path(d) / "x.wav"
        write_wav(wav, x, sr)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-c:a", "libvorbis",
                        "-q:a", str(quality), "-map_metadata", "-1", str(path)], check=True)


def build_music():
    (OUT / "music").mkdir(parents=True, exist_ok=True)
    for name, (func, _) in MUSIC_FILES.items():
        x = getattr(music, func)()
        q = 3 if name == "meadow-tea.ogg" else 4
        encode_ogg(x, music.SR, OUT / "music" / name, q)
        print(f"  music/{name}: {len(x) / music.SR:.2f} s, peak {peak_db(x):.1f} dB, rms {rms_db(x):.1f} dB")


def finish_fx(name, x):
    sr = fx.SR
    if name not in DRY:
        ir = reverb_ir(sr, 0.5, 0.35, np.random.default_rng(99), stereo=False, damp=4000, predelay=0.006)
        x = np.concatenate([x, np.zeros(int(0.15 * sr))])
        x = x + convolve(x, ir) * 0.12
        # trim the silent end
        loud = np.nonzero(np.abs(x) > np.max(np.abs(x)) * db(-50))[0]
        x = x[:loud[-1] + 1] if len(loud) else x
        x = fade(x, sr, 0.001, min(0.03, len(x) / sr * 0.2))
    x = x - np.mean(x) if name in DRY else x
    gain = db(FX_RMS - rms_db(x))
    x = x * gain
    if peak_db(x) > FX_PEAK:
        x = normalize(x, FX_PEAK)
    return x


def build_fx(only=None):
    (OUT / "sfx").mkdir(parents=True, exist_ok=True)
    for name, (func, _) in fx.FX.items():
        if only and name not in only:
            continue
        x = finish_fx(name, func())
        path = OUT / "sfx" / f"{name.replace('_', '-')}.wav"
        write_wav(path, x, fx.SR)
        print(f"  sfx/{path.name}: {len(x) / fx.SR:.2f} s, peak {peak_db(x):.1f} dB, rms {rms_db(x):.1f} dB")


def write_credits():
    lines = [
        "# Audio credits",
        "",
        "Every sound in the game but one was synthesized from scratch by code in this project",
        "(`_tools/audio/`, run `_tools/audio/run.sh build.py`). No AI models were used. The one",
        "recording (Moss's burp) is CC0 public domain, listed at the bottom. All of it is",
        "royalty-free and safe to ship. Rules: `_shared/audio.md`.",
        "",
        "Tools used to make the files (none of them puts a license on what they output):",
        "numpy and scipy (BSD-3-Clause) for the maths, ffmpeg with libvorbis (BSD-style) to",
        "encode Ogg Vorbis.",
        "",
        "| File | What it is | Made by | Source | License |",
        "|---|---|---|---|---|",
    ]
    for name, (func, desc) in MUSIC_FILES.items():
        lines.append(f"| `music/{name}` | {desc} | `_tools/audio/music.py` `{func}()` | original, synthesized | owned by the project |")
    for name, (func, desc) in fx.FX.items():
        f = name.replace("_", "-") + ".wav"
        if name == "moss_burp":
            lines.append(f"| `sfx/{f}` | {desc} | `_tools/audio/fx.py` `{func.__name__}()` (trims and pitches up a recording) | "
                         "BigSoundBank \"Burp #6\" (sound 3250) | CC0 |")
            continue
        lines.append(f"| `sfx/{f}` | {desc} | `_tools/audio/fx.py` `{func.__name__}()` | original, synthesized | owned by the project |")
    lines += ["", "Third-party audio (CC0 / public domain only, with exact URL):", "",
              "- `sfx/moss-burp.wav` starts from \"Burp #6\" by BigSoundBank, https://bigsoundbank.com/burp-6-s3250.html,",
              "  CC0 (public domain), no credit required. Downloaded 2026-12-14; the trimmed source is",
              "  `_tools/audio/sources/burp-6-bigsoundbank-3250.wav`."]
    (OUT / "CREDITS.md").write_text("\n".join(lines) + "\n")


def reimport():
    """Imports the new files, sets the loops to loop (forward), imports again."""
    godot = ["godot", "--headless", "--path", str(ROOT / "game"), "--import"]
    subprocess.run(godot, check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    changed = False
    for name in DRY:
        imp = OUT / "sfx" / (name.replace("_", "-") + ".wav.import")
        if imp.exists():
            t = imp.read_text()
            n = t.replace("edit/loop_mode=0", "edit/loop_mode=2")
            if n != t:
                imp.write_text(n)
                changed = True
    if changed:
        subprocess.run(godot, check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("reimported in Godot")


def main():
    flags = [a for a in sys.argv[1:] if a.startswith("--")]
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    what = args[0] if args else "all"
    if what in ("all", "music"):
        build_music()
    if what in ("all", "fx"):
        build_fx(set(args[1:]) or None)
    write_credits()
    if "--no-import" not in flags:
        reimport()


if __name__ == "__main__":
    main()
