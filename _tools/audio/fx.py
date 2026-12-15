"""Every sound effect in the game, synthesized from scratch. Cartoon, soft, non-verbal.

Each function returns a mono float array at SR. build.py adds a touch of shared room
reverb, trims, normalizes and writes game/audio/sfx/<name>.wav.
The table FX at the bottom lists every sound with a one-line description; that table
is also what CREDITS.md is written from.
"""
import numpy as np
from scipy import signal

from synth import *

SR = 32000


def R(seed):
    return np.random.default_rng(seed)


def n_of(d):
    return samples(d, SR)


def thud(f0=140, f1=60, dur=0.22, tau=0.06, seed=1, grit=0.25, grit_lp=900):
    """A soft body hitting something: falling sine plus a dull noise puff."""
    n = n_of(dur)
    x = sine(sweep(f0, f1, n, SR), n, SR) * env_exp(n, SR, 0.002, tau)
    nz = lowpass(noise(n, R(seed)), grit_lp, SR) * env_exp(n, SR, 0.001, tau * 0.35)
    return x + grit * nz / (np.max(np.abs(nz)) + 1e-9)


def woodblock(f=800, dur=0.18, tau=0.035, seed=2, click=0.3):
    n = n_of(dur)
    x = additive(f, n, SR, [(1, 1.0, tau), (1.72, 0.45, tau * 0.6), (2.93, 0.2, tau * 0.35)])
    x *= env_exp(n, SR, 0.0008, 10)
    k = n_of(0.004)
    c = bandpass(noise(k, R(seed)), 800, 4000, SR) * np.linspace(1, 0, k)
    x[:k] += click * c / (np.max(np.abs(c)) + 1e-9)
    return x


def whoosh(f0, f1, dur, seed, q=1.6, attack=0.4, level=1.0):
    """Air moving: noise through a bandpass that slides from f0 to f1."""
    n = n_of(dur)
    nz = noise(n, R(seed))
    x = swept_bandpass(nz, sweep(f0, f1, n, SR), SR, q=q)
    e = env_adsr(n, SR, dur * attack, dur * 0.1, 0.8, dur * (0.9 - attack - 0.1))
    x *= e
    return lowpass(x, 5000, SR) * level


def bloop(f0, f1, dur, tau=None, harm=0.15):
    """A bubbly pop: a quick pitch glide with a short tail."""
    n = n_of(dur)
    f = sweep(f0, f1, n, SR)
    x = additive(f, n, SR, [(1, 1.0, None), (2, harm, None)])
    return x * env_exp(n, SR, 0.002, tau or dur * 0.35)


def boing(base, dur, depth=0.25, rate=14, rise=1.25, seed=3, metal=0.12):
    """A spring: pitch wobbles fast and settles, rising a little, ringing out."""
    n = n_of(dur)
    t = secs(n, SR)
    wob = 1 + depth * np.exp(-t / (dur * 0.35)) * np.sin(TAU * rate * t)
    f = base * sweep(1.0, rise, n, SR) * wob
    x = additive(f, n, SR, [(1, 1.0, None), (2, 0.25, dur * 0.3), (2.9, metal, dur * 0.15)])
    x *= env_exp(n, SR, 0.003, dur * 0.38)
    return lowpass(x, 4500, SR)


def voice(f, peaks, dur, attack=0.03, release=0.08, breath=0.04, seed=4, harmonics=16, tilt=1.2):
    """A wordless cartoon voice: a buzzy tone shaped by formants (vowel colour)."""
    n = n_of(dur)
    f = np.broadcast_to(np.asarray(f, dtype=float), (n,))
    src = soft_saw(f, n, SR, harmonics=harmonics, tilt=tilt)
    src += breath * lowpass(noise(n, R(seed)), 3000, SR)
    x = formants(src, SR, peaks)
    x *= env_adsr(n, SR, attack, 0.05, 0.85, release)
    return lowpass(x, 4500, SR)


def twinkle(notes, gap=0.06, dur=0.9, vel=0.7):
    n = n_of(dur)
    x = np.zeros(n)
    for k, m in enumerate(notes):
        g = glock(midi_hz(m), SR, vel * (1 - 0.12 * k), length=dur)
        s = n_of(k * gap)
        x[s:] += g[:n - s]
    return x


def mix(*items):
    """Adds sounds of different lengths: mix(a, (b, 0.5), ...)."""
    items = [i if isinstance(i, tuple) else (i, 1.0) for i in items]
    out = np.zeros(max(len(x) for x, _ in items))
    for x, g in items:
        out[:len(x)] += x * g
    return out


def place(buf, x, at, gain=1.0):
    s = n_of(at)
    e = min(len(buf), s + len(x))
    buf[s:e] += x[:e - s] * gain
    return buf


# ---------- ball ----------

def ball_roll():
    """1.2 s seamless loop: a soft wooden rumble with little bumps. Pitch and volume follow speed in game."""
    n = n_of(1.2)
    rng = R(10)
    body = loop_noise(n, SR, rng, lambda f: np.where(f < 30, 0, 1 / (1 + (f / 180) ** 2)) * (1 + 0.6 * np.exp(-((f - 140) / 50) ** 2)))
    mid = loop_noise(n, SR, rng, lambda f: np.exp(-((f - 700) / 300) ** 2))
    t = secs(n, SR)
    # bumps: 12 per loop (a whole number, so the loop stays seamless), uneven strengths
    bumps = np.zeros(n)
    for k in range(12):
        c = k / 12 * 1.2 + rng.uniform(-0.015, 0.015)
        bumps += rng.uniform(0.3, 1.0) * np.exp(-(((t - c + 0.6) % 1.2 - 0.6) / 0.012) ** 2)
    x = body * (0.8 + 0.2 * np.sin(TAU * 5 * t / 1.2)) + 0.25 * mid * (0.4 + bumps)
    return x


def ball_bounce():
    return mix(thud(170, 70, 0.26, 0.07, seed=11, grit=0.35),
               (bloop(330, 240, 0.12, 0.04), 0.35))        # the rubbery 'bonk' on top


def ball_squeak():
    n = n_of(0.16)
    t = secs(n, SR)
    f = 950 + 380 * np.sin(np.pi * np.clip(t / 0.13, 0, 1)) ** 1.5
    x = additive(f, n, SR, [(1, 1.0, None), (2, 0.18, None), (3, 0.05, None)])
    return x * env_adsr(n, SR, 0.012, 0.03, 0.8, 0.05) * 0.8


# ---------- pieces ----------

def piece_pick():
    x = bloop(320, 760, 0.11, 0.035)
    return place(x, woodblock(1300, 0.04, 0.008, seed=20, click=0.4), 0, 0.15)


def piece_lift():
    return whoosh(450, 1500, 0.3, seed=21, attack=0.5, level=0.8)


def piece_snap():
    buf = np.zeros(n_of(0.95))
    place(buf, woodblock(1100, 0.06, 0.012, seed=22, click=0.8), 0, 0.5)      # click
    place(buf, bloop(620, 300, 0.16, 0.05, harm=0.3), 0.012, 0.9)             # pop
    place(buf, thud(110, 70, 0.14, 0.04, seed=23, grit=0.2), 0.0, 0.5)        # weight
    place(buf, twinkle([96, 100, 103], gap=0.055, dur=0.8, vel=0.6), 0.07, 0.35)   # sparkle (C7 E7 G7)
    return buf


def piece_back():
    return whoosh(1600, 420, 0.42, seed=24, attack=0.25, level=0.8)


def piece_wrong():
    n = n_of(0.3)
    f = sweep(250, 170, n, SR)
    x = additive(f, n, SR, [(1, 1.0, 0.09), (2.4, 0.35, 0.03), (3.1, 0.15, 0.02)]) * env_exp(n, SR, 0.002, 10)
    return mix(x, (thud(130, 70, 0.3, 0.05, seed=25, grit=0.3), 0.4))


# ---------- buttons ----------

def ui_go():
    n = n_of(0.3)
    f = sweep(200, 280, n, SR, "ease")
    x = additive(f, n, SR, [(1, 1.0, None), (2, 0.35, 0.06), (3, 0.25, 0.04), (5, 0.08, 0.02)])
    x *= env_exp(n, SR, 0.004, 0.09)
    return mix(lowpass(x, 3000, SR), (thud(120, 60, 0.3, 0.06, seed=30, grit=0.15), 0.5))


def ui_denied():
    buf = np.zeros(n_of(0.42))
    for k, (a, b) in enumerate([(200, 180), (170, 150)]):
        n = n_of(0.16)
        x = additive(sweep(a, b, n, SR), n, SR, [(1, 1.0, None), (2, 0.5, None), (3, 0.25, None)])
        x *= env_adsr(n, SR, 0.008, 0.04, 0.7, 0.07)
        place(buf, lowpass(x, 1500, SR), k * 0.17, 1.0)
    return buf


def ui_again():
    buf = np.zeros(n_of(1.0))
    for k, m in enumerate([72, 76, 79, 84]):
        place(buf, marimba(midi_hz(m), SR, 0.9, R(31), length=0.9), k * 0.075, 1.0 - 0.1 * k)
    return buf


def ui_tap():
    return mix(woodblock(700, 0.14, 0.03, seed=32, click=0.25), (bloop(500, 650, 0.06, 0.02), 0.3))


def ui_pop():
    return bloop(380, 900, 0.12, 0.04, harm=0.1) * 0.8


def ui_wipe():
    """The circle closes and opens again (about 0.45 s each way)."""
    buf = np.zeros(n_of(1.15))
    place(buf, whoosh(1800, 500, 0.5, seed=33, attack=0.6), 0, 1.0)
    place(buf, whoosh(450, 1400, 0.55, seed=34, attack=0.3), 0.5, 0.8)
    return buf


# ---------- Pip ----------

def pip_aim():
    buf = np.zeros(n_of(0.16))
    for k in range(4):
        place(buf, woodblock(1900 + 150 * k, 0.03, 0.006, seed=40 + k, click=0.6), k * 0.03, 0.6 - 0.08 * k)
    return lowpass(buf, 5000, SR)


def pip_strike():
    return mix(woodblock(820, 0.2, 0.04, seed=45, click=0.35), (thud(180, 100, 0.12, 0.03, seed=46, grit=0.2), 0.25))


def box_whack():
    x = woodblock(330, 0.24, 0.05, seed=47, click=0.5)
    return mix(x, (thud(150, 70, 0.24, 0.06, seed=48, grit=0.5, grit_lp=1400), 0.7))


def glove_boing():
    buf = np.zeros(n_of(0.6))
    place(buf, boing(310, 0.55, depth=0.2, rate=16, rise=1.15, seed=49), 0, 0.8)
    place(buf, thud(160, 80, 0.15, 0.04, seed=50, grit=0.4), 0.0, 0.6)     # the punch
    return buf


def tail_boing():
    buf = np.zeros(n_of(0.95))
    place(buf, boing(175, 0.9, depth=0.3, rate=10, rise=1.6, seed=51, metal=0.08), 0, 1.0)
    place(buf, thud(120, 55, 0.25, 0.07, seed=52, grit=0.3), 0, 0.5)
    return buf


def bumper_ding():
    """Level 04: the ball hits the honey bumper - a bright 'DING' with a short rubbery boing under it."""
    buf = np.zeros(n_of(0.8))
    place(buf, twinkle([84, 91], gap=0.035, dur=0.8, vel=0.8), 0, 0.8)
    place(buf, boing(260, 0.35, depth=0.18, rate=20, rise=1.3, seed=103, metal=0.05), 0, 0.6)
    place(buf, thud(200, 120, 0.06, 0.015, seed=104, grit=0.2), 0, 0.4)
    return buf


def seesaw_thump():
    """Level 03: the ball slams the seesaw's end down - a big hollow wooden THUMP."""
    buf = np.zeros(n_of(0.5))
    place(buf, thud(105, 48, 0.4, 0.1, seed=91, grit=0.5, grit_lp=1200), 0, 1.0)
    place(buf, woodblock(210, 0.3, 0.06, seed=92, click=0.4), 0, 0.7)
    return buf


def stop_tok():
    """Level 05: the ball bonks the stop post - a bright, hollow wooden 'tok'."""
    buf = np.zeros(n_of(0.35))
    place(buf, woodblock(520, 0.22, 0.05, seed=94, click=0.6), 0, 1.0)
    place(buf, thud(160, 70, 0.2, 0.05, seed=95, grit=0.3, grit_lp=1500), 0, 0.5)
    return buf


def sling_stretch():
    """Level 06: the slingshot's band stretches back - a rubbery, rising creak."""
    n = n_of(0.45)
    t = secs(n, SR)
    f = sweep(140, 260, n, SR, "ease") * (1 + 0.05 * np.sin(TAU * 31 * t))
    x = additive(f, n, SR, [(1, 1.0, None), (2, 0.5, None), (3, 0.35, None), (5, 0.15, None)])
    x = x * env_adsr(n, SR, 0.05, 0.1, 0.8, 0.1) * (0.6 + 0.4 * np.abs(np.sin(TAU * 13 * t)))
    return x * 0.6


def sling_twang():
    """Level 06: the slingshot lets go - a twangy 'TWANG' then an airy 'fwip'."""
    n = n_of(0.7)
    t = secs(n, SR)
    f = 180 * (1 + 0.25 * np.exp(-t * 18)) * (1 + 0.03 * np.sin(TAU * 9 * t))
    tw = additive(f, n, SR, [(1, 1.0, None), (2, 0.6, None), (3, 0.4, None), (4, 0.25, None)]) * np.exp(-t * 5.5)
    return mix((tw, 0.7), (whoosh(600, 2200, 0.45, seed=96, attack=0.03), 0.45))


def fan_clack():
    """Level 07: the ball lands on the paddle wheel - a run of quick wooden clacks, slowing."""
    buf = np.zeros(n_of(1.4))
    t = 0.0
    gap = 0.05
    for i in range(10):
        place(buf, woodblock(430 + 20 * (i % 2), 0.08, 0.02, seed=200 + i, click=0.5), t, 1.0 - i * 0.07)
        t += gap
        gap *= 1.18
    return buf


def fan_whirr():
    """Level 07: the fan spins and blows - a soft airy whirr with a gentle wobble, 2.8 s."""
    d = 2.8
    n = n_of(d)
    t = secs(n, SR)
    air = whoosh(500, 900, d, seed=201, attack=0.25)
    hum = additive(np.full(n, 170.0) * (1 + 0.04 * np.sin(TAU * 1.3 * t)), n, SR, [(1, 1.0, None), (2, 0.4, None), (3, 0.2, None)])
    flutter = 0.75 + 0.25 * np.sin(TAU * 14 * t)
    env = np.interp(t, [0, 0.3, d - 0.8, d], [0, 1, 0.8, 0])
    return (air * 0.7 + hum * 0.25 * flutter) * env


def rope_creak():
    """Level 15: the rope takes the weight - a slow, rubbing wooden creak, 1.6 s."""
    d = 1.6
    n = n_of(d)
    t = secs(n, SR)
    f = 140 + 30 * np.sin(TAU * 0.7 * t)
    tone = additive(f, n, SR, [(1, 1.0, None), (2.02, 0.6, None), (3.1, 0.35, None), (4.3, 0.2, None)])
    grain = (np.sin(TAU * 23 * t) > 0.2).astype(float) * 0.6 + 0.4
    rng = np.random.default_rng(240)
    rough = signal.lfilter(*signal.butter(2, [600 / (SR / 2), 2500 / (SR / 2)], "band"), rng.uniform(-1, 1, n))
    env = np.interp(t, [0, 0.15, d - 0.4, d], [0, 1, 0.8, 0])
    return (tone * 0.5 * grain + rough * 0.6) * env


def wheel_squeak():
    """Level 15: the pulley wheel turns - three little squeaks, rising."""
    buf = np.zeros(n_of(1.4))
    for i in range(3):
        n = n_of(0.16)
        f = sweep(1400 + 150 * i, 1900 + 200 * i, n, SR)
        tone = np.sin(TAU * np.cumsum(f) / SR) + 0.3 * np.sin(2 * TAU * np.cumsum(f) / SR)
        place(buf, tone * np.interp(secs(n, SR), [0, 0.03, 0.12, 0.16], [0, 1, 0.7, 0]), 0.1 + i * 0.4, 0.5)
    return buf


def pipe_rumble():
    """Level 17: the ball rolls round inside the wooden pipe - a hollow, wobbling rumble, 0.9 s."""
    d = 0.9
    n = n_of(d)
    t = secs(n, SR)
    f = 95 + 25 * np.sin(TAU * 5 * t) + 40 * t
    body = additive(f, n, SR, [(1, 1.0, None), (2.0, 0.5, None), (3.05, 0.25, None)])
    rng = np.random.default_rng(250)
    rattle = signal.lfilter(*signal.butter(2, [300 / (SR / 2), 1200 / (SR / 2)], "band"), rng.uniform(-1, 1, n))
    clacks = (np.sin(TAU * 11 * t) > 0.92).astype(float)
    env = np.interp(t, [0, 0.12, d - 0.25, d], [0, 1, 0.9, 0])
    return (body * 0.7 + rattle * 0.5 * (0.5 + clacks)) * env


def pipe_pop():
    """Level 17: the ball pops out of the pipe - a round cork 'pop' with a little air."""
    buf = np.zeros(n_of(0.35))
    n = n_of(0.12)
    f = sweep(260, 900, n, SR)
    tone = np.sin(TAU * np.cumsum(f) / SR) * np.interp(secs(n, SR), [0, 0.01, 0.12], [0, 1, 0])
    place(buf, tone, 0, 0.9)
    place(buf, thud(180, 90, 0.12, 0.02, seed=251, grit=0.3), 0, 0.5)
    place(buf, whoosh(1500, 3000, 0.2, seed=252, attack=0.05), 0.02, 0.3)
    return buf


def hedge_rustle():
    """Level 09: the ball flies over the hedge - a short leafy rustle."""
    d = 0.6
    n = n_of(d)
    rng = np.random.default_rng(230)
    x = whoosh(2500, 3800, d, seed=231, q=0.8, attack=0.15)
    crackle = (rng.random(n) < 0.004) * rng.uniform(-1, 1, n)
    return (x * 0.7 + crackle * 0.6) * np.interp(secs(n, SR), [0, 0.1, 0.4, d], [0, 1, 0.6, 0])


def bird_peep():
    """Level 09: the bird pops its head out - two quick rising peeps."""
    buf = np.zeros(n_of(0.45))
    for i, (f0, f1) in enumerate([(2600, 3600), (2900, 4200)]):
        n = n_of(0.09)
        tone = np.sin(TAU * np.cumsum(sweep(f0, f1, n, SR)) / SR)
        place(buf, tone * env_exp(n, SR, 0.004, 25), 0.03 + i * 0.16, 0.8)
    return buf


def block_tok(step):
    """Level 08: one domino block falls on the next - a dry wooden tok, a little higher each step."""
    return woodblock(520 * 1.07 ** step, 0.16, 0.03, seed=210 + step, click=0.45)


def block_clonk():
    """Level 08: the last, biggest block falls on the pot - a deep hollow clonk."""
    buf = np.zeros(n_of(0.5))
    place(buf, woodblock(260, 0.45, 0.08, seed=220, click=0.6), 0.0, 1.0)
    place(buf, woodblock(390, 0.3, 0.05, seed=221, click=0.2), 0.01, 0.5)
    return buf


def pot_launch():
    """Level 03: the pot is flung up - a rising slide-whistle 'fwoop' with air."""
    n = n_of(0.5)
    t = secs(n, SR)
    f = sweep(430, 1250, n, SR, "ease") * (1 + 0.012 * np.sin(TAU * 7 * t))
    x = additive(f, n, SR, [(1, 1.0, None), (2, 0.1, None)]) * env_adsr(n, SR, 0.02, 0.08, 0.8, 0.18)
    return mix((x, 0.6), (whoosh(500, 1400, 0.5, seed=93, attack=0.1), 0.4))


def pip_eep():
    """A tiny surprised squeak, rising: a synth 'eep', no words."""
    n = n_of(0.22)
    t = secs(n, SR)
    f = sweep(820, 1450, n, SR, "ease") * (1 + 0.02 * np.sin(TAU * 28 * t))
    return voice(f, [(1300, 700, 1.0), (2600, 900, 0.35)], 0.22, attack=0.01, release=0.06, harmonics=6, tilt=1.5) * 1.3


def hat_pop():
    n = n_of(0.1)
    x = bloop(700, 1500, 0.08, 0.02, harm=0.05)
    k = n_of(0.006)
    x[:k] += 0.5 * bandpass(noise(k, R(53)), 600, 2500, SR) * np.linspace(1, 0, k)
    return x


def pip_cheer():
    """Three playful rising squeaks: 'wee-wee-wee!'"""
    buf = np.zeros(n_of(0.62))
    for k, (a, b) in enumerate([(640, 900), (760, 1080), (880, 1320)]):
        n = n_of(0.15)
        t = secs(n, SR)
        f = sweep(a, b, n, SR, "ease") * (1 + 0.025 * np.sin(TAU * 22 * t))
        v = voice(f, [(1100, 700, 1.0), (2300, 800, 0.3)], 0.15, attack=0.012, release=0.05, harmonics=7, tilt=1.4)
        place(buf, v, k * 0.17, 0.8 + 0.1 * k)
    return buf


def pip_gnaw():
    """One crunch of teeth on wood: a little burst of crackle."""
    n = n_of(0.12)
    rng = R(54)
    crack = np.zeros(n)
    for _ in range(14):
        i = int(rng.uniform(0, 0.08) * SR)
        crack[i] += rng.uniform(0.4, 1.0) * rng.choice([-1, 1])
    crack = bandpass(crack, 1200, 4200, SR)
    body = bandpass(noise(n, rng), 300, 1200, SR) * env_exp(n, SR, 0.002, 0.03)
    x = (crack / (np.max(np.abs(crack)) + 1e-9) + 0.4 * body / (np.max(np.abs(body)) + 1e-9)) * env_exp(n, SR, 0.003, 0.045)
    return x


def pip_tail_pat():
    return thud(150, 80, 0.12, 0.03, seed=55, grit=0.6, grit_lp=1600)


# ---------- Moss ----------

def moss_lick():
    """A happy slurp: a wet, gurgly whoosh that rises."""
    n = n_of(0.42)
    t = secs(n, SR)
    nz = noise(n, R(60))
    x = swept_bandpass(nz, sweep(380, 1300, n, SR, "ease"), SR, q=5)
    x *= (0.55 + 0.45 * np.sin(TAU * 23 * t)) * env_adsr(n, SR, 0.06, 0.1, 0.8, 0.15)
    tone = sine(sweep(300, 520, n, SR), n, SR) * env_adsr(n, SR, 0.05, 0.1, 0.5, 0.15) * 0.25
    return lowpass(x / (np.max(np.abs(x)) + 1e-9) + tone, 3500, SR)


def moss_yawn():
    """A big soft yawn-hum: 'aaa-ohh', low and slow. No words."""
    d = 1.5
    n = n_of(d)
    t = secs(n, SR)
    f = np.interp(t, [0, 0.3, 0.9, 1.5], [125, 150, 118, 95]) * (1 + 0.012 * np.sin(TAU * 4.5 * t))
    a = voice(f, [(720, 250, 1.0), (1150, 300, 0.45)], d, attack=0.25, release=0.5, breath=0.12, seed=61)
    o = voice(f, [(450, 200, 1.0), (800, 250, 0.4)], d, attack=0.25, release=0.5, breath=0.12, seed=61)
    blend = np.clip((t - 0.5) / 0.6, 0, 1)
    return lowpass(a * (1 - blend) + o * blend, 2200, SR)


def moss_tap():
    return thud(110, 70, 0.1, 0.025, seed=62, grit=0.35, grit_lp=1100)


def moss_catch():
    buf = thud(95, 55, 0.3, 0.08, seed=63, grit=0.45)
    return place(buf, pot_tonk(0.6), 0.01, 0.25)


def pot_tonk(vel=1.0):
    """The clay honey pot: a dull ceramic 'tonk'."""
    n = n_of(0.3)
    x = additive(620, n, SR, [(1, 1.0, 0.06), (2.32, 0.5, 0.035), (3.6, 0.25, 0.02), (5.1, 0.1, 0.012)])
    return x * env_exp(n, SR, 0.0008, 10) * vel


def moss_gulp():
    """A big round gulp: a throat bloop falling in pitch."""
    n = n_of(0.24)
    t = secs(n, SR)
    f = np.interp(t, [0, 0.05, 0.24], [170, 210, 95])
    x = voice(f, [(420, 220, 1.0), (900, 300, 0.3)], 0.24, attack=0.01, release=0.08, harmonics=8, tilt=1.6, breath=0.02)
    return mix((x, 1.2), (bloop(520, 260, 0.08, 0.025), 0.35))


def honey_glug():
    """Thick honey pouring: three slow, irregular bubbles."""
    buf = np.zeros(n_of(0.42))
    for k, (at, a, b) in enumerate([(0.0, 260, 470), (0.11, 230, 420), (0.24, 280, 520)]):
        place(buf, bloop(a, b, 0.11, 0.035, harm=0.08), at, 0.9 - 0.1 * k)
    return lowpass(buf, 1800, SR)


def moss_pat():
    return thud(85, 55, 0.12, 0.03, seed=64, grit=0.5, grit_lp=700)


def moss_burp():
    """After the chug (one of three, picked at random): a real little burp. Bob asked for a
    child's burp: this is the only recorded sound in the game, a CC0 recording from
    BigSoundBank (see sources/README.md), trimmed, stretched longer and pitched up a
    little so it sounds like a kid."""
    from pathlib import Path
    from scipy.io import wavfile
    import subprocess, tempfile
    src = Path(__file__).parent / "sources" / "burp-6-bigsoundbank-3250.wav"
    # Bob wanted it longer: stretched to about 2.8x its length (rubberband keeps it
    # sounding like one burp, not a slowed tape), and pitched up ~2.5 semitones for a kid
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp) / "burp.wav"
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(src), "-af",
                        "rubberband=tempo=0.36:pitch=1.15:transients=smooth:window=long",
                        "-ac", "1", "-ar", str(SR), "-c:a", "pcm_s16le", str(out)], check=True)
        sr, x = wavfile.read(out)
    x = x.astype(float) / 32768.0
    # trim the quiet before and after, keep a soft edge
    loud = np.where(np.abs(x) > np.abs(x).max() * 0.04)[0]
    x = x[max(loud[0] - n_of(0.01), 0):min(loud[-1] + n_of(0.06), len(x))]
    edge = n_of(0.008)
    x[:edge] *= np.linspace(0, 1, edge)
    x[-n_of(0.04):] *= np.linspace(1, 0, n_of(0.04))
    return x / (np.abs(x).max() + 1e-9)


def moss_nom():
    """After the chug: 'nom nom nom' - three quick closed-mouth munches with a soft chomp."""
    buf = np.zeros(n_of(0.95))
    for i, (at, pitch) in enumerate([(0.0, 150), (0.28, 142), (0.56, 156)]):
        d = 0.24
        t = secs(n_of(d), SR)
        f = np.interp(t, [0, 0.06, 0.24], [pitch * 1.25, pitch * 1.45, pitch * 1.35])
        hum = voice(f, [(480, 180, 1.0), (1150, 280, 0.5), (2300, 400, 0.12)], d, attack=0.015, release=0.08, breath=0.04,
                    seed=95 + i, harmonics=14, tilt=1.0)
        place(buf, lowpass(hum, 3200, SR), at, 0.9)
        place(buf, thud(170, 110, 0.06, 0.015, seed=98 + i, grit=0.2), at + 0.02, 0.35)   # the chomp
    return buf


def moss_yum():
    """After the chug: a happy two-note 'mm-YUM!' hum that opens up and lifts (no words)."""
    buf = np.zeros(n_of(0.95))
    t1 = secs(n_of(0.24), SR)
    a = voice(np.interp(t1, [0, 0.24], [138, 142]), [(260, 160, 1.0), (950, 300, 0.12)], 0.24,
              attack=0.04, release=0.06, breath=0.03, seed=101, harmonics=10, tilt=1.6)
    t2 = secs(n_of(0.6), SR)
    f2 = np.interp(t2, [0, 0.15, 0.6], [165, 205, 190]) * (1 + 0.02 * np.sin(TAU * 6 * t2))
    b = voice(f2, [(560, 190, 1.0), (1150, 280, 0.3)], 0.6, attack=0.03, release=0.25, breath=0.03, seed=102,
              harmonics=12, tilt=1.4)
    place(buf, lowpass(a, 1400, SR), 0.0, 0.8)
    place(buf, lowpass(b, 2200, SR), 0.28, 1.0)
    return buf


def moss_hmm():
    """A puzzled 'hmm?' that rises at the end."""
    d = 0.7
    n = n_of(d)
    t = secs(n, SR)
    f = np.interp(t, [0, 0.35, 0.7], [118, 116, 175])
    x = voice(f, [(260, 160, 1.0), (900, 300, 0.15)], d, attack=0.06, release=0.2, breath=0.04, seed=66, harmonics=10, tilt=1.5)
    return lowpass(x, 1500, SR)


# ---------- pot and hints ----------

def pot_clink():
    return mix(pot_tonk(1.0), (thud(200, 140, 0.1, 0.02, seed=70, grit=0.2), 0.3))


def pot_fall():
    """A gentle falling slide-whistle with a little air."""
    n = n_of(0.65)
    t = secs(n, SR)
    f = sweep(1150, 480, n, SR, "ease") * (1 + 0.01 * np.sin(TAU * 6 * t))
    x = additive(f, n, SR, [(1, 1.0, None), (2, 0.08, None)]) * env_adsr(n, SR, 0.05, 0.1, 0.8, 0.2)
    return mix((x, 0.6), (whoosh(1200, 500, 0.65, seed=71, attack=0.3), 0.35))


def hint_twinkle():
    return twinkle([88, 91, 95, 100], gap=0.09, dur=1.2, vel=0.6)


def hint_tap():
    return woodblock(520, 0.1, 0.02, seed=72, click=0.15)


# name: (function, description for CREDITS.md and _shared/audio.md)

def puddle_splash():
    """Level 22: the ball lands in a muddy puddle - a wet plop and a spray of drips."""
    buf = np.zeros(n_of(0.8))
    place(buf, bloop(420, 120, 0.18, tau=0.06, harm=0.3), 0, 0.8)
    place(buf, whoosh(1800, 600, 0.35, seed=301, q=0.9, attack=0.05), 0.01, 0.7)
    rng = np.random.default_rng(302)
    for i in range(7):
        f = rng.uniform(900, 1800)
        place(buf, bloop(f, f * 1.6, 0.05, tau=0.015, harm=0.1), 0.12 + i * 0.07 + rng.uniform(0, 0.03), 0.35 - i * 0.03)
    return buf


def piece_turn():
    """Medium levels: a placed piece is tapped and turns round - a quick wooden swish and a click."""
    buf = np.zeros(n_of(0.4))
    place(buf, whoosh(700, 2200, 0.18, seed=311, q=1.2, attack=0.3), 0, 0.6)
    place(buf, woodblock(900, 0.08, 0.02, seed=312, click=0.6), 0.17, 0.8)
    place(buf, woodblock(1350, 0.06, 0.015, seed=313, click=0.4), 0.21, 0.5)
    return buf


def lever_click():
    """Medium levels: the ball presses the lever down - a chunky wooden click-clack."""
    buf = np.zeros(n_of(0.35))
    place(buf, woodblock(520, 0.1, 0.025, seed=321, click=0.7), 0, 1.0)
    place(buf, woodblock(760, 0.08, 0.02, seed=322, click=0.5), 0.07, 0.8)
    return buf


def gate_creak():
    """Medium levels: the little wooden gate swings open - a short, friendly creak."""
    d = 0.6
    n = n_of(d)
    t = secs(n, SR)
    f = 320 + 140 * t / d + 30 * np.sin(TAU * 7 * t)
    pulses = (np.sin(TAU * 38 * t) > 0.6).astype(float)
    tone = additive(f, n, SR, [(1, 1.0, None), (2.02, 0.5, None), (3.1, 0.3, None)]) * (0.4 + 0.6 * pulses)
    return lowpass(tone, 3000, SR) * np.interp(t, [0, 0.05, d - 0.15, d], [0, 1, 0.8, 0])


def pipe_bonk():
    """Medium levels: the ball hits the back of a pipe turned the wrong way - a hollow wooden BONK."""
    buf = np.zeros(n_of(0.6))
    place(buf, woodblock(240, 0.3, 0.07, seed=331, click=0.5), 0, 1.0)
    n = n_of(0.5)
    t = secs(n, SR)
    f = 150 + 10 * np.sin(TAU * 6 * t)
    body = additive(f, n, SR, [(1, 1.0, None), (2.0, 0.4, None), (3.02, 0.2, None)]) * env_exp(n, SR, 0.004, 0.12)
    place(buf, body, 0.005, 0.8)
    return buf

def belt_whirr():
    """Hard levels: the ball lands on the conveyor belt and rides it - a soft rolling
    clatter of little rollers, rising a touch as it speeds up."""
    d = 1.1
    buf = np.zeros(n_of(d))
    rng = np.random.default_rng(341)
    t0 = 0.0
    i = 0
    while t0 < d - 0.08:
        f = 700 + 260 * (t0 / d) + rng.uniform(-40, 40)
        place(buf, woodblock(f, 0.04, 0.012, seed=342 + i, click=0.3), t0, 0.35 + 0.25 * min(1.0, t0 * 4) * (1 - t0 / d))
        t0 += 0.075 - 0.025 * (t0 / d)
        i += 1
    n = n_of(d)
    t = secs(n, SR)
    hum = additive(110 + 30 * t / d, n, SR, [(1, 1.0, None), (2.0, 0.5, None)]) * np.interp(t, [0, 0.1, d - 0.25, d], [0, 0.25, 0.2, 0])
    return buf + hum

FX = {
    "ball_roll": (ball_roll, "ball rolling loop (pitch and volume follow speed)"),
    "ball_bounce": (ball_bounce, "ball bounce / thud (volume follows impact)"),
    "ball_squeak": (ball_squeak, "rubber squeak when the ball squashes hard"),
    "piece_pick": (piece_pick, "pick up a piece: pop"),
    "piece_lift": (piece_lift, "piece lifts: small rising whoosh"),
    "piece_snap": (piece_snap, "piece snaps in: click, pop and sparkle twinkle"),
    "piece_back": (piece_back, "piece slides back to the tray: falling whoosh"),
    "piece_wrong": (piece_wrong, "piece dropped in the wrong place: soft bonk"),
    "ui_go": (ui_go, "Go button press: chunky boop"),
    "ui_denied": (ui_denied, "grey Go pressed: two low 'nuh-uh' bonks"),
    "ui_again": (ui_again, "play-again button: marimba run"),
    "ui_tap": (ui_tap, "arrow and house buttons: wooden tap"),
    "ui_pop": (ui_pop, "a button pops in"),
    "ui_wipe": (ui_wipe, "circle wipe between levels: whoosh in, whoosh out"),
    "pip_aim": (pip_aim, "Pip's aiming wiggle: tiny wooden rattle"),
    "pip_strike": (pip_strike, "Pip's cue strike: wooden tock"),
    "box_whack": (box_whack, "stick whacks the spring box"),
    "glove_boing": (glove_boing, "spring glove punches out: boing"),
    "tail_boing": (tail_boing, "ball lands on Pip's tail springboard: big BOING"),
    "bumper_ding": (bumper_ding, "level 04: the ball hits the honey bumper: DING-boing"),
    "stop_tok": (stop_tok, "level 05: the ball bonks the stop post and turns round"),
    "sling_stretch": (sling_stretch, "level 06: the slingshot's band stretches back"),
    "sling_twang": (sling_twang, "level 06: the slingshot flings the ball"),
    "rope_creak": (rope_creak, "level 15: the rope takes the bucket's weight"),
    "wheel_squeak": (wheel_squeak, "level 15: the pulley wheel turns"),
    "puddle_splash": (puddle_splash, "level 22: the ball lands in a muddy puddle"),
    "piece_turn": (piece_turn, "medium levels: a placed piece is tapped and turns round"),
    "pipe_bonk": (pipe_bonk, "medium levels: the ball bonks the back of a pipe turned the wrong way"),
    "lever_click": (lever_click, "medium levels: the ball presses the lever down"),
    "gate_creak": (gate_creak, "medium levels: the little gate swings open"),
    "belt_whirr": (belt_whirr, "hard levels: the ball rides the conveyor belt"),
    "hedge_rustle": (hedge_rustle, "level 09: the ball flies over the hedge"),
    "bird_peep": (bird_peep, "level 09: a bird pops out of the hedge"),
    **{f"block_tok_{i}": ((lambda i=i: block_tok(i)), f"level 08: domino block {i + 1} of the row falls") for i in range(6)},
    "block_clonk": (block_clonk, "level 08: the last block falls on the honey pot"),
    "fan_clack": (fan_clack, "level 07: the ball lands on the paddle wheel and spins it"),
    "fan_whirr": (fan_whirr, "level 07: the fan blows the leaf boat along"),
    "seesaw_thump": (seesaw_thump, "level 03: the ball slams the seesaw's end down"),
    "pot_launch": (pot_launch, "level 03: the seesaw flings the honey pot up"),
    "pip_eep": (pip_eep, "Pip's surprised 'eep' (synth squeak)"),
    "hat_pop": (hat_pop, "Pip's hat pops up"),
    "pip_cheer": (pip_cheer, "Pip cheers: three rising squeaks"),
    "pip_gnaw": (pip_gnaw, "Pip gnaws his stick: one crunch"),
    "pip_tail_pat": (pip_tail_pat, "Pip's tail pats the ground"),
    "moss_lick": (moss_lick, "Moss licks honey off his paw: slurp"),
    "moss_yawn": (moss_yawn, "Moss yawns: soft low hum"),
    "moss_tap": (moss_tap, "Moss taps his foot"),
    "moss_catch": (moss_catch, "Moss catches the pot: soft thump"),
    "moss_gulp": (moss_gulp, "Moss gulps honey"),
    "honey_glug": (honey_glug, "honey glugs out of the pot"),
    "moss_pat": (moss_pat, "Moss pats his belly"),
    "moss_burp": (moss_burp, "after the chug (random pick): a big friendly burp"),
    "moss_nom": (moss_nom, "after the chug (random pick): nom nom nom munches"),
    "moss_yum": (moss_yum, "after the chug (random pick): a happy 'mm-YUM!' hum, no words"),
    "moss_hmm": (moss_hmm, "Moss shrugs: puzzled 'hmm?'"),
    "pot_clink": (pot_clink, "honey pot wobbles / is set down: clay clink"),
    "pot_fall": (pot_fall, "honey pot falls: gentle slide-whistle whoosh"),
    "hint_twinkle": (hint_twinkle, "hint sparkle twinkle"),
    "hint_tap": (hint_tap, "hint glove taps"),
    "pipe_rumble": (pipe_rumble, "level 17: the ball rolls round inside the pipe"),
    "pipe_pop": (pipe_pop, "level 17: the ball pops out of the pipe"),
}
