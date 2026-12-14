"""Small synthesis kit for the game's sounds: oscillators, envelopes, filters, noise,
a convolution reverb and the instruments the music uses. Everything here is our own
code; every sound made with it belongs to the project (see _shared/audio.md).

numpy and scipy come from the tool's own venv: _tools/audio/.venv (see build.py).
"""
import wave

import numpy as np
from scipy import signal

TAU = 2 * np.pi


def secs(n, sr):
    return np.arange(n) / sr


def samples(dur, sr):
    return int(round(dur * sr))


# ---------- envelopes ----------

def env_exp(n, sr, attack, tau):
    """Short linear attack, then exponential decay with time constant tau (s)."""
    t = secs(n, sr)
    e = np.exp(-np.maximum(t - attack, 0) / tau)
    if attack > 0:
        a = np.clip(t / attack, 0, 1)
        e *= a * a * (3 - 2 * a)          # smoothstep: no click
    return e


def env_adsr(n, sr, a, d, s, r, hold=None):
    """Attack, decay to sustain level s, hold, release. hold defaults to fill n."""
    t = secs(n, sr)
    total = n / sr
    if hold is None:
        hold = max(total - a - d - r, 0)
    e = np.zeros(n)
    e = np.where(t < a, t / max(a, 1e-6), e)
    m = (t >= a) & (t < a + d)
    e = np.where(m, 1 - (1 - s) * (t - a) / max(d, 1e-6), e)
    m = (t >= a + d) & (t < a + d + hold)
    e = np.where(m, s, e)
    m = t >= a + d + hold
    e = np.where(m, s * np.clip(1 - (t - a - d - hold) / max(r, 1e-6), 0, 1), e)
    return e


def fade(x, sr, fin=0.002, fout=0.01):
    x = x.copy()
    a, b = samples(fin, sr), samples(fout, sr)
    if a > 0:
        x[:a] *= np.linspace(0, 1, a) ** 2 if x.ndim == 1 else (np.linspace(0, 1, a) ** 2)[:, None]
    if b > 0:
        x[-b:] *= np.linspace(1, 0, b) ** 2 if x.ndim == 1 else (np.linspace(1, 0, b) ** 2)[:, None]
    return x


# ---------- oscillators ----------

def phase_of(freq, n, sr):
    """Phase (radians) of an oscillator whose frequency may change per sample."""
    f = np.broadcast_to(np.asarray(freq, dtype=float), (n,))
    return TAU * np.cumsum(f) / sr


def sine(freq, n, sr, phase0=0.0):
    return np.sin(phase_of(freq, n, sr) + phase0)


def additive(freq, n, sr, partials):
    """partials: [(ratio, amplitude, decay_tau or None)]."""
    ph = phase_of(freq, n, sr)
    t = secs(n, sr)
    out = np.zeros(n)
    nyq = sr / 2
    fmax = float(np.max(freq))
    for ratio, amp, tau in partials:
        if fmax * ratio >= nyq * 0.9:
            continue
        p = amp * np.sin(ph * ratio)
        if tau:
            p *= np.exp(-t / tau)
        out += p
    return out


def soft_saw(freq, n, sr, harmonics=12, tilt=1.0):
    """Band-limited saw with softened upper harmonics (1/k^tilt)."""
    ph = phase_of(freq, n, sr)
    fmax = float(np.max(freq))
    out = np.zeros(n)
    for k in range(1, harmonics + 1):
        if fmax * k > sr * 0.45:
            break
        out += np.sin(ph * k) / k ** tilt
    return out


def sweep(f0, f1, n, sr, curve="exp"):
    """A frequency curve from f0 to f1 over n samples."""
    x = np.linspace(0, 1, n)
    if curve == "exp":
        return f0 * (f1 / f0) ** x
    if curve == "ease":
        x = x * x * (3 - 2 * x)
    return f0 + (f1 - f0) * x


# ---------- noise and filters ----------

def noise(n, rng):
    return rng.standard_normal(n)


def lowpass(x, cutoff, sr, order=2):
    sos = signal.butter(order, min(cutoff, sr * 0.45), "low", fs=sr, output="sos")
    return signal.sosfilt(sos, x, axis=0)


def highpass(x, cutoff, sr, order=2):
    sos = signal.butter(order, cutoff, "high", fs=sr, output="sos")
    return signal.sosfilt(sos, x, axis=0)


def bandpass(x, lo, hi, sr, order=2):
    sos = signal.butter(order, [lo, min(hi, sr * 0.45)], "band", fs=sr, output="sos")
    return signal.sosfilt(sos, x, axis=0)


def swept_bandpass(x, centers, sr, q=4.0, block=64):
    """Bandpass whose centre frequency follows `centers` (per sample), block by block.
    A state-variable filter keeps it smooth while the frequency moves."""
    out = np.zeros_like(x)
    low = band = 0.0
    damp = 1.0 / q
    for i in range(0, len(x), block):
        fc = float(centers[min(i, len(centers) - 1)])
        f = 2 * np.sin(np.pi * min(fc, sr * 0.2) / sr)
        seg = x[i:i + block]
        res = np.empty_like(seg)
        for j, v in enumerate(seg):
            low += f * band
            high = v - low - damp * band
            band += f * high
            res[j] = band
        out[i:i + block] = res
    return out


def formants(x, sr, peaks):
    """Sum of bandpasses: a vowel-ish colour. peaks: [(centre, width, gain)]."""
    out = np.zeros_like(x)
    for c, w, g in peaks:
        out += g * bandpass(x, max(c - w / 2, 30), c + w / 2, sr, order=2)
    return out


def loop_noise(n, sr, rng, shape):
    """Noise that loops seamlessly: random phases with magnitude shape(freqs)."""
    freqs = np.fft.rfftfreq(n, 1 / sr)
    mag = shape(freqs)
    ph = rng.uniform(0, TAU, len(freqs))
    spec = mag * np.exp(1j * ph)
    spec[0] = 0
    x = np.fft.irfft(spec, n)
    return x / (np.max(np.abs(x)) + 1e-9)


# ---------- space ----------

def reverb_ir(sr, length, rt60, rng, stereo=True, damp=5000, predelay=0.012):
    """A soft room: decaying noise, darker as it fades, a few early reflections."""
    n = samples(length, sr)
    t = secs(n, sr)
    chans = []
    for c in range(2 if stereo else 1):
        nz = rng.standard_normal(n)
        # the tail gets darker over time: blend a bright and a dark copy
        dark = lowpass(nz, 1500, sr)
        bright = lowpass(nz, damp, sr)
        mix = np.exp(-t / (rt60 * 0.25))
        tail = (bright * mix + dark * (1 - mix)) * np.exp(-6.9 * t / rt60)
        pre = samples(predelay, sr)
        tail = np.concatenate([np.zeros(pre), tail[:n - pre]])
        for d, g in [(0.007, 0.35), (0.013, 0.25), (0.021, 0.18), (0.029, 0.12)]:
            k = samples(d + 0.002 * c, sr)
            if k < n:
                tail[k] += g * (1 if (k + c) % 2 else -1)
        chans.append(tail / np.sqrt(np.sum(tail ** 2)))
    return np.stack(chans, axis=1) if stereo else chans[0]


def convolve(x, ir):
    """x mono or stereo (n, 2); ir mono or stereo. Output keeps length len(x)."""
    if x.ndim == 1 and ir.ndim == 1:
        return signal.fftconvolve(x, ir)[:len(x)]
    if x.ndim == 1:
        x = np.stack([x, x], axis=1)
    if ir.ndim == 1:
        ir = np.stack([ir, ir], axis=1)
    return np.stack([signal.fftconvolve(x[:, c], ir[:, c])[:len(x)] for c in range(2)], axis=1)


# ---------- output ----------

def db(v):
    return 10 ** (v / 20)


def peak_db(x):
    return 20 * np.log10(np.max(np.abs(x)) + 1e-12)


def rms_db(x, gate=-60):
    """RMS over the part of the sound that is actually sounding (above `gate` dB of peak)."""
    m = x if x.ndim == 1 else x.mean(axis=1)
    win = 1024
    k = len(m) // win
    if k == 0:
        return 20 * np.log10(np.sqrt(np.mean(m ** 2)) + 1e-12)
    blocks = np.sqrt(np.mean(m[:k * win].reshape(k, win) ** 2, axis=1))
    top = blocks.max()
    keep = blocks[blocks > top * db(gate)]
    return 20 * np.log10(np.sqrt(np.mean(keep ** 2)) + 1e-12)


def normalize(x, peak=-1.0):
    return x * db(peak) / (np.max(np.abs(x)) + 1e-12)


def soft_clip(x, drive=1.0):
    return np.tanh(x * drive) / np.tanh(drive)


def write_wav(path, x, sr):
    x = np.clip(x, -1, 1)
    data = (x * 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1 if x.ndim == 1 else x.shape[1])
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(data.tobytes())


def read_wav(path):
    with wave.open(str(path), "rb") as w:
        sr = w.getframerate()
        ch = w.getnchannels()
        data = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(float) / 32767
    return (data.reshape(-1, ch) if ch > 1 else data), sr


def mix_into(buf, x, start, gain=1.0, pan=0.0):
    """Adds mono or stereo x into stereo buf at sample `start` (wrapping is the caller's job).
    pan -1 left .. +1 right (constant power)."""
    if start >= len(buf):
        return
    end = min(start + len(x), len(buf))
    x = x[:end - start]
    if x.ndim == 1:
        a = (pan + 1) * np.pi / 4
        buf[start:end, 0] += x * gain * np.cos(a)
        buf[start:end, 1] += x * gain * np.sin(a)
    else:
        buf[start:end] += x * gain


# ---------- instruments (used by the music and the jingles) ----------

def midi_hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def marimba(freq, sr, vel=1.0, rng=None, length=None):
    """Wooden bar: fundamental, the tuned 4th partial and a faint 10th, a soft mallet."""
    tau = float(np.interp(freq, [100, 300, 1000], [1.1, 0.75, 0.38]))
    n = samples(length or tau * 4.5, sr)
    x = additive(freq, n, sr, [(1, 1.0, tau), (3.98, 0.22 * vel, tau * 0.22), (9.9, 0.05 * vel, tau * 0.07)])
    x *= env_exp(n, sr, 0.0015, 10.0)
    if rng is not None:
        k = samples(0.006, sr)
        click = lowpass(rng.standard_normal(k), 2200 + 1500 * vel, sr) * np.linspace(1, 0, k) ** 2
        x[:k] += click * 0.12 * vel
    return fade(x * vel, sr, 0.0005, 0.05)


def glock(freq, sr, vel=1.0, length=None):
    """Glockenspiel bar, kept soft: few upper partials, quick to fade."""
    tau = 0.9
    n = samples(length or 3.2, sr)
    x = additive(freq, n, sr, [(1, 1.0, tau), (2.76, 0.18, tau * 0.35), (5.40, 0.06, tau * 0.15)])
    x *= env_exp(n, sr, 0.001, 10.0)
    return fade(lowpass(x, 6000, sr) * vel, sr, 0.0005, 0.05)


def pluck_bass(freq, sr, vel=1.0, length=1.6):
    """Soft plucked upright-ish bass: harmonics that fade faster the higher they are."""
    n = samples(length, sr)
    parts = [(k, 1.0 / k ** 1.4, 1.0 / (1.4 + 2.2 * k)) for k in range(1, 9)]
    x = additive(freq, n, sr, parts)
    x *= env_exp(n, sr, 0.004, 0.9)
    x = lowpass(x, 900, sr)
    return fade(x * vel, sr, 0.001, 0.08)


def pad_note(freq, n, sr, rng, detune_cents=5.0):
    """Warm pad voice: three detuned soft saws, dark, stereo from the detune."""
    left = np.zeros(n)
    right = np.zeros(n)
    for i, c in enumerate([-detune_cents, 0.0, detune_cents]):
        f = freq * 2 ** (c / 1200)
        v = soft_saw(f, n, sr, harmonics=8, tilt=1.3)
        p = rng.uniform(0, 1)
        left += v * (0.6 + 0.4 * (i == 0)) * (0.5 + 0.5 * p)
        right += v * (0.6 + 0.4 * (i == 2)) * (1.0 - 0.5 * p)
    st = np.stack([left, right], axis=1)
    return lowpass(st, 1100, sr)


def shaker(sr, rng, vel=1.0, length=0.09):
    n = samples(length, sr)
    x = bandpass(rng.standard_normal(n), 2500, 7000, sr)
    x *= env_adsr(n, sr, 0.012, 0.03, 0.25, 0.04)
    return lowpass(x, 6500, sr) * vel


def brush(sr, rng, vel=1.0, length=0.28):
    n = samples(length, sr)
    x = bandpass(rng.standard_normal(n), 600, 4500, sr)
    x *= env_adsr(n, sr, 0.03, 0.08, 0.35, 0.16)
    return x * vel


def soft_kick(sr, vel=1.0):
    n = samples(0.32, sr)
    f = 48 + 42 * np.exp(-secs(n, sr) / 0.03)
    x = sine(f, n, sr) * env_exp(n, sr, 0.002, 0.09)
    return lowpass(x, 400, sr) * vel
