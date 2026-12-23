#!/usr/bin/env python3
"""Every animal and body sound of the boar fight, made from noise and sine waves (no recordings, nothing borrowed).
Run: python3 tools/gen_beast_audio.py   (needs numpy). Writes assets/audio/beast_*.wav, 22 kHz mono."""
import wave, os, numpy as np
R = 22050; rng = np.random.default_rng(7); OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
T = lambda s: np.arange(int(s * R)) / R
def noise(n): return rng.normal(size=n)
def band(x, lo, hi):
    f = np.fft.rfftfreq(len(x), 1 / R); X = np.fft.rfft(x); w = 1 / (1 + (lo / np.maximum(f, 1)) ** 6) / (1 + (f / hi) ** 6); return np.fft.irfft(X * w, len(x))
def env(n, a, d, p=2.0): t = np.arange(n) / R; return np.minimum(t / max(a, 1e-4), 1) * np.exp(-np.maximum(t - a, 0) / d) * np.minimum((n / R - t) / .01, 1)
def voice(f0, dur, forms, rough=.3, breath=.25, seed=0):
    """a throat: a buzzy pulse train at f0(t) with jitter, pushed through a few resonances"""
    t = T(dur); f = f0(t / dur) * (1 + rough * .10 * band(noise(len(t)), 8, 45) * 6); ph = 2 * np.pi * np.cumsum(f) / R
    src = np.sign(np.sin(ph)) * .4 + np.sin(ph) + .6 * np.sin(2 * ph + .4) + .4 * np.sin(3 * ph) + .25 * np.sin(5 * ph)
    src *= 1 + rough * np.sin(ph * .5) + rough * .6 * band(noise(len(t)), 20, 90) * 8; src += breath * noise(len(t)) * 1.4; y = np.zeros(len(t))
    for c, w, g in forms: y += g * band(src, c - w, c + w)
    return y
def save(name, y, peak=.85):
    y = np.tanh(y / (np.abs(y).max() + 1e-9) * 1.6); y = y / np.abs(y).max() * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((y * 32767).astype("<i2").tobytes())
    print(name, round(len(y) / R, 2))
def mix(*xs):
    n = max(len(x) for x in xs); y = np.zeros(n)
    for x in xs: y[:len(x)] += x
    return y
def late(x, s): return np.r_[np.zeros(int(s * R)), x]
PIG = [(420, 160, 1.), (1050, 260, .8), (2300, 500, .5)]
g = voice(lambda u: 92 - 22 * u, .34, PIG, .9, .5); save("beast_grunt", g * env(len(g), .02, .12))
s = voice(lambda u: 520 + 420 * np.sin(np.pi * np.minimum(u * 1.3, 1)) - 120 * u, .72, [(900, 300, .8), (1900, 500, 1.), (3400, 700, .6)], .8, .35); save("beast_squeal", s * env(len(s), .03, .40))
r = voice(lambda u: 74 + 46 * u, .85, PIG, 1., .6); save("beast_roar", r * np.interp(np.linspace(0, 1, len(r)), [0, .55, .85, 1], [.25, .8, 1, 0]))
h = voice(lambda u: 300 - 150 * u, .30, PIG, .8, .4); save("beast_boar_hurt", h * env(len(h), .008, .12))
y = voice(lambda u: 760 + 260 * np.sin(np.pi * u) - 200 * u, .22, [(1100, 300, 1.), (2600, 600, .7)], .25, .2); save("beast_yip", y * env(len(y), .008, .09))
k = voice(lambda u: 640 - 330 * u, .36, [(900, 260, 1.), (2100, 500, .6)], .35, .25); save("beast_pet_hurt", k * env(len(k), .01, .15))
z = band(noise(int(.42 * R)), 3200, 9000); save("beast_hiss", z * env(len(z), .05, .16), .6)
n = int(.20 * R); save("beast_snap", mix(band(noise(n), 1200, 5200) * env(n, .001, .012) * 1.6, late(band(noise(n), 300, 1500) * env(n, .001, .03), .012)))
t = T(.45); thud = np.sin(2 * np.pi * np.cumsum(95 * np.exp(-t * 9) + 38) / R) * np.exp(-t * 11) * 1.6 + band(noise(len(t)), 60, 700) * np.exp(-t * 26) * 2.2; save("beast_thud", thud)
t = T(.26); save("beast_hit", np.sin(2 * np.pi * np.cumsum(170 * np.exp(-t * 16) + 52) / R) * np.exp(-t * 17) * 1.3 + band(noise(len(t)), 500, 3200) * np.exp(-t * 60) * 2.2)
cr = np.zeros(int(.7 * R))
for i, at in enumerate((0, .018, .043, .075, .13)):
    m = int(.12 * R); c = band(noise(m), 900 + 300 * i, 6500) * env(m, .0008, .014 - .001 * i) * (1.4 - .18 * i); o = int(at * R); cr[o:o + m] += c
t = T(.7); save("beast_crack", cr * 2 + thud_ if (thud_ := np.r_[thud * .6, np.zeros(len(cr) - len(thud))]) is not None else cr)
w = int(.30 * R); save("beast_whoosh", band(noise(w), 350, 2600) * np.sin(np.pi * np.linspace(0, 1, w)) ** 2.2, .55)
w = int(.55 * R); save("beast_dirt", band(noise(w), 250, 3800) * (np.abs(band(noise(w), 10, 60)) * 9 + .2) * env(w, .02, .20), .7)
w = int(.34 * R); save("beast_scrape", band(noise(w), 200, 1500) * np.interp(np.linspace(0, 1, w), [0, .3, 1], [0, 1, 0]) * (1 + .7 * np.sin(2 * np.pi * 38 * T(.34))), .6)
t = T(.8); save("beast_close", (np.sin(2 * np.pi * 880 * t) + .5 * np.sin(2 * np.pi * 1320 * t)) * np.exp(-t * 6) * .5 + band(noise(len(t)), 1500, 7000) * np.sin(np.pi * np.minimum(t / .5, 1)) ** 2 * .5, .45)
