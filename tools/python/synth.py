"""Small instrument kit for make_audio.py: everything is computed with numpy, no samples are used."""
import numpy as np

SR = 44100
rng = np.random.default_rng(7)


def t_(d): return np.arange(int(d * SR)) / SR
def env(n, a=.004, d=.2, curve=1.0):
    """Percussive envelope: linear attack, exponential decay with time constant d."""
    t = np.arange(n) / SR; e = np.exp(-t / d) ** curve; k = max(int(a * SR), 1); e[:k] *= np.linspace(0, 1, k); return e
def fade(x, a=.003, b=.01):
    x = x.copy(); k = max(int(a * SR), 1); m = max(int(b * SR), 1); x[:k] *= np.linspace(0, 1, k).reshape((-1,) + (1,) * (x.ndim - 1)); x[-m:] *= np.linspace(1, 0, m).reshape((-1,) + (1,) * (x.ndim - 1)); return x
def noise(d): return rng.standard_normal(int(d * SR))


def shape(x, f):
    """Filter in the frequency domain, f maps Hz to gain."""
    n = len(x); m = 1 << int(np.ceil(np.log2(n + 2048))); X = np.fft.rfft(x, m, axis=0); w = np.fft.rfftfreq(m, 1 / SR)
    g = f(np.maximum(w, 1e-3)); return np.fft.irfft(X * (g if x.ndim == 1 else g[:, None]), m, axis=0)[:n]
def lp(x, fc, o=2): return shape(x, lambda w: 1 / np.sqrt(1 + (w / fc) ** (2 * o)))
def hp(x, fc, o=2): return shape(x, lambda w: 1 / np.sqrt(1 + (fc / w) ** (2 * o)))
def bp(x, fc, q=2.0): return shape(x, lambda w: 1 / np.sqrt(1 + (q * (w / fc - fc / w)) ** 2))


def add(buf, x, at, g=1.0, pan=0.0):
    """Mixes a mono or stereo piece into a stereo buffer, wrapping past the end so loops stay seamless."""
    i = int(at * SR); n = len(buf)
    if x.ndim == 1: x = np.stack([x * np.cos((pan + 1) * np.pi / 4), x * np.sin((pan + 1) * np.pi / 4)], -1) * 1.414
    while len(x) > 0:
        i %= n; k = min(len(x), n - i); buf[i:i + k] += x[:k] * g; x = x[k:]; i += k
    return buf


# --- pitched instruments ---------------------------------------------------------------------------

def bar(f, d, parts, vel=1.0, knock=.0):
    t = t_(d); y = np.zeros_like(t)
    for r, a, tau in parts:
        if f * r < 17000: y += a * np.sin(2 * np.pi * f * r * t + rng.uniform(0, .5)) * np.exp(-t / tau)
    if knock: k = hp(lp(noise(.03), 5200), 700) * env(int(.03 * SR), .0005, .006); y[:len(k)] += k * knock
    y[:60] *= np.linspace(0, 1, 60); return fade(y, .0005, .03) * vel


def kalimba(f, vel=1.0): return bar(f, 1.5, [(1, 1, .42), (2.0, .16, .22), (5.42, .20 * vel, .055), (8.9, .07 * vel, .028)], vel, .16)
def musicbox(f, vel=1.0): return bar(f, 2.4, [(1, .9, .75), (2.003, .22, .5), (3.01, .10, .3), (6.27, .24 * vel, .16), (11.3, .06, .05)], vel, .05)
def marimba(f, vel=1.0): return bar(f, .9, [(1, 1, .20), (3.93, .28 * vel, .06), (9.2, .10 * vel, .022)], vel, .22)
def toypiano(f, vel=1.0): return bar(f, 1.3, [(1, .7, .35), (2.76, .34 * vel, .16), (5.40, .16 * vel, .08), (8.93, .06, .04)], vel, .25)
def celesta(f, vel=1.0): return bar(f, 1.8, [(1, 1, .6), (4.0, .20 * vel, .16), (10.8, .05, .05)], vel, .06)


def pluck(f, d=1.2, bright=.5, vel=1.0, damp=.996):
    """Karplus-Strong string, computed one period at a time."""
    n = int(d * SR); N = SR / f - .5; P = int(N); fr = N - P; ex = lp(rng.standard_normal(P + 2), 1200 + 7000 * bright * vel, 1); ex -= ex.mean()
    y = np.zeros(n + P + 2); y[:P + 2] = ex / (np.abs(ex).max() + 1e-9)
    for s in range(P + 2, n + P + 2, P):
        e = min(s + P, n + P + 2); a = y[s - P - 1:e - P - 1]; b = y[s - P - 2:e - P - 2]; c = y[s - P:e - P]
        v = (1 - fr) * a + fr * b; w = (1 - fr) * c + fr * a if e - s <= P else v
        y[s:e] = damp * (.5 * v + .5 * w)[:e - s]
    return fade(y[P + 2:], .001, .05) * vel


def uke(f, vel=1.0): return hp(pluck(f, .9, .45, vel, .992), 140)
def pizz(f, vel=1.0):
    d = .7; t = t_(d); return lp(pluck(f, d, .12, 1, .985), 900) * .6 * vel + np.sin(2 * np.pi * f * t) * env(len(t), .004, .16) * .8 * vel


def reed(f, d, vel=1.0, vib=5.2):
    """Little accordion: two detuned reeds behind a soft wooden case."""
    t = t_(d + .12); v = 1 + .0025 * np.sin(2 * np.pi * vib * t) * np.clip(t * 3, 0, 1); y = 0
    for det, a in [(1.0, 1), (1.006, .7)]:
        ph = 2 * np.pi * np.cumsum(f * det * v) / SR
        for k in range(1, 9): y = y + a * np.sin(k * ph) / k ** 1.25 * (1 if k % 2 else .55)
    e = np.minimum(np.clip(t / .05, 0, 1), np.clip((d + .12 - t) / .12, 0, 1)); return lp(y * e, 1900, 2) * .4 * vel


def flute(f, d, vel=1.0):
    """Acorn-cap whistle."""
    t = t_(d + .1); vib = 1 + .005 * np.sin(2 * np.pi * 5.4 * t) * np.clip((t - .15) * 4, 0, 1); ph = 2 * np.pi * np.cumsum(f * vib * (1 - .03 * np.exp(-t / .02))) / SR
    y = np.sin(ph) + .12 * np.sin(2 * ph) + .05 * np.sin(3 * ph); br = bp(noise(d + .1)[:len(t)], f * 1.9, 1.2) * .10
    e = np.minimum(np.clip(t / .035, 0, 1), np.clip((d + .1 - t) / .1, 0, 1)); return (y * .5 + br * (.6 + 1.6 * np.exp(-t / .03))) * e * vel


def pad(fs, d, vel=1.0, bright=900):
    """Soft choir of detuned sines for a whole chord, stereo."""
    t = t_(d + 1.2); L = np.zeros_like(t); R = np.zeros_like(t)
    for f in fs:
        for k, a in [(1, 1), (2, .32), (3, .16), (4, .07)]:
            for s in (-1, 1):
                w = 2 * np.pi * f * k * (1 + s * .0016) * t + rng.uniform(0, 6.28); q = a * np.sin(w + .4 * np.sin(2 * np.pi * .23 * t + k)); L += q * (.75 - .25 * s); R += q * (.75 + .25 * s)
    e = np.minimum(np.clip(t / .9, 0, 1), np.clip((d + 1.2 - t) / 1.2, 0, 1)); e = e * e * (3 - 2 * e); return lp(np.stack([L, R], -1) * e[:, None], bright, 1) * vel / (len(fs) * 2)


# --- small percussion --------------------------------------------------------------------------------

def ticktock(hi=True, vel=1.0):
    f = 2300 if hi else 1700; t = t_(.05); y = np.sin(2 * np.pi * f * t) * np.exp(-t / .006) + .5 * np.sin(2 * np.pi * f * 2.7 * t) * np.exp(-t / .003); return fade(y + hp(noise(.05), 3000) * np.exp(-t / .002) * .4, .0003, .01) * vel * .5
def shaker(vel=1.0, d=.07): n = noise(d); return fade(bp(n, 6800, 1.1) * np.sin(np.linspace(0, np.pi, len(n))) ** 2, .001, .01) * vel * .5
def wood(f=900, vel=1.0): return bar(f, .16, [(1, 1, .028), (2.4, .4, .012), (4.1, .2, .006)], vel, .3)
def brush(vel=1.0): n = noise(.16); return fade(bp(n, 3200, .7) * env(len(n), .012, .045), .002, .02) * vel * .5
def bells(vel=1.0):
    y = np.zeros(int(.30 * SR))
    for _ in range(9):
        f = rng.uniform(5200, 8800); i = int(rng.uniform(0, .035) * SR); t = np.arange(len(y) - i) / SR; y[i:] += np.sin(2 * np.pi * f * t) * np.exp(-t / rng.uniform(.03, .08))
    return fade(y, .001, .03) * vel * .10
def boom(vel=1.0): t = t_(.3); return np.sin(2 * np.pi * (62 * t + 14 * (1 - np.exp(-t / .03)) * .4)) * env(len(t), .003, .08) * vel


# --- room --------------------------------------------------------------------------------------------------

def reverb(x, wet=.2, size=1.1, dark=3800, pre=.012):
    """Convolution with synthetic, slowly darkening noise. Stereo out; circular, so loops stay loops."""
    if x.ndim == 1: x = np.stack([x, x], -1)
    n = int(size * 2.2 * SR); t = np.arange(n) / SR; ir = rng.standard_normal((n, 2)) * np.exp(-t / (size * .32))[:, None]
    ir = lp(ir, dark, 1) * .6 + hp(lp(ir, dark * 1.8, 1), 1500, 1) * np.exp(-t / .12)[:, None] * .5; ir = hp(ir, 180, 1); k = int(pre * SR); ir = np.concatenate([np.zeros((k, 2)), ir]); ir /= np.sqrt((ir ** 2).sum(0))
    m = len(x) if len(x) > len(ir) else len(x) + len(ir); X = np.fft.rfft(x, m, axis=0); H = np.fft.rfft(ir, m, axis=0); y = np.fft.irfft(X * H, m, axis=0)[:len(x)]; return x * (1 - wet * .4) + y * wet


def limit(x, peak=.89, drive=1.0):
    x = x * drive / (np.abs(x).max() + 1e-9); return np.tanh(x * 1.15) / np.tanh(1.15) * peak


NAMES = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
def hz(n):
    """'F#5' -> frequency"""
    k = NAMES[n[0]] + (1 if '#' in n else 0) - (1 if 'b' in n else 0); return 440.0 * 2 ** ((k + 12 * (int(n[-1]) + 1) - 69) / 12)
