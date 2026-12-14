"""A listening montage: the music with the main FX laid over it at the game's own levels,
in the order a child would hear them (hint, pieces, Go, the run, Moss's chug, the win,
the circle wipe, level 02's boing, a fail, the characters' idle sounds).

    _tools/audio/run.sh preview.py       -> previews/audio-preview.ogg (about 40 s)

Levels come from the game itself: each sound's "db" in game/scripts/audio.gd, the Music
bus volume in game/default_bus_layout.tres and the ducking numbers in audio.gd.
"""
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from scipy import signal

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from synth import db, peak_db, read_wav, rms_db, write_wav  # noqa: E402

ROOT = HERE.parent.parent
GAME = ROOT / "game"
SR = 44100
LENGTH = 40.0

# what happens when (seconds, sound id[, extra dB])
EVENTS = [
    (0.8, "hint_tap"), (1.5, "hint_tap"),
    (2.6, "ui_denied"),
    (3.6, "piece_pick"), (3.62, "piece_lift"), (4.5, "piece_wrong"), (4.52, "piece_back"),
    (5.6, "piece_pick"), (5.62, "piece_lift"), (6.4, "piece_snap"), (6.45, "pip_cheer"),
    (7.6, "ui_go"), (7.95, "pip_aim"), (8.2, "pip_aim"), (8.4, "pip_strike"), (8.42, "ball_squeak"),
    (9.3, "ball_bounce", -6), (10.3, "pot_clink"), (10.55, "pot_fall"),
    (11.2, "moss_catch"), (11.95, "honey_glug"), (12.1, "moss_gulp"), (12.3, "honey_glug"), (12.45, "moss_gulp"),
    (12.65, "honey_glug"), (12.8, "moss_gulp"), (13.72, "pot_clink"), (13.75, "moss_yum"),
    (13.9, "moss_pat"), (14.2, "moss_pat"), (14.5, "moss_pat"), (11.2, "pip_cheer"),
    (17.4, "ui_pop"), (19.0, "ui_tap"), (19.02, "ui_wipe"),
    (21.0, "piece_pick"), (21.6, "piece_snap"), (21.65, "pip_cheer"),
    (23.0, "ui_go"), (23.35, "pip_aim"), (23.6, "pip_aim"), (23.8, "pip_strike"), (23.82, "box_whack"),
    (23.98, "glove_boing"), (26.2, "tail_boing"), (26.3, "pip_eep"), (26.5, "hat_pop"), (27.3, "pip_cheer"),
    (28.6, "ball_bounce", -2),
    (30.6, "moss_hmm"), (33.0, "piece_back", -4),
    (34.0, "moss_lick"), (34.5, "moss_lick"), (35.4, "pip_gnaw"), (35.7, "pip_gnaw"), (36.0, "pip_gnaw"), (36.3, "pip_gnaw"),
    (36.9, "moss_yawn"), (38.2, "hint_twinkle"), (38.6, "pip_tail_pat"), (38.95, "pip_tail_pat"),
]
JINGLES = [(15.0, "win"), (30.4, "fail")]
# ball rolling: (start, end, speed curve 0..1 at start and end)
ROLLS = [(8.45, 10.3, 0.55, 0.9), (24.0, 26.15, 0.7, 0.4), (27.0, 28.5, 0.8, 0.5)]
WIPES = [19.02]


def game_numbers():
    src = (GAME / "scripts" / "audio.gd").read_text()
    bank = {}
    for m in re.finditer(r'"([a-z_]+)": \{"file": "([a-z-]+)", "db": (-?[\d.]+)', src):
        bank[m.group(1)] = (m.group(2), float(m.group(3)))
    duck_jingle = float(re.search(r"const DUCK_JINGLE := (-?[\d.]+)", src).group(1))
    duck_wipe = float(re.search(r"const DUCK_WIPE := (-?[\d.]+)", src).group(1))
    bus = (GAME / "default_bus_layout.tres").read_text()
    music_db = float(re.search(r"bus/1/volume_db = (-?[\d.]+)", bus).group(1))
    return bank, duck_jingle, duck_wipe, music_db


def load(path):
    """Any game audio file as mono-or-stereo float at 44.1 kHz."""
    if path.suffix == ".ogg":
        with tempfile.TemporaryDirectory() as d:
            w = Path(d) / "x.wav"
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(path), "-ar", str(SR), str(w)], check=True)
            x, _ = read_wav(w)
            return x
    x, sr = read_wav(path)
    if sr != SR:
        x = signal.resample_poly(x, SR // 100, sr // 100)
    return x


def stereo(x):
    return x if x.ndim == 2 else np.stack([x, x], axis=1)


def add(buf, x, t, gain_db):
    s = int(t * SR)
    x = stereo(x)[: len(buf) - s]
    buf[s:s + len(x)] += x * db(gain_db)


def main():
    bank, duck_jingle, duck_wipe, music_db = game_numbers()
    n = int(LENGTH * SR)
    fx = np.zeros((n, 2))
    # music, with the game's ducking under jingles and wipes
    music = stereo(load(GAME / "audio" / "music" / "meadow-tea.ogg"))
    mus = np.concatenate([music, music])[:n]
    duck = np.zeros(n)
    t = np.arange(n) / SR
    for at, which in JINGLES:
        length = len(load(GAME / "audio" / "music" / f"{which}.ogg")) / SR
        depth = duck_jingle if which == "win" else duck_jingle * 0.5
        duck = np.minimum(duck, depth * envelope(t, at, 0.12, length * 0.8, 1.2))
    for at in WIPES:
        duck = np.minimum(duck, duck_wipe * envelope(t, at, 0.35, 0.6, 1.0))
    fade_in = np.clip(t / 2.0, 0, 1)
    fade_out = np.clip((LENGTH - t) / 2.5, 0, 1)
    mus *= (db(duck + music_db) * fade_in * fade_out)[:, None]
    # one-shots
    for ev in EVENTS:
        at, sid = ev[0], ev[1]
        extra = ev[2] if len(ev) > 2 else 0.0
        file, level = bank[sid]
        add(fx, load(GAME / "audio" / "sfx" / f"{file}.wav"), at, level + extra)
    for at, which in JINGLES:
        add(fx, load(GAME / "audio" / "music" / f"{which}.ogg"), at, 0.0 if which == "win" else -3.0)
    # the rolling loop, pitch and volume following the ball's speed as in level_base.gd
    roll = load(GAME / "audio" / "sfx" / "ball-roll.wav")
    for a, b, s0, s1 in ROLLS:
        k = int((b - a) * SR)
        speed = np.linspace(s0, s1, k)
        pitch = 0.75 + 0.55 * speed
        pos = np.cumsum(pitch) % len(roll)
        x = np.interp(pos, np.arange(len(roll)), roll)
        env = np.clip(speed, 0, 1) * np.clip(np.arange(k) / (0.06 * SR), 0, 1) * np.clip((k - np.arange(k)) / (0.1 * SR), 0, 1)
        add(fx, x * env, a, bank["ball_roll"][1])
    out = mus + fx
    if peak_db(out) > -1.0:      # the game's master limiter, roughly
        out *= db(-1.0 - peak_db(out))
    dest = ROOT / "previews" / "audio-preview.ogg"
    with tempfile.TemporaryDirectory() as d:
        w = Path(d) / "p.wav"
        write_wav(w, out, SR)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(w), "-c:a", "libvorbis", "-q:a", "5", str(dest)], check=True)
    print(f"{dest.relative_to(ROOT)}: {LENGTH:.0f} s, music rms {rms_db(mus[int(2*SR):int(7*SR)]):.1f} dB, "
          f"FX rms {rms_db(fx):.1f} dB, peak {peak_db(out):.1f} dB, {dest.stat().st_size // 1024} KB")


def envelope(t, at, down, hold, back):
    """0..1: glides to 1 over `down`, holds, back to 0 over `back` (the game's duck shape)."""
    e = np.zeros_like(t)
    a = (t - at) / down
    e = np.where((t >= at) & (t < at + down), a, e)
    e = np.where((t >= at + down) & (t < at + down + hold), 1.0, e)
    r = 1 - (t - at - down - hold) / back
    e = np.where((t >= at + down + hold) & (t < at + down + hold + back), r, e)
    return np.clip(e, 0, 1)


if __name__ == "__main__":
    main()
