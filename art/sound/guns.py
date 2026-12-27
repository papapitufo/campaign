# Builds the gun sounds of the game from the dry CC0 recordings in art/sound/dry: the recording itself, driven hard, over a
# slowed-down copy for weight, a chest thump, the gas leaving the barrel and the working parts; then what the street sends back.
# Run: /Applications/Blender.app/Contents/MacOS/Blender -b --python-exit-code 1 -P art/sound/guns.py   (only for its numpy)
# Writes assets/sounds: g<n>_<k> the shot close by, f<n> the same shot from streets away, tail_<s|m|l> the echo, quiet.
import os, wave
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "../../assets/sounds"); SR = 44100
rng = np.random.default_rng(7)

def read(n):
    w = wave.open(os.path.join(HERE, "dry", n + ".wav")); x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32768
    return x.reshape(-1, w.getnchannels()).mean(1)
def write(n, x):
    x = np.clip(x, -1, 1); w = wave.open(os.path.join(OUT, n + ".wav"), "wb"); w.setnchannels(1 if x.ndim == 1 else x.shape[1]); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((x * 32000).astype("<i2").tobytes()); w.close()
def band(x, lo=0.0, hi=30000.0, steep=4):
    n = len(x); f = np.fft.rfftfreq(2 * n, 1 / SR); g = 1 / (1 + (f / hi) ** (2 * steep)) ** 0.5
    if lo > 0: g = g * (1 - 1 / (1 + (f / lo) ** (2 * steep)) ** 0.5)
    return np.fft.irfft(np.fft.rfft(x, 2 * n) * g, 2 * n)[:n]
def fit(x, n): return np.pad(x, (0, max(0, n - len(x))))[:n]
def slow(x, k): return np.interp(np.arange(int(len(x) / k)) * k, np.arange(len(x)), x)
def onset(x): return x[max(0, int(np.argmax(np.abs(x) > 0.25 * np.abs(x).max())) - 40):]
def unit(x): return x / (np.abs(x).max() + 1e-9)
def T(n): return np.arange(n) / SR
def fade(x, s=0.04): k = int(s * SR); x = x.copy(); x[-k:] *= np.linspace(1, 0, k); return x

def shot(dry, q):
    n = int(q["long"] * SR); t = T(n); x = fit(unit(onset(dry)), n)
    top = np.tanh(x * q["drive"])                                             # the recording, its quiet parts pulled up
    body = np.tanh(fit(band(slow(unit(onset(dry)), q["deep"]), 45, 1400), n) * q["drive"] * 1.6)
    f0, f1 = q["thump"]; sweep = f1 * t + (f0 - f1) * q["drop"] * (1 - np.exp(-t / q["drop"]))
    thump = np.tanh(2.2 * np.sin(2 * np.pi * sweep) * np.exp(-t / q["ring"])) * np.minimum(t * 900, 1)
    gas = rng.standard_normal(n); lo, hi = band(gas, 50, 420), band(gas, 300, 3800)
    gas = lo / lo.std() * np.exp(-t / (q["ring"] * 1.1)) * 0.42 + hi / hi.std() * np.exp(-t / q["gas"]) * 0.30
    crack = band(rng.standard_normal(n), 1800) * np.exp(-t / 0.0022) * 0.5
    y = top * q["mix"][0] + body * q["mix"][1] + thump * q["mix"][2] + gas * q["mix"][3] + crack * q["mix"][4]
    for at, hz, much in q["parts"]:                                            # bolt, link, pump: struck metal
        u = np.maximum(t - at, 0); on = t >= at
        y += on * much * (sum(np.sin(2 * np.pi * hz * m * u) * np.exp(-u * d) * a for m, d, a in [(1, 90, .5), (1.63, 130, .35), (2.71, 190, .25)]) + band(rng.standard_normal(n), 900, 5000) * np.exp(-u * 160) * 0.6)
    y = band(y, 28, 15000, 2); y = np.tanh(unit(y + band(y, 1300, 9000, 2) * 1.5) * 2.1)
    return fade(unit(y) * 0.94)

def street(src, secs, dark, seed):                                             # late returns off the house fronts, then a long roll
    r = np.random.default_rng(seed); n = int(secs * SR); t = T(n); out = np.zeros((n, 2)); s = band(fit(src, n), 60, dark)
    for c in range(2):
        for k in range(9):
            d = int((0.045 + 0.052 * k * r.uniform(0.8, 1.35)) * SR * (secs / 1.6) ** 0.5)
            if d < n: out[d:, c] += band(s, 40, dark / (1 + 0.28 * k))[:n - d] * 0.62 * 0.74 ** k * r.uniform(0.7, 1.1)
        roll = r.standard_normal(n); low = band(roll, 45, 260); mid = band(roll, 200, dark)
        slow_ = 1 + 0.35 * np.interp(t, np.linspace(0, secs, 14), r.uniform(-1, 1, 14))
        out[:, c] += (low / low.std() * 0.16 * np.exp(-t / (secs * 0.30)) + mid / mid.std() * 0.085 * np.exp(-t / (secs * 0.17))) * np.minimum(t * 22, 1) * slow_
    out /= np.abs(out).max(); return np.stack([fade(np.tanh(out[:, c] * 1.7) / np.tanh(1.7), secs * 0.3) for c in range(2)], 1) * 0.9

small = dict(drive=3.0, deep=0.72, thump=(210, 78), drop=0.016, ring=0.050, gas=0.030, long=0.42, mix=(.75, .55, .75, .55, .9))
smg = dict(small, thump=(190, 74), ring=0.042, long=0.34)
rifle = dict(drive=3.4, deep=0.62, thump=(170, 60), drop=0.022, ring=0.070, gas=0.038, long=0.50, mix=(.75, .70, .95, .65, 1.0))
heavy = dict(drive=3.8, deep=0.55, thump=(150, 50), drop=0.028, ring=0.095, gas=0.050, long=0.62, mix=(.70, .85, 1.1, .75, .95))
GUNS = [
    dict(small, parts=[(.052, 2300, .10)]),                                                                 # Pip
    dict(heavy, thump=(140, 46), ring=0.125, gas=0.070, long=0.95, parts=[(.33, 820, .16), (.47, 1050, .18)]),  # Scatterbell: pump
    dict(smg, parts=[(.045, 1700, .12)]),                                                                   # Chatterbox
    dict(rifle, thump=(165, 54), ring=0.095, long=0.70, parts=[(.070, 1400, .12)]),                         # Longwave
    dict(heavy, drive=4.4, deep=0.48, thump=(135, 40), drop=0.040, ring=0.17, gas=0.085, long=1.15, parts=[(.52, 900, .10), (.70, 1250, .12)]),  # Needle: bolt
    dict(smg, thump=(230, 92), ring=0.032, long=0.28, parts=[(.036, 2500, .12)]),                           # Magpie
    dict(heavy, ring=0.080, long=0.50, parts=[(.055, 620, .22), (.085, 1500, .10)]),                        # Foghorn
    dict(rifle, ring=0.058, long=0.42, parts=[(.040, 1900, .18), (.062, 2600, .12)]),                       # Rattler: belt links
    dict(rifle, thump=(180, 66), ring=0.040, gas=0.026, long=0.30, parts=[(.022, 1300, .16)]),              # Hailstorm
    dict(heavy, thump=(150, 48), ring=0.115, long=0.72, parts=[(.075, 700, .20)]),                          # Anvil
    dict(smg, thump=(250, 100), ring=0.028, long=0.25, parts=[(.030, 3000, .10)]),                          # Cricket
    dict(heavy, thump=(145, 47), ring=0.105, gas=0.060, long=0.80, parts=[(.12, 520, .20), (.20, 760, .14)])]   # Tumbler: drum turns
near = []
for g, q in enumerate(GUNS):
    for k in range(3):
        y = shot(read("g%d_%d" % (g, k)), q); write("g%d_%d" % (g, k), y); near.append(y) if k == 0 else None
for n, g, secs, dark in [("s", 0, 1.1, 1500), ("m", 3, 1.9, 1200), ("l", 4, 3.2, 950)]: write("tail_" + n, street(near[g], secs, dark, 3 + g))
for g in range(len(GUNS)):                                                     # streets away: no edge left, only the boom and its roll
    secs = [1.3, 2.0, 1.2, 2.2, 3.2, 1.1, 1.4, 1.2, 1.0, 1.9, 1.0, 1.8][g]; n = int(secs * SR); x = fit(near[g], n)
    y = band(x, 40, 620, 2) * 1.5 + band(x, 1500, 5000) * 0.10 + street(near[g], secs, 700, 50 + g).mean(1) * 0.55
    k = int(0.004 * SR); y[:k] *= np.linspace(0, 1, k); write("f%d" % g, fade(np.tanh(unit(y) * 1.5) / np.tanh(1.5) * 0.92, secs * 0.3))
q = read("quiet"); n = int(0.5 * SR); t = T(n); q = fit(unit(onset(q)), n)     # silenced: a cough, a thump, the bolt
y = np.tanh(q * 2.2) * 0.5 + np.sin(2 * np.pi * (70 * t + 1.1 * (1 - np.exp(-t * 60)))) * np.exp(-t / 0.040) * 0.6 + band(rng.standard_normal(n), 250, 1700) * np.exp(-t / 0.028) * 0.7
write("quiet", fade(unit(y) * 0.7))
