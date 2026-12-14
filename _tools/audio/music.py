"""The background music loop and the two music stings, all written and synthesized here.

"Meadow Tea" - an original 32-bar tune in F major at 100 BPM (76.8 s), storybook style:
marimba melody, a soft marimba counter-line in broken chords, a little glockenspiel in the
middle section, a plucked bass, a warm pad, shaker and brushes, a very soft kick.
It loops seamlessly: the piece is rendered with two bars of overhang and the overhang
(note tails and reverb) is folded back onto the start.

Also: the win jingle (about 2.6 s) and the soft "aww" fail sting (about 1.6 s).
"""
import numpy as np

from synth import *

SR = 44100
BPM = 100
BEAT = 60 / BPM
BAR = 4 * BEAT

# ---------- the tune ----------
# Notes are MIDI numbers. F4 = 65, A4 = 69, C5 = 72, F5 = 77.
F3, G3, A3, Bb3, C4, D4, E4, F4, G4, A4, Bb4, C5, D5, E5, F5, G5, A5 = 53, 55, 57, 58, 60, 62, 64, 65, 67, 69, 70, 72, 74, 76, 77, 79, 81

# chord per bar: root (bass, octave 2) and the chord tones for pad and counter-line
CHORDS = {
    "F": (41, [F3, A3, C4, F4]), "Dm": (38, [D4 - 12, F3, A3, D4]), "Bb": (34, [Bb3 - 12, D4 - 12, F3, Bb3]),
    "C": (36, [C4 - 12, E4 - 12, G3, C4]), "Am": (33, [A3 - 12, C4 - 12, E4 - 12, A3]), "Gm": (31, [G3 - 12, Bb3 - 12, D4 - 12, G3]),
    "Bb/C": (34, [Bb3 - 12, D4 - 12, F3, Bb3]),
}

A_CHORDS = ["F", "Dm", "Bb", "C", "F", "Am", ("Bb", "C"), "F"]
A2_CHORDS = ["F", "Dm", "Gm", "C", "F", "Dm", ("Bb", "C"), "F"]
B_CHORDS = ["Bb", "C", "Am", "Dm", "Gm", "C", "Bb", "C"]

# melody: per bar, [(beat, note, beats)]
A_MEL = [
    [(0, A4, 1), (1, C5, 1), (2, F5, 1.5), (3.5, E5, 0.5)],
    [(0, D5, 1.5), (1.5, C5, 0.5), (2, A4, 2)],
    [(0, Bb4, 1), (1, D5, 1), (2, F5, 1), (3, D5, 1)],
    [(0, C5, 1.5), (1.5, Bb4, 0.5), (2, A4, 1), (3, G4, 1)],
    [(0, A4, 1), (1, C5, 1), (2, F5, 1.5), (3.5, G5, 0.5)],
    [(0, E5, 1.5), (1.5, C5, 0.5), (2, A4, 2)],
    [(0, D5, 1), (1, Bb4, 1), (2, C5, 1), (3, E5, 1)],
    [(0, F5, 2), (2, C5, 1), (3, A4, 1)],
]
A2_MEL = [
    [(0, C5, 0.5), (0.5, A4, 0.5), (1, C5, 1), (2, F5, 2)],
    [(0, F5, 1), (1, E5, 0.5), (1.5, D5, 0.5), (2, A4, 2)],
    [(0, Bb4, 1), (1, D5, 1), (2, G5, 1.5), (3.5, F5, 0.5)],
    [(0, E5, 1), (1, D5, 1), (2, C5, 2)],
    [(0, A4, 0.5), (0.5, Bb4, 0.5), (1, C5, 1), (2, F5, 1), (3, E5, 1)],
    [(0, D5, 1), (1, E5, 1), (2, F5, 2)],
    [(0, D5, 1), (1, C5, 1), (2, Bb4, 1), (3, G4, 1)],
    [(0, A4, 1), (1, C5, 1), (2, F5, 2)],
]
B_MEL = [
    [(0, D5, 2), (2, F5, 2)],
    [(0, E5, 2), (2, C5, 2)],
    [(0, C5, 2), (2, E5, 2)],
    [(0, D5, 3), (3, A4, 1)],
    [(0, Bb4, 2), (2, D5, 2)],
    [(0, C5, 1), (1, E5, 1), (2, G5, 2)],
    [(0, F5, 2), (2, D5, 2)],
    [(0, E5, 1.5), (1.5, D5, 0.5), (2, C5, 2)],
]
# the last bar leaves room for the loop to come round to the first A4
A3_MEL = A_MEL[:7] + [[(0, F5, 2), (2, C5, 2)]]

SECTIONS = [("A", A_CHORDS, A_MEL), ("A2", A2_CHORDS, A2_MEL), ("B", B_CHORDS, B_MEL), ("A3", A_CHORDS, A3_MEL)]


def bar_chords(entry):
    """A bar's chords as [(start_beat, name)]."""
    if isinstance(entry, tuple):
        return [(0, entry[0]), (2, entry[1])]
    return [(0, entry)]


def render_loop():
    rng = np.random.default_rng(7)
    bars = sum(len(s[1]) for s in SECTIONS)
    loop_n = samples(bars * BAR, SR)
    over = samples(2 * BAR, SR)          # tails past the loop point, folded back later
    mel = np.zeros((loop_n + over, 2))
    counter = np.zeros_like(mel)
    bass = np.zeros_like(mel)
    pad = np.zeros_like(mel)
    perc = np.zeros_like(mel)

    def at(bar, beat):
        jitter = rng.normal(0, 0.004)    # a human touch
        return max(samples(bar * BAR + beat * BEAT + jitter, SR), 0)

    bar = 0
    for name, chords, melody in SECTIONS:
        for i in range(len(chords)):
            chs = bar_chords(chords[i])
            # --- melody (marimba), with a quiet glockenspiel octave in the last section ---
            for beat, note, beats in melody[i]:
                accent = 1.0 if beat in (0, 2) else 0.85
                v = accent * rng.uniform(0.85, 1.0)
                mix_into(mel, marimba(midi_hz(note), SR, v, rng), at(bar, beat), 0.7, pan=0.15)
                if name == "A3" and beat in (0, 2):
                    mix_into(mel, glock(midi_hz(note + 12), SR, 0.5), at(bar, beat), 0.12, pan=0.3)
            # --- glockenspiel answers in the middle section, on the held notes ---
            if name == "B":
                tones = CHORDS[chs[-1][1]][1]
                for k, beat in enumerate([2.5, 3.0, 3.5]):
                    note = tones[(k + 1) % 4] + 24
                    mix_into(mel, glock(midi_hz(note), SR, 0.6), at(bar, beat), 0.10, pan=0.35)
            # --- counter-line: broken chords in eighths, low and soft ---
            for start, ch in chs:
                tones = CHORDS[ch][1]
                span = 4 - start if len(chs) == 1 else 2
                pattern = [0, 2, 3, 1, 2, 3, 1, 2]
                for k in range(int(span * 2)):
                    if name == "B" and k % 2 == 1:
                        continue          # sparser in the middle section
                    note = tones[pattern[k % 8]]
                    v = (0.55 if k % 2 == 0 else 0.4) * rng.uniform(0.85, 1.0)
                    mix_into(counter, marimba(midi_hz(note), SR, v, rng, length=1.4), at(bar, start + k * 0.5), 0.33, pan=-0.3)
            # --- bass: root on 1, fifth on 3 (or the second chord's root) ---
            for start, ch in chs:
                root = CHORDS[ch][0]
                mix_into(bass, pluck_bass(midi_hz(root), SR, 1.0), at(bar, start), 0.45)
                if len(chs) == 1:
                    mix_into(bass, pluck_bass(midi_hz(root + 7), SR, 0.75), at(bar, 2), 0.45)
                    if i % 4 == 3:   # a little walk into the next phrase
                        mix_into(bass, pluck_bass(midi_hz(root + 9), SR, 0.6, 0.6), at(bar, 3.5), 0.35)
            # --- pad: the chord, swelling in and out ---
            for start, ch in chs:
                span = (4 - start if len(chs) == 1 else 2) * BEAT
                n = samples(span + 0.9, SR)
                tones = CHORDS[ch][1][1:]
                voice = sum(pad_note(midi_hz(t), n, SR, rng) for t in tones)
                env = env_adsr(n, SR, 0.35, 0.3, 0.8, 0.9)
                mix_into(pad, voice * env[:, None], samples(bar * BAR + start * BEAT, SR), 0.05)
            # --- percussion: shaker eighths (off-beats lean), brushes on 2 and 4, soft kick on 1 ---
            for k in range(8):
                v = (0.55 if k % 2 else 0.3) * rng.uniform(0.8, 1.0) * (0.7 if name == "B" else 1.0)
                mix_into(perc, shaker(SR, rng, v), at(bar, k * 0.5), 0.22, pan=0.35)
            for beat in (1, 3):
                mix_into(perc, brush(SR, rng, rng.uniform(0.8, 1.0)), at(bar, beat), 0.12, pan=-0.25)
            if name != "B":
                mix_into(perc, soft_kick(SR, 1.0), at(bar, 0), 0.2)
                mix_into(perc, soft_kick(SR, 0.5), at(bar, 2), 0.2)
            bar += 1

    # slow, gentle movement in the pad
    t = secs(len(pad), SR)
    pad *= (0.85 + 0.15 * np.sin(TAU * t / (8 * BAR)))[:, None]
    for nm, st in [("melody", mel), ("counter", counter), ("bass", bass), ("pad", pad), ("perc", perc)]:
        print(f"    stem {nm}: rms {rms_db(st):.1f} dB")
    dry = mel + counter + bass + pad + perc
    ir = reverb_ir(SR, 2.2, 1.6, np.random.default_rng(3), damp=4500)
    wet = convolve(mel + counter * 0.8 + pad * 0.6 + perc * 0.4, ir)
    full = dry + wet * 0.22
    # fold the overhang back onto the start: the loop point is seamless
    loop = full[:loop_n].copy()
    loop[:over] += full[loop_n:loop_n + over]
    return master(loop)


def master(x):
    x = highpass(x, 55, SR)
    x = lowpass(x, 8500, SR, order=2)        # no harsh highs
    x = normalize(x, -1.0)
    x = soft_clip(x * 1.05, 1.1)
    return normalize(x, -1.5)


def win_jingle():
    """A happy little run up and a sparkling chord: ta-da!"""
    rng = np.random.default_rng(11)
    n = samples(2.8, SR)
    buf = np.zeros((n, 2))
    run = [C5, F5, A5, C5 + 12]
    for k, note in enumerate(run):
        s = samples(0.0 + k * 0.11, SR)
        mix_into(buf, marimba(midi_hz(note), SR, 0.9, rng), s, 0.55, pan=-0.2 + 0.13 * k)
    hit = samples(0.52, SR)
    for note in [F4, A4, C5, F5]:
        mix_into(buf, marimba(midi_hz(note), SR, 0.8, rng), hit, 0.35)
    for k, note in enumerate([F5 + 12, A5 + 12, C5 + 24]):
        mix_into(buf, glock(midi_hz(note), SR, 0.8), hit + samples(0.05 * k, SR), 0.2, pan=0.3)
    mix_into(buf, pluck_bass(midi_hz(41), SR, 1.0, 1.8), hit, 0.8)
    pn = n - hit
    voice = sum(pad_note(midi_hz(m), pn, SR, rng) for m in [F4, A4, C5])
    mix_into(buf, voice * env_adsr(pn, SR, 0.1, 0.3, 0.7, 1.4)[:, None], hit, 0.06)
    for k in range(6):   # a little shaker roll into the chord
        mix_into(buf, shaker(SR, rng, 0.4 + 0.1 * k), samples(0.08 * k, SR), 0.25, pan=0.3)
    ir = reverb_ir(SR, 2.0, 1.4, np.random.default_rng(5))
    buf = buf + convolve(buf, ir) * 0.22
    buf = fade(buf, SR, 0.001, 0.4)
    return normalize(lowpass(buf, 9000, SR), -1.0)


def fail_sting():
    """A soft, sympathetic 'aww': a falling hummed voice over two drooping marimba notes."""
    rng = np.random.default_rng(13)
    n = samples(1.7, SR)
    buf = np.zeros((n, 2))
    # the voice: a soft reedy tone through 'aw' formants, pitch falling with a little wobble
    vn = samples(1.25, SR)
    t = secs(vn, SR)
    f = sweep(440, 300, vn, SR, "ease") * (1 + 0.018 * np.sin(TAU * 5.5 * t) * np.clip(t / 0.4, 0, 1))
    src = soft_saw(f, vn, SR, harmonics=14, tilt=1.1)
    v = formants(src, SR, [(650, 260, 1.0), (1000, 300, 0.55), (2500, 500, 0.08)])
    v *= env_adsr(vn, SR, 0.09, 0.2, 0.75, 0.55)
    mix_into(buf, lowpass(v, 3500, SR), samples(0.12, SR), 1.0)
    # two drooping notes underneath
    mix_into(buf, marimba(midi_hz(G4), SR, 0.7, rng), 0, 0.3, pan=-0.2)
    mix_into(buf, marimba(midi_hz(E4 - 1), SR, 0.7, rng), samples(0.45, SR), 0.3, pan=-0.2)
    mix_into(buf, pluck_bass(midi_hz(39), SR, 0.8, 1.2), samples(0.45, SR), 0.5)
    ir = reverb_ir(SR, 1.6, 1.1, np.random.default_rng(6))
    buf = buf + convolve(buf, ir) * 0.2
    buf = fade(buf, SR, 0.001, 0.35)
    return normalize(buf, -2.0)
