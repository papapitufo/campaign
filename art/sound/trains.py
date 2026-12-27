# Sounds of the railways, all synthesised: a rolling loop with rail joints, brakes, doors and a two-tone chime.
# Run: Blender -b --python art/sound/trains.py   (Blender's Python has numpy)
import numpy as np, wave, os
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "sounds")
rng = np.random.default_rng(7)
def write(n, x):
    w = wave.open(os.path.join(OUT, n + ".wav"), "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((np.clip(x, -1, 1) * 32000).astype("<i2").tobytes()); w.close()
def band(x, lo, hi):
    f = np.fft.rfftfreq(len(x), 1 / SR); g = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))
unit = lambda x: x / np.abs(x).max()
secs = 4.0; n = int(SR * secs); t = np.arange(n) / SR # everything repeats exactly after four seconds, so the loop has no seam
roll = unit(band(rng.normal(size=n), 28, 170)) * 0.8 + unit(band(rng.normal(size=n), 300, 1400)) * 0.22 * (0.75 + 0.25 * np.sin(2 * np.pi * t * 1.5))
hum = sum(np.sin(2 * np.pi * 57.0 * k * t + k) / k for k in (1, 2, 3, 5)) * 0.10
clack = np.zeros(n)
for beat in range(4):
    for off, loud in ((0.0, 1.0), (0.11, 0.8), (0.48, 0.55), (0.59, 0.45)):
        s = np.arange(int(0.16 * SR)) / SR
        hit = (np.sin(2 * np.pi * 92 * s) * np.exp(-s * 38) + 0.5 * np.sin(2 * np.pi * 410 * s) * np.exp(-s * 70) + 0.35 * rng.normal(size=len(s)) * np.exp(-s * 160)) * loud
        i = (int((beat + off) * SR) + np.arange(len(s))) % n; clack[i] += hit
write("train", np.tanh((roll + hum + clack * 0.62) * 1.1) * 0.8)
t = np.arange(int(SR * 2.7)) / SR # brakes: a few steel notes sinking, over air
sq = sum(np.sin(2 * np.pi * np.cumsum(f * (1 - 0.05 * t / 2.7) + 7 * np.sin(2 * np.pi * 5.1 * t + k)) / SR) * a for k, (f, a) in enumerate(((1380, .5), (2090, .35), (3170, .16))))
write("brake", (sq * 0.16 + unit(band(rng.normal(size=len(t)), 900, 5000)) * 0.12) * np.minimum(1, t * 2.2) * np.minimum(1, (2.7 - t) * 2.5) * 0.9)
t = np.arange(int(SR * 1.5)) / SR
note = lambda f, at: np.where(t > at, np.sin(2 * np.pi * f * (t - at)) * np.exp(-np.maximum(t - at, 0) * 3.4) + 0.3 * np.sin(2 * np.pi * 2 * f * (t - at)) * np.exp(-np.maximum(t - at, 0) * 6), 0)
write("chime", (note(659.3, 0.0) + note(523.3, 0.42)) * 0.42 * np.minimum(1, (1.5 - t) * 8))
t = np.arange(int(SR * 0.9)) / SR # doors: air, a slide and a thump
write("gates", unit(band(rng.normal(size=len(t)), 1500, 9000)) * 0.30 * np.exp(-t * 7) + unit(band(rng.normal(size=len(t)), 200, 900)) * 0.22 * np.minimum(1, t * 8) * (t < 0.62) + np.where(t > 0.62, np.sin(2 * np.pi * 85 * (t - 0.62)) * np.exp(-np.maximum(t - 0.62, 0) * 26), 0) * 0.7)
print("TRAINS written")
