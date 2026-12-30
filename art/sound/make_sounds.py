import subprocess
import sys
import tempfile
import wave
import zlib
from pathlib import Path

import numpy as np
from scipy import ndimage, signal

SR = 44100
SEED = 1907
OUT = Path(__file__).resolve().parents[2] / "app/XMageMobile/Resources/Table"
CEILING = 10 ** (-1.5 / 20)

rng = np.random.default_rng(SEED)


def reseed(name):
    global rng
    rng = np.random.default_rng([SEED, zlib.crc32(name.encode())])


def secs(t):
    return int(round(t * SR))


def zeros(t):
    return np.zeros(secs(t))


def axis(n):
    return np.arange(n) / SR


def jitter(amount=0.04):
    return 1 + rng.uniform(-amount, amount)


def add(dst, src, at=0.0, gain=1.0):
    i = secs(at)
    n = min(len(src), len(dst) - i)
    if n > 0:
        dst[i:i + n] += src[:n] * gain
    return dst


def lp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, "low", fs=SR, output="sos"), x)


def hp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, "high", fs=SR, output="sos"), x)


def bp(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], "band", fs=SR, output="sos"), x)


def noise(n):
    return rng.standard_normal(n)


def release(x, part=0.3):
    m = max(int(len(x) * part), 1)
    x[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
    return x


def env(n, attack, decay):
    t = axis(n)
    return np.clip(t / max(attack, 1 / SR), 0, 1) * np.exp(-np.maximum(t - attack, 0) / decay)


def swell(n, peak, sharp=2.0):
    t = np.linspace(0, 1, n)
    up = np.clip(t / peak, 0, 1) ** sharp
    down = np.clip((1 - t) / (1 - peak), 0, 1) ** sharp
    return np.where(t < peak, up, down)


def burst(dur, lo, hi, decay, attack=0.001):
    n = secs(dur)
    x = bp(noise(n), lo, hi) * env(n, attack, decay)
    return release(x / (np.max(np.abs(x)) + 1e-9))


def modes(dur, partials, attack=0.0008):
    n = secs(dur)
    t = axis(n)
    x = np.zeros(n)
    for f, amp, decay in partials:
        if f < SR * 0.45:
            x += amp * np.sin(2 * np.pi * f * t + rng.uniform(-0.3, 0.3)) * np.exp(-t / decay)
    x *= np.clip(t / attack, 0, 1)
    return release(x / (np.max(np.abs(x)) + 1e-9))


def tone(freqs, decay_shape=None):
    phase = 2 * np.pi * np.cumsum(freqs) / SR
    x = np.sin(phase)
    return x if decay_shape is None else x * decay_shape


def wood(f, dur=0.25, decay=0.05):
    return modes(dur, [(f * r * jitter(0.02), a, decay * d) for r, a, d in
                       [(1, 1, 1), (2.57, 0.55, 0.6), (4.21, 0.3, 0.4), (6.3, 0.15, 0.25)]])


def slate(f, dur=0.2, decay=0.03):
    return modes(dur, [(f * r * jitter(0.03), a, decay * d) for r, a, d in
                       [(1, 1, 1), (1.83, 0.7, 0.7), (2.71, 0.45, 0.55), (4.6, 0.25, 0.3)]])


def brass(f, dur, decay, bright=1.0):
    spec = [(0.5, 0.22, 1.1), (1.0, 1.0, 1.0), (1.004, 0.45, 0.9), (2.0, 0.42 * bright, 0.6),
            (2.76, 0.2 * bright, 0.4), (3.01, 0.14 * bright, 0.38), (4.07, 0.08 * bright, 0.22),
            (5.43, 0.05 * bright, 0.14)]
    return modes(dur, [(f * r, a, decay * d) for r, a, d in spec], attack=0.0025)


def glass(f, dur, decay):
    return modes(dur, [(f * r * jitter(0.004), a, decay * d) for r, a, d in
                       [(1, 1, 1), (1.002, 0.5, 0.9), (2.32, 0.3, 0.5), (4.25, 0.12, 0.25)]], attack=0.003)


def coin(f, dur=0.3, decay=0.06):
    return modes(dur, [(f * r * jitter(0.015), a, decay * d) for r, a, d in
                       [(1, 1, 1), (1.47, 0.8, 0.85), (2.09, 0.65, 0.6), (2.56, 0.45, 0.5),
                        (3.31, 0.3, 0.35), (4.14, 0.18, 0.25)]], attack=0.0004)


def thump(f0, f1, dur, decay, glide=0.03):
    n = secs(dur)
    t = axis(n)
    f = f1 + (f0 - f1) * np.exp(-t / glide)
    x = tone(f) * env(n, 0.002, decay)
    x += 0.25 * tone(f * 1.63) * env(n, 0.002, decay * 0.55)
    return release(x)


def grains(dur, rate, lo, hi, shape=None, length=(0.002, 0.012)):
    n = secs(dur)
    x = np.zeros(n)
    for _ in range(int(rate * dur)):
        at = rng.uniform(0, dur)
        g = shape(at / dur) if shape else 1.0
        l = rng.uniform(*length)
        f = np.exp(rng.uniform(np.log(lo), np.log(hi)))
        grain = burst(l * 3, f * 0.75, min(f * 1.35, 18000), l * 0.6, 0.0004)
        add(x, grain, at, g * rng.uniform(0.2, 1.0) ** 2)
    return x


def svf_band(x, cutoff, q):
    f = 2 * np.sin(np.pi * np.minimum(cutoff, SR / 6) / SR)
    low = band = 0.0
    damp = 1 / q
    out = np.empty(len(x))
    for i, (s, k) in enumerate(zip(x.tolist(), f.tolist())):
        low += k * band
        high = s - low - damp * band
        band += k * high
        out[i] = band
    return out


def sweep(dur, f0, f1, q=2.0, peak=0.6, sharp=1.6):
    n = secs(dur)
    cut = f0 * (f1 / f0) ** np.linspace(0, 1, n)
    x = svf_band(noise(n), cut, q) * swell(n, peak, sharp)
    return x / (np.max(np.abs(x)) + 1e-9)


def creak(dur, f0, f1, res):
    n = secs(dur)
    f = np.linspace(f0, f1, n) * (1 + 0.15 * lp(noise(n), 30) * 8)
    phase = np.cumsum(np.maximum(f, 5)) / SR
    pulses = np.diff(np.floor(phase), prepend=0.0)
    y = sum(bp(pulses, r * 0.85, r * 1.15, 1) for r in res)
    y *= swell(n, 0.4, 1.0)
    return y / (np.max(np.abs(y)) + 1e-9)


def room_ir(seed_offset=0, length=0.45, rt=0.34, tone_hz=4200):
    r = np.random.default_rng([SEED, 77, seed_offset])
    n = secs(length)
    ir = np.zeros(n)
    for delay, gain in [(0.0071, 0.5), (0.0113, -0.42), (0.0167, 0.36), (0.0229, -0.3),
                        (0.0311, 0.24), (0.0419, -0.18)]:
        ir[secs(delay * (1 + 0.09 * seed_offset))] += gain
    t = axis(n)
    tail = r.standard_normal(n) * np.exp(-t * 6.91 / rt) * np.clip((t - 0.012) / 0.02, 0, 1)
    tail /= np.sqrt(np.sum(tail ** 2))
    ir += tail * 0.55
    return hp(lp(ir, tone_hz, 1), 140, 1)


def room(x, wet, tail=0.0, side=0, length=0.45, rt=0.34):
    ir = room_ir(side, length, rt)
    y = signal.fftconvolve(x, ir)
    y *= wet
    y[:len(x)] += x
    return y[:len(x) + secs(tail)]


def stereo_room(l, r, wet, tail, rt=1.1):
    return np.stack([room(l, wet, tail, 0, rt * 1.2, rt), room(r, wet, tail, 1, rt * 1.2, rt)], 1)


def k_weight(x):
    f0, g, q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    k = np.tan(np.pi * f0 / SR)
    vh = 10 ** (g / 20)
    vb = vh ** 0.4996667741545416
    a0 = 1 + k / q + k * k
    b = np.array([vh + vb * k / q + k * k, 2 * (k * k - vh), vh - vb * k / q + k * k]) / a0
    a = np.array([1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0])
    y = signal.lfilter(b, a, x, axis=0)
    f0, q = 38.13547087602444, 0.5003270373238773
    k = np.tan(np.pi * f0 / SR)
    a0 = 1 + k / q + k * k
    a = np.array([1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0])
    return signal.lfilter([1, -2, 1], a, y, axis=0)


def loudness(x, window=0.1):
    y = k_weight(x)
    p = y ** 2 if y.ndim == 1 else np.sum(y ** 2, 1)
    w = secs(window)
    if len(p) < w:
        p = np.pad(p, (0, w - len(p)))
    c = np.concatenate([[0], np.cumsum(p)])
    best = np.max(c[w:] - c[:-w]) / w
    return -0.691 + 10 * np.log10(best + 1e-20)


def limit(x):
    mag = np.abs(x) if x.ndim == 1 else np.max(np.abs(x), 1)
    need = np.minimum(1.0, CEILING / (mag + 1e-12))
    w = secs(0.004)
    held = ndimage.minimum_filter1d(need, 2 * w + 1)
    gain = ndimage.uniform_filter1d(held, w)
    return x * (gain if x.ndim == 1 else gain[:, None])


def finish(x, target, max_len=None):
    x = x - np.mean(x, 0)
    x = signal.sosfilt(signal.butter(2, 28, "high", fs=SR, output="sos"), x, axis=0)
    mag = np.abs(x) if x.ndim == 1 else np.max(np.abs(x), 1)
    peak = mag.max()
    start = max(np.argmax(mag > peak * 0.004) - secs(0.001), 0)
    end = len(mag) - np.argmax(mag[::-1] > peak * 0.0018)
    x = x[start:end]
    if max_len:
        x = x[:secs(max_len)]
    n = len(x)
    fin = min(secs(0.0012), n)
    fout = min(max(secs(0.012), n // 6), n)
    shape = np.ones(n)
    shape[:fin] *= np.linspace(0, 1, fin)
    shape[-fout:] *= np.cos(np.linspace(0, np.pi / 2, fout)) ** 2
    shape[-1] = 0
    x = x * (shape if x.ndim == 1 else shape[:, None])
    x = x / np.max(np.abs(x))
    gain = 10 ** ((target - loudness(x)) / 20)
    gain = min(gain, CEILING * 10 ** (7 / 20))
    for _ in range(3):
        y = limit(x * gain)
        miss = target - loudness(y)
        if miss < 0.3:
            break
        gain = min(gain * 10 ** (miss / 20), CEILING * 10 ** (7 / 20))
    return y


def write_wav(path, x):
    data = np.clip(np.round(x * 32767), -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1 if x.ndim == 1 else x.shape[1])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def encode(name, x, work, fmt=("-f", "caff", "-d", "LEI16@44100"), ext="caf"):
    wav = work / f"{name}.wav"
    write_wav(wav, x)
    subprocess.run(["afconvert", *fmt, str(wav), str(OUT / f"{name}.{ext}")], check=True)


def card_draw(v):
    x = zeros(0.34)
    add(x, sweep(0.2 * jitter(0.1), 900 * jitter(), 3600 * jitter(), 1.1, 0.55, 1.4), 0, 0.7)
    add(x, grains(0.17, 260, 1500, 6000, lambda p: np.sin(np.pi * p)), 0.005, 0.35)
    add(x, burst(0.05, 900, 4200, 0.006), 0.19 + rng.uniform(-0.01, 0.01), 0.5)
    add(x, wood(330 * jitter(), 0.08, 0.012), 0.19, 0.12)
    return room(lp(x, 7500), 0.22, 0.12)


def card_pick(v):
    x = zeros(0.2)
    add(x, burst(0.04, 1200, 5000, 0.005), 0, 0.5)
    add(x, sweep(0.11, 1100, 2800, 1.2, 0.3), 0.004, 0.55)
    add(x, wood(420, 0.1, 0.016), 0.002, 0.35)
    return room(lp(x, 7000), 0.2, 0.1)


def card_hover(v):
    x = zeros(0.1)
    add(x, sweep(0.08, 1400 * jitter(0.12), 2700 * jitter(0.12), 1.0, 0.35, 1.3), 0, 0.8)
    add(x, burst(0.02, 1800, 4800, 0.003), 0.004, 0.25)
    return room(lp(x, 5500), 0.15, 0.06)


def card_place(v):
    x = zeros(0.26)
    add(x, burst(0.08, 500 * jitter(), 3800 * jitter(), 0.012), 0, 0.95)
    add(x, thump(190 * jitter(), 105 * jitter(), 0.12, 0.028), 0, 0.36)
    add(x, slate(560 * jitter(0.08), 0.1, 0.016), 0.001, 0.3)
    add(x, grains(0.07, 260, 1800, 5000, lambda p: 1 - p), 0.012, 0.18)
    return room(lp(x, 6800), 0.24, 0.14)


def creature(v, big=False):
    x = zeros(1.1 if big else 0.6)
    s = 0.72 if big else 1.0
    add(x, thump(170 * s * jitter(), 62 * s * jitter(), 0.9 if big else 0.4, 0.17 if big else 0.085, 0.035), 0, 1.0)
    add(x, wood(230 * s * jitter(), 0.3, 0.07 if big else 0.048), 0, 0.85)
    add(x, slate(520 * s * jitter(), 0.2, 0.03), 0.002, 0.75)
    add(x, burst(0.14, 320, 3000, 0.024), 0, 0.95)
    dust = 0.55 if big else 0.28
    n = secs(dust)
    add(x, bp(noise(n), 350, 2800) * env(n, 0.03, dust * 0.28), 0.02, 0.16 if big else 0.11)
    add(x, grains(dust, 170, 900, 4200, lambda p: (1 - p) ** 2), 0.03, 0.34 if big else 0.24)
    if big:
        add(x, thump(90, 44, 0.7, 0.2, 0.06), 0.012, 0.55)
        add(x, creak(0.35, 60, 30, [380, 900]), 0.07, 0.12)
        add(x, brass(196, 0.8, 0.22, 0.5), 0.004, 0.07)
    return room(lp(x, 6000), 0.3 if big else 0.24, 0.35 if big else 0.2)


def land_coin(v):
    x = zeros(0.45)
    f = 1450 * jitter(0.06)
    add(x, coin(f, 0.3, 0.06), 0, 0.5)
    add(x, coin(f * 1.07, 0.2, 0.035), 0.055 + rng.uniform(-0.008, 0.008), 0.22)
    add(x, coin(f * 0.96, 0.15, 0.02), 0.096 + rng.uniform(-0.008, 0.008), 0.1)
    add(x, slate(430 * jitter(), 0.15, 0.028), 0, 0.75)
    add(x, thump(180, 110 * jitter(), 0.12, 0.03), 0, 0.55)
    add(x, burst(0.04, 1200, 6000, 0.004), 0, 0.4)
    return room(lp(x, 8500), 0.24, 0.14)


def leather_turn(dur, pitch):
    x = zeros(dur + 0.08)
    add(x, creak(dur, 150 * pitch, 95 * pitch, [620 * pitch, 1350 * pitch, 2300 * pitch]), 0, 0.5)
    add(x, sweep(dur, 500 * pitch, 1500 * pitch, 1.2, 0.4), 0, 0.45)
    add(x, wood(260 * pitch, 0.08, 0.018), dur * 0.82, 0.55)
    add(x, burst(0.03, 700, 3000, 0.005), dur * 0.82, 0.3)
    return x


def tap(v):
    return room(lp(leather_turn(0.13 * jitter(0.1), jitter(0.08)), 6000), 0.2, 0.1)


def untap_all(v):
    x = zeros(0.6)
    for i in range(5):
        add(x, leather_turn(0.09, 0.9 + i * 0.09), i * 0.062 + rng.uniform(0, 0.008), 0.55 + i * 0.09)
    return room(lp(x, 6500), 0.24, 0.16)


def button_down(v):
    x = zeros(0.12)
    add(x, wood(230, 0.1, 0.022), 0, 0.8)
    add(x, burst(0.02, 900, 3500, 0.003), 0, 0.35)
    add(x, coin(1150, 0.05, 0.008), 0.003, 0.12)
    return room(lp(x, 5500), 0.16, 0.07)


def button_up(v):
    x = zeros(0.1)
    add(x, wood(360, 0.08, 0.015), 0, 0.7)
    add(x, burst(0.02, 1500, 4500, 0.0025), 0, 0.3)
    return room(lp(x, 6000), 0.16, 0.07)


def button_primary(v):
    x = zeros(0.6)
    add(x, thump(200, 95, 0.18, 0.04), 0, 0.8)
    add(x, wood(210, 0.15, 0.03), 0, 0.5)
    add(x, burst(0.03, 800, 4000, 0.004), 0, 0.4)
    add(x, brass(392, 0.55, 0.14, 0.9), 0.012, 0.5)
    add(x, brass(587.3, 0.45, 0.09, 0.7), 0.028, 0.22)
    add(x, coin(1900, 0.1, 0.02), 0.002, 0.14)
    return room(lp(x, 7500), 0.22, 0.2)


def panel(opening):
    x = zeros(0.42)
    a, b = (350, 1600) if opening else (1500, 320)
    add(x, sweep(0.22, a, b, 1.3, 0.65 if opening else 0.25), 0, 0.5)
    add(x, creak(0.18, 70 if opening else 100, 110 if opening else 60, [520, 1180]), 0.01, 0.15)
    at = 0.19 if opening else 0.15
    add(x, wood(250 if opening else 185, 0.16, 0.035), at, 0.7)
    add(x, thump(150, 90, 0.1, 0.025), at, 0.35 if opening else 0.6)
    if opening:
        add(x, coin(1300, 0.14, 0.025), at + 0.012, 0.1)
    return room(lp(x, 5800), 0.26, 0.18)


def panel_open(v):
    return panel(True)


def panel_close(v):
    return panel(False)


def shimmer(x, freqs, at, step, decay, gain):
    for i, f in enumerate(freqs):
        add(x, glass(f, decay * 4, decay), at + i * step, gain)


def spell_cast(v):
    x = zeros(0.85)
    add(x, sweep(0.65, 260, 3200, 2.4, 0.8, 2.0), 0, 0.7)
    n = secs(0.65)
    add(x, tone(np.linspace(180, 540, n) ** 1.0) * swell(n, 0.82, 2.4), 0, 0.18)
    add(x, grains(0.6, 90, 2500, 6000, lambda p: p ** 2), 0.02, 0.3)
    add(x, thump(130, 70, 0.2, 0.05), 0.55, 0.5)
    shimmer(x, [1174.7, 1760], 0.53, 0.03, 0.06, 0.12)
    return room(lp(x, 8000), 0.3, 0.3, length=0.7, rt=0.55)


def spell_white(v):
    x = zeros(1.0)
    for i, f in enumerate([523.3, 659.3, 784.0, 1046.5]):
        add(x, glass(f, 0.9, 0.34), i * 0.055, 0.34)
        add(x, brass(f / 2, 0.8, 0.3, 0.35), i * 0.055, 0.1)
    add(x, sweep(0.8, 2500, 5200, 1.5, 0.25), 0, 0.09)
    shimmer(x, [2093, 2637, 3136], 0.28, 0.09, 0.1, 0.06)
    return room(lp(x, 8000), 0.38, 0.25, length=1.0, rt=0.8)


def spell_blue(v):
    x = zeros(1.0)
    n = secs(0.95)
    t = axis(n)
    cut = 700 + 500 * np.sin(2 * np.pi * 2.3 * t) + 600 * t
    add(x, svf_band(noise(n), cut, 6) * swell(n, 0.3, 1.4), 0, 0.09)
    for i in range(24):
        at = rng.uniform(0.0, 0.7) ** 1.2
        f = np.exp(rng.uniform(np.log(320), np.log(1500)))
        m = secs(rng.uniform(0.035, 0.1))
        drop = tone(f * (1 + 0.9 * np.linspace(0, 1, m) ** 2)) * swell(m, 0.15, 1.0)
        add(x, drop, at, 0.3 * rng.uniform(0.3, 1))
    for f in [440, 660, 987.8]:
        add(x, glass(f, 0.9, 0.28) * (0.7 + 0.3 * np.sin(2 * np.pi * 6 * axis(secs(0.9)))), 0.05, 0.14)
    return room(lp(x, 6000), 0.42, 0.25, length=1.1, rt=0.9)


def spell_black(v):
    x = zeros(1.1)
    n = secs(1.05)
    t = axis(n)
    fall = 1 - 0.22 * t / t[-1]
    for f, a in [(73.4, 1.0), (77.8, 0.8), (110.5, 0.5), (146.8, 0.45), (155.6, 0.4), (233, 0.16), (311, 0.1)]:
        add(x, tone(f * fall) * swell(n, 0.35, 1.2), 0, 0.14 * a)
    breath = svf_band(noise(n), 900 * (0.28 ** (t / t[-1])), 3.5) * swell(n, 0.45, 1.5)
    add(x, breath, 0, 0.3)
    add(x, brass(103.8, 0.95, 0.4, 0.9), 0.3, 0.32)
    add(x, brass(207.7, 0.95, 0.34, 1.4), 0.3, 0.3)
    add(x, brass(293.7, 0.85, 0.3, 1.2), 0.32, 0.17)
    add(x, thump(95, 48, 0.4, 0.12), 0.3, 0.4)
    add(x, creak(0.6, 45, 22, [260, 610]), 0.2, 0.1)
    return room(lp(x, 3800), 0.4, 0.3, length=1.2, rt=1.0)


def spell_red(v):
    x = zeros(0.95)
    n = secs(0.9)
    flutter = 1 + 0.7 * lp(noise(n), 18) * 6
    roar = lp(bp(noise(n), 90, 1400), 1400) * env(n, 0.09, 0.28) * np.clip(flutter, 0.2, 2)
    add(x, roar / np.max(np.abs(roar)), 0, 0.6)
    add(x, sweep(0.3, 300, 2600, 1.6, 0.75), 0, 0.3)
    add(x, grains(0.85, 75, 1200, 6500, lambda p: (1 - p) ** 1.3), 0.05, 0.6)
    add(x, thump(150, 55, 0.45, 0.13, 0.05), 0.16, 0.8)
    add(x, brass(220, 0.5, 0.11, 1.2), 0.16, 0.16)
    add(x, brass(311.1, 0.4, 0.08, 1.0), 0.16, 0.1)
    return room(lp(x, 7500), 0.3, 0.3, length=0.9, rt=0.7)


def spell_green(v):
    x = zeros(1.0)
    for i, f in enumerate([196, 246.9, 293.7, 392, 493.9]):
        note = modes(0.6, [(f, 1, 0.17), (f * 3.93, 0.25, 0.04), (f * 9.2, 0.06, 0.012), (f * 2, 0.12, 0.09)])
        add(x, note, i * 0.075, 0.45)
    add(x, grains(0.9, 260, 2200, 6500, lambda p: np.sin(np.pi * min(p * 1.1, 1)) ** 2), 0, 0.2)
    add(x, creak(0.5, 40, 75, [240, 520, 870]), 0.02, 0.2)
    add(x, thump(120, 66, 0.4, 0.12), 0.3, 0.45)
    n = secs(0.9)
    add(x, (tone(np.full(n, 98.0)) + 0.6 * tone(np.full(n, 147.0))) * swell(n, 0.45, 1.5), 0.05, 0.13)
    return room(lp(x, 6500), 0.34, 0.25, length=0.9, rt=0.7)


def spell_resolve(v):
    x = zeros(0.6)
    add(x, thump(160, 80, 0.25, 0.06), 0, 0.6)
    add(x, wood(280, 0.15, 0.03), 0, 0.35)
    for f in [440, 554.4, 659.3]:
        add(x, glass(f, 0.55, 0.16), 0.006, 0.28)
    add(x, sweep(0.35, 3500, 900, 1.3, 0.15), 0, 0.2)
    return room(lp(x, 7000), 0.32, 0.25, length=0.7, rt=0.55)


def spell_counter(v):
    x = zeros(0.75)
    add(x, burst(0.05, 700, 7000, 0.007), 0, 0.9)
    add(x, slate(690, 0.12, 0.022), 0, 0.6)
    add(x, glass(1244.5, 0.2, 0.04), 0.004, 0.25)
    add(x, glass(1318.5, 0.2, 0.035), 0.004, 0.2)
    add(x, sweep(0.5, 3200, 250, 2.2, 0.1, 1.3), 0.02, 0.4)
    add(x, grains(0.5, 110, 800, 5000, lambda p: (1 - p) ** 2), 0.02, 0.45)
    n = secs(0.4)
    add(x, tone(np.linspace(420, 120, n)) * env(n, 0.01, 0.13), 0.02, 0.22)
    add(x, thump(140, 70, 0.15, 0.04), 0, 0.4)
    return room(lp(x, 8000), 0.24, 0.2)


def attack_swing(v):
    x = zeros(0.34)
    p = jitter(0.12)
    add(x, sweep(0.26 * jitter(0.08), 280 * p, 1700 * p, 1.7, 0.68, 1.8), 0, 0.9)
    add(x, sweep(0.22, 120 * p, 420 * p, 1.4, 0.7), 0.02, 0.5)
    add(x, creak(0.1, 120, 180, [700, 1500]), 0, 0.08)
    return room(lp(x, 4500), 0.18, 0.12)


def hit(v, big=False):
    x = zeros(1.0 if big else 0.45)
    s = 0.74 if big else 1.0
    add(x, burst(0.09, 400, 3800, 0.016), 0, 1.1)
    add(x, thump(230 * s * jitter(), 72 * s * jitter(), 0.7 if big else 0.3, 0.14 if big else 0.06, 0.025), 0, 1.0)
    add(x, wood(290 * s * jitter(0.08), 0.2, 0.042), 0.001, 0.85)
    add(x, grains(0.12, 200, 700, 3500, lambda p: 1 - p), 0.006, 0.3)
    if big:
        add(x, burst(0.12, 200, 2500, 0.025), 0.045, 0.5)
        add(x, thump(100, 42, 0.8, 0.22, 0.07), 0.02, 0.75)
        add(x, coin(520, 0.5, 0.1), 0.002, 0.14)
        add(x, grains(0.6, 110, 600, 3500, lambda p: (1 - p) ** 2), 0.05, 0.3)
    return room(lp(x, 6500), 0.3 if big else 0.2, 0.3 if big else 0.14)


def life_gain(v):
    x = zeros(0.9)
    for i, f in enumerate([523.3, 659.3, 784.0]):
        add(x, glass(f, 0.7, 0.2), i * 0.085, 0.4)
        add(x, wood(f / 2, 0.15, 0.04), i * 0.085, 0.14)
    add(x, sweep(0.55, 900, 3600, 1.5, 0.6), 0, 0.08)
    return room(lp(x, 7000), 0.3, 0.25, length=0.7, rt=0.55)


def life_lose(v):
    x = zeros(0.75)
    for i, f in enumerate([311.1, 233.1]):
        add(x, brass(f, 0.55, 0.14, 0.7), i * 0.12, 0.4)
    add(x, thump(140, 62, 0.35, 0.09), 0, 0.75)
    add(x, burst(0.1, 250, 1800, 0.02), 0, 0.35)
    n = secs(0.4)
    add(x, tone(np.linspace(196, 104, n)) * env(n, 0.02, 0.15), 0.1, 0.2)
    return room(lp(x, 4500), 0.3, 0.25)


def creature_die(v):
    x = zeros(1.0)
    add(x, burst(0.08, 400, 4000, 0.014), 0, 0.7)
    add(x, creak(0.18, 110, 40, [430, 960]), 0, 0.2)
    add(x, thump(130, 55, 0.3, 0.08), 0.04, 0.7)
    for i in range(34):
        at = 0.03 + 0.72 * rng.uniform() ** 1.9
        f = np.exp(rng.uniform(np.log(220), np.log(1500)))
        piece = slate(f, 0.09, 0.012) if i % 2 else wood(f * 0.7, 0.1, 0.014)
        add(x, piece, at, 0.42 * (1 - at) ** 1.6 * rng.uniform(0.3, 1))
    n = secs(0.8)
    add(x, bp(noise(n), 300, 2400) * env(n, 0.08, 0.22), 0.05, 0.07)
    return room(lp(x, 6000), 0.28, 0.22)


def your_turn(v):
    x = zeros(1.75)
    for i, (f, d) in enumerate([(392.0, 0.42), (493.9, 0.45), (587.3, 0.62)]):
        at = i * 0.19
        g = [0.72, 0.8, 1.0][i]
        add(x, brass(f, 1.7 - at, d, 0.85), at, 0.55 * g)
        add(x, glass(f * 2, 0.6, 0.14), at + 0.004, 0.08 * g)
        add(x, burst(0.02, 1500, 4500, 0.003), at, 0.07 * g)
    add(x, brass(196, 1.3, 0.55, 0.3), 0.38, 0.18)
    return room(lp(x, 7500), 0.24, 0.2, length=0.8, rt=0.65)


def opponent_turn(v):
    x = zeros(0.8)
    add(x, brass(293.7, 0.75, 0.2, 0.35), 0, 0.6)
    add(x, brass(220, 0.6, 0.2, 0.3), 0.14, 0.5)
    add(x, wood(147, 0.2, 0.05), 0, 0.3)
    return room(lp(x, 3200), 0.34, 0.25, length=0.7, rt=0.55)


def match_found(v):
    x = zeros(1.6)
    add(x, thump(130, 68, 0.3, 0.09), 0, 0.8)
    add(x, thump(130, 68, 0.3, 0.09), 0.17, 0.95)
    for at, f in [(0.0, 293.7), (0.17, 293.7), (0.36, 440.0)]:
        add(x, brass(f, 1.2, 0.34 if at > 0.3 else 0.09, 1.0), at, 0.45)
    add(x, brass(587.3, 1.1, 0.3, 0.8), 0.37, 0.25)
    shimmer(x, [1174.7, 1480, 1760], 0.4, 0.05, 0.14, 0.08)
    return room(lp(x, 7500), 0.3, 0.3, length=0.9, rt=0.7)


def fanfare(notes, dur):
    l, r = zeros(dur), zeros(dur)
    for at, f, decay, gain, pan, kind in notes:
        if kind == "bell":
            s = brass(f, dur - at, decay, 0.8)
        elif kind == "glass":
            s = glass(f, min(dur - at, decay * 5), decay)
        elif kind == "drum":
            s = thump(f * 2, f, 0.6, decay) + 0.25 * np.pad(burst(0.08, 250, 1800, 0.015), (0, secs(0.52)))
        else:
            n = secs(min(decay, dur - at))
            s = sum(a * tone(np.full(n, f * m)) for m, a in [(1, 1), (1.003, 0.7), (2.001, 0.3), (3.0, 0.1)])
            s *= swell(n, 0.3, 1.3)
        a = (pan + 1) * np.pi / 4
        add(l, s, at, gain * np.cos(a))
        add(r, s, at + abs(pan) * 0.0006, gain * np.sin(a))
    return l, r


def victory(v):
    notes = []
    for at, f, pan in [(0.0, 392.0, -0.3), (0.16, 523.3, 0.0), (0.32, 659.3, 0.3), (0.56, 784.0, 0.0),
                       (0.98, 659.3, -0.3), (1.18, 784.0, 0.2)]:
        notes.append((at, f, 0.3, 0.4, pan, "bell"))
    for f, pan in [(523.3, -0.5), (659.3, 0.5), (784.0, -0.15), (1046.5, 0.15)]:
        notes.append((1.62, f, 0.9, 0.3, pan, "bell"))
    for f, pan in [(130.8, 0.0), (196.0, -0.4), (261.6, 0.4), (329.6, 0.0)]:
        notes.append((1.62, f, 2.7, 0.085, pan, "pad"))
    for at, g in [(0.0, 0.5), (0.56, 0.55), (1.62, 0.8)]:
        notes.append((at, 65.4, 0.17, g, 0.0, "drum"))
    for i, f in enumerate([1568, 2093, 2637, 2093, 3136, 2637]):
        notes.append((1.8 + i * 0.17, f, 0.22, 0.06, (-1) ** i * 0.7, "glass"))
    l, r = fanfare(notes, 4.4)
    return stereo_room(lp(l, 7500), lp(r, 7500), 0.28, 0.35)


def defeat(v):
    notes = []
    for at, f, pan in [(0.0, 293.7, -0.25), (0.45, 261.6, 0.25), (0.9, 233.1, -0.1)]:
        notes.append((at, f, 0.5, 0.4, pan, "bell"))
        notes.append((at, f * 2, 0.35, 0.22, -pan, "bell"))
    notes.append((1.45, 587.3, 0.6, 0.2, 0.25, "bell"))
    notes.append((1.45, 146.8, 0.9, 0.55, 0.0, "bell"))
    notes.append((1.45, 174.6, 0.7, 0.22, 0.3, "bell"))
    for f, pan in [(73.4, 0.0), (110.0, -0.4), (87.3, 0.4)]:
        notes.append((0.9, f, 2.4, 0.07, pan, "pad"))
        notes.append((0.9, f * 4, 2.4, 0.04, -pan, "pad"))
    notes.append((0.0, 55.0, 0.2, 0.22, 0.0, "drum"))
    notes.append((1.45, 49.0, 0.3, 0.3, 0.0, "drum"))
    notes.append((1.45, 293.7, 0.7, 0.2, -0.3, "bell"))
    l, r = fanfare(notes, 3.4)
    return stereo_room(lp(l, 3800), lp(r, 3800), 0.34, 0.3)


def chat_pop(v):
    x = zeros(0.16)
    n = secs(0.09)
    add(x, tone(380 + 420 * np.linspace(0, 1, n) ** 0.6) * env(n, 0.003, 0.022), 0, 0.8)
    add(x, wood(520, 0.08, 0.012), 0, 0.25)
    return room(x, 0.18, 0.08)


def error_soft(v):
    x = zeros(0.36)
    for at in (0.0, 0.12):
        add(x, wood(262, 0.18, 0.042), at, 0.8)
        add(x, modes(0.18, [(349, 1, 0.05), (370, 0.8, 0.05)], 0.004), at, 0.3)
    return room(lp(x, 2600), 0.2, 0.12)


def timer_tick(v):
    x = zeros(0.09)
    add(x, burst(0.012, 1800, 5000, 0.0015, 0.0003), 0, 0.5)
    add(x, wood(780, 0.07, 0.01), 0, 0.7)
    add(x, coin(2600, 0.04, 0.006), 0.001, 0.14)
    return room(lp(x, 6500), 0.18, 0.06)


def shuffle(v):
    x = zeros(1.1)
    at = 0.0
    while at < 0.62:
        p = at / 0.62
        add(x, burst(0.025, 900 * jitter(0.3), 4800 * jitter(0.2), 0.004), at, (0.3 + 0.35 * np.sin(np.pi * p)) * jitter(0.3))
        add(x, wood(400 * jitter(0.2), 0.03, 0.006), at, 0.07)
        at += rng.uniform(0.014, 0.03) * (1.3 - 0.6 * np.sin(np.pi * p))
    add(x, sweep(0.22, 2600, 900, 1.0, 0.4), 0.64, 0.25)
    for at, g in [(0.86, 0.7), (0.95, 0.45)]:
        add(x, burst(0.06, 500, 3000, 0.01), at, g)
        add(x, thump(170, 110, 0.08, 0.022), at, g * 0.6)
    return room(lp(x, 7000), 0.22, 0.14)


def toy_bell(v):
    x = zeros(1.5)
    add(x, brass(880, 1.4, 0.38, 0.8), 0, 0.7)
    add(x, brass(880 * 1.006, 0.8, 0.16, 0.4), 0.11, 0.25)
    add(x, burst(0.015, 2000, 6000, 0.002), 0, 0.18)
    add(x, burst(0.015, 2000, 6000, 0.002), 0.11, 0.09)
    return room(lp(x, 8500), 0.24, 0.2, length=0.7, rt=0.55)


def toy_candle(v):
    n = secs(0.6)
    flutter = np.clip(0.6 + lp(noise(n), 22) * 9, 0.05, 1.8)
    x = bp(noise(n), 130, 900) * swell(n, 0.18, 1.3) * flutter
    x /= np.max(np.abs(x))
    add(x, sweep(0.18, 600, 2000, 1.0, 0.3), 0, 0.3)
    add(x, grains(0.45, 30, 2200, 5000), 0.08, 0.25)
    return room(lp(x, 5000), 0.22, 0.15)


def toy_sprout(v):
    x = zeros(0.7)
    n = secs(0.5)
    t = axis(n)
    f = 260 * (1 + 0.2 * np.exp(-t / 0.18) * np.sin(2 * np.pi * 11 * t))
    boing = (tone(f) + 0.3 * tone(f * 2.02)) * env(n, 0.004, 0.13)
    add(x, boing, 0, 0.6)
    add(x, grains(0.5, 220, 2000, 6000, lambda p: (1 - p) ** 1.4), 0, 0.35)
    add(x, wood(330, 0.1, 0.02), 0, 0.3)
    return room(lp(x, 6500), 0.22, 0.14)


def toy_hourglass(v):
    x = zeros(1.25)
    add(x, wood(300, 0.12, 0.025), 0, 0.55)
    add(x, glass(1760, 0.5, 0.11), 0.004, 0.3)
    n = secs(1.05)
    sand = bp(noise(n), 2200, 6500) * swell(n, 0.2, 1.2)
    add(x, sand / np.max(np.abs(sand)), 0.07, 0.12)
    add(x, grains(1.0, 420, 2500, 7000, lambda p: np.sin(np.pi * min(p * 0.85 + 0.1, 1))), 0.08, 0.28)
    return room(lp(x, 7500), 0.22, 0.14)


def toy_coins(v):
    x = zeros(0.85)
    for i, at in enumerate([0.0, 0.065, 0.12, 0.2, 0.27, 0.37, 0.5]):
        f = 1750 * jitter(0.2)
        add(x, coin(f, 0.25, 0.05), at, 0.55 * (1 - at))
        add(x, burst(0.02, 1500, 6000, 0.003), at, 0.14)
        add(x, slate(600 * jitter(0.15), 0.07, 0.012), at, 0.22 if i in (0, 3) else 0.08)
    return room(lp(x, 8500), 0.24, 0.16)


def toy_beetle(v):
    x = zeros(1.2)
    at = 0.0
    gap = 0.034
    while at < 0.55:
        add(x, coin(1500 * jitter(0.05), 0.03, 0.005), at, 0.3)
        add(x, wood(620 * jitter(0.06), 0.035, 0.008), at, 0.45)
        at += gap
        gap *= 1.07
    n = secs(0.4)
    t = axis(n)
    chirr = tone(np.linspace(150, 100, n)) + 0.5 * tone(np.linspace(302, 198, n))
    chirr *= (0.55 + 0.45 * np.sin(2 * np.pi * 27 * t)) * swell(n, 0.45, 1.4)
    add(x, chirr, 0.6, 0.35)
    add(x, sweep(0.4, 500, 1100, 3.0, 0.5), 0.6, 0.2)
    add(x, brass(1318.5, 0.25, 0.05, 0.4), 1.01, 0.16)
    return room(lp(x, 6000), 0.22, 0.14)


SOUNDS = [
    ("card-draw", card_draw, 3, -22),
    ("card-pick", card_pick, 1, -23),
    ("card-hover", card_hover, 3, -34),
    ("card-place", card_place, 3, -20),
    ("creature-land", creature, 3, -17),
    ("creature-land-big", lambda v: creature(v, True), 1, -14),
    ("land-coin", land_coin, 3, -19),
    ("tap", tap, 3, -23),
    ("untap-all", untap_all, 1, -21),
    ("button-down", button_down, 1, -24),
    ("button-up", button_up, 1, -27),
    ("button-primary", button_primary, 1, -18),
    ("panel-open", panel_open, 1, -22),
    ("panel-close", panel_close, 1, -22),
    ("spell-cast", spell_cast, 1, -18),
    ("spell-white", spell_white, 1, -17),
    ("spell-blue", spell_blue, 1, -17),
    ("spell-black", spell_black, 1, -17),
    ("spell-red", spell_red, 1, -17),
    ("spell-green", spell_green, 1, -17),
    ("spell-resolve", spell_resolve, 1, -19),
    ("spell-counter", spell_counter, 1, -18),
    ("attack-swing", attack_swing, 3, -21),
    ("hit", hit, 3, -16),
    ("hit-big", lambda v: hit(v, True), 1, -13),
    ("life-gain", life_gain, 1, -19),
    ("life-lose", life_lose, 1, -18),
    ("creature-die", creature_die, 1, -18),
    ("your-turn", your_turn, 1, -16),
    ("opponent-turn", opponent_turn, 1, -23),
    ("match-found", match_found, 1, -15),
    ("victory", victory, 1, -15),
    ("defeat", defeat, 1, -17),
    ("chat-pop", chat_pop, 1, -24),
    ("error-soft", error_soft, 1, -23),
    ("timer-tick", timer_tick, 1, -26),
    ("shuffle", shuffle, 1, -21),
    ("toy-bell", toy_bell, 1, -19),
    ("toy-candle", toy_candle, 1, -24),
    ("toy-sprout", toy_sprout, 1, -22),
    ("toy-hourglass", toy_hourglass, 1, -24),
    ("toy-coins", toy_coins, 1, -20),
    ("toy-beetle", toy_beetle, 1, -23),
]


def loop_noise(n, lo, hi, tilt):
    f = np.fft.rfftfreq(n, 1 / SR)
    spec = np.fft.rfft(noise(n))
    shape = np.zeros_like(f)
    band = f > 0
    shape[band] = (f[band] / lo) ** 4 / (1 + (f[band] / lo) ** 4) / (1 + (f[band] / hi) ** 4) * f[band] ** -tilt
    x = np.fft.irfft(spec * shape, n)
    return x / np.sqrt(np.mean(x ** 2))


def add_wrapped(dst, src, i, gain):
    idx = (np.arange(len(src)) + i) % len(dst)
    np.add.at(dst, idx, src * gain)


def circular_room(x, side, wet):
    ir = room_ir(side, 0.9, 0.7, 2600)
    wet_part = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir, len(x)), len(x))
    return x + wet_part * wet


def ambience():
    reseed("amb-table")
    n = secs(60)
    t = axis(n)
    chans = []
    base_tone = loop_noise(n, 45, 420, 0.5)
    base_fire = loop_noise(n, 90, 900, 0.35)
    for side in range(2):
        room_tone = 0.75 * base_tone + 0.66 * loop_noise(n, 45, 420, 0.5)
        breathe = 1 + 0.12 * np.sin(2 * np.pi * 3 * t / 60 + side)
        fire = 0.7 * base_fire + 0.7 * loop_noise(n, 90, 900, 0.35)
        lick = loop_noise(n, 0.3, 4.0, 0.3)
        fire *= np.clip(1 + 0.35 * lick, 0.3, 1.9)
        chans.append(room_tone * breathe * 0.0042 + fire * 0.0026 * (1.2 if side == 0 else 0.8))
    mix = np.stack(chans, 1)

    cr = [zeros(60), zeros(60)]
    at = 0.3
    while at < 60:
        cluster = int(rng.integers(1, 5))
        pan = rng.uniform(-0.75, -0.2)
        loud = rng.uniform(0.25, 1.0) ** 2
        offset = 0.0
        for _ in range(cluster):
            f = np.exp(rng.uniform(np.log(900), np.log(4200)))
            l = rng.uniform(0.0015, 0.006)
            g = burst(l * 5, f * 0.7, f * 1.5, l, 0.0003)
            a = (pan + 1) * np.pi / 4
            for side, amp in enumerate((np.cos(a), np.sin(a))):
                add_wrapped(cr[side], g, secs(at + offset), 0.03 * loud * amp * rng.uniform(0.85, 1.15))
            offset += rng.uniform(0.008, 0.07)
        if rng.uniform() < 0.07:
            pop = thump(420, 190, 0.08, 0.012) * 0.6 + np.pad(burst(0.03, 600, 2500, 0.005), (0, secs(0.05)))
            add_wrapped(cr[0], pop, secs(at), 0.022)
            add_wrapped(cr[1], pop, secs(at), 0.011)
        at += rng.exponential(0.42)

    for i in range(60):
        f = 1180 if i % 2 == 0 else 940
        tick = modes(0.08, [(f, 1, 0.008), (f * 2.4, 0.4, 0.004), (f * 0.37, 0.5, 0.014)])
        tick = lp(tick, 2600)
        add_wrapped(cr[1], tick, secs(i + 0.5), 0.013)
        add_wrapped(cr[0], tick, secs(i + 0.5) + 26, 0.0065)

    for side in range(2):
        mix[:, side] += circular_room(cr[side], side, 0.55)
    f = np.fft.rfftfreq(n, 1 / SR)
    high = (f / 30) ** 4 / (1 + (f / 30) ** 4)
    mix = np.fft.irfft(np.fft.rfft(mix, axis=0) * high[:, None], n, axis=0)
    gain = 10 ** ((-42 - integrated(mix)) / 20)
    return limit(mix * gain)


def integrated(x):
    y = k_weight(x)
    p = np.sum(y ** 2, 1) if y.ndim == 2 else y ** 2
    w, hop = secs(0.4), secs(0.1)
    blocks = np.array([p[i:i + w].mean() for i in range(0, len(p) - w + 1, hop)])
    lk = -0.691 + 10 * np.log10(blocks + 1e-20)
    gated = blocks[lk > -70]
    rel = -0.691 + 10 * np.log10(gated.mean()) - 10
    return -0.691 + 10 * np.log10(blocks[lk > max(rel, -70)].mean())


BODY = {"spell-red": 1.5, "spell-black": 3, "hit-big": 1.5, "creature-land-big": 1.2, "defeat": 2.5, "life-lose": 5}


def add_body(x, gain):
    return x + gain * bp(x.T, 300, 2000, 1).T


def main(only):
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        for name, make, variants, target in SOUNDS:
            if only and name not in only:
                continue
            for v in range(1, variants + 1):
                full = f"sfx-{name}-{v}" if variants > 1 else f"sfx-{name}"
                reseed(full)
                max_len = 1.95 if name == "your-turn" else 1.2 if name.startswith("spell-") else None
                x = finish(add_body(make(v), BODY.get(name, 0)), target, max_len)
                encode(full, x, work)
                if name == "your-turn":
                    encode("sfx-your-turn-notify", x, work)
        if not only or "amb-table" in only:
            encode("amb-table", ambience(), work,
                   ("-f", "m4af", "-d", "aac@44100", "-b", "112000", "-s", "0", "-q", "127"), "m4a")


if __name__ == "__main__":
    main(set(sys.argv[1:]))
