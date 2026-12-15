"""Petite boîte à outils de synthèse sonore pour Nova Strike (numpy + scipy).

Utilisée par make_sfx.py et make_music.py. Tout est calculé en float64 entre -1 et 1.
"""
import os
import wave

import numpy as np
from scipy.signal import lfilter

RATE = 44100
rng = np.random.default_rng(11)


# ------------------------------------------------------------------ bases
def t_axis(dur):
    return np.arange(int(dur * RATE)) / RATE


def midi(n):
    return 440.0 * 2 ** ((np.asarray(n, dtype=float) - 69) / 12)


def phase(freq, n=None):
    """Phase cumulée pour une fréquence constante ou variable (tableau)."""
    f = np.broadcast_to(np.asarray(freq, dtype=float), (n,)) if n is not None else np.asarray(freq, dtype=float)
    return np.cumsum(f) / RATE


def osc(kind, freq, n, pw=0.5):
    ph = phase(freq, n) % 1.0
    if kind == "sine":
        return np.sin(2 * np.pi * ph)
    if kind == "saw":
        return 2 * ph - 1
    if kind == "square":
        return np.where(ph < pw, 1.0, -1.0)
    if kind == "tri":
        return 4 * np.abs(ph - 0.5) - 1
    raise ValueError(kind)


def supersaw(freq, n, voices=7, detune=0.012, stereo=False):
    """Nappe de dents de scie désaccordées, mono ou (gauche, droite)."""
    left = np.zeros(n)
    right = np.zeros(n)
    for v in range(voices):
        d = (v - (voices - 1) / 2) / ((voices - 1) / 2 or 1) * detune
        start = rng.random()
        s = 2 * ((phase(np.asarray(freq) * (1 + d), n) + start) % 1.0) - 1
        pan = 0.5 + 0.45 * (v / (voices - 1) * 2 - 1) if voices > 1 else 0.5
        left += s * (1 - pan)
        right += s * pan
    if stereo:
        return left / voices * 2, right / voices * 2
    return (left + right) / voices


def noise(n):
    return rng.uniform(-1, 1, n)


def env_adsr(n, a=0.005, d=0.1, s=0.7, r=0.1):
    e = np.full(n, s, dtype=float)
    a_n = max(1, int(a * RATE))
    d_n = int(d * RATE)
    r_n = min(n, int(r * RATE))
    e[:a_n] = np.linspace(0, 1, a_n)[: n]
    seg = e[a_n:a_n + d_n]
    e[a_n:a_n + d_n] = np.linspace(1, s, len(seg))
    if r_n > 0:
        e[-r_n:] *= np.linspace(1, 0, r_n)
    return e


def env_exp(n, decay, attack=0.002):
    t = np.arange(n) / RATE
    e = np.exp(-t * decay)
    a_n = max(1, int(attack * RATE))
    e[:a_n] *= np.linspace(0, 1, a_n)
    return e


# ------------------------------------------------------------------ filtres
def _biquad(kind, f0, q):
    f0 = np.clip(f0, 20, RATE * 0.45)
    w0 = 2 * np.pi * f0 / RATE
    alpha = np.sin(w0) / (2 * q)
    cs = np.cos(w0)
    if kind == "lp":
        b = [(1 - cs) / 2, 1 - cs, (1 - cs) / 2]
    elif kind == "hp":
        b = [(1 + cs) / 2, -(1 + cs), (1 + cs) / 2]
    elif kind == "bp":
        b = [alpha, 0, -alpha]
    else:
        raise ValueError(kind)
    a = [1 + alpha, -2 * cs, 1 - alpha]
    return np.array(b) / a[0], np.array(a) / a[0]


def filt(x, kind, cutoff, q=0.707, block=256):
    """Filtre RBJ ; cutoff peut être un nombre ou une courbe (tableau) pour un balayage."""
    if np.isscalar(cutoff):
        b, a = _biquad(kind, cutoff, q)
        return lfilter(b, a, x)
    out = np.zeros_like(x)
    zi = np.zeros(2)
    for i in range(0, len(x), block):
        b, a = _biquad(kind, float(cutoff[min(i, len(cutoff) - 1)]), q)
        out[i:i + block], zi = lfilter(b, a, x[i:i + block], zi=zi)
    return out


def drive(x, amount=2.0):
    return np.tanh(x * amount) / np.tanh(amount)


def bitcrush(x, bits=6):
    step = 2 ** bits
    return np.round(x * step) / step


# ------------------------------------------------------------------ espace
def _comb(x, d, g):
    """y[n] = x[n-d] + g*y[n-d], calculé par blocs de d échantillons."""
    y = np.zeros(len(x))
    for i in range(d, len(x), d):
        j = min(i + d, len(x))
        y[i:j] = x[i - d:j - d] + g * y[i - d:j - d]
    return y


def _allpass(x, d, g):
    """y[n] = -g*x[n] + x[n-d] + g*y[n-d]."""
    y = -g * x
    for i in range(d, len(x), d):
        j = min(i + d, len(x))
        y[i:j] += x[i - d:j - d] + g * y[i - d:j - d]
    return y


def reverb(x, wet=0.25, size=1.0, damp=3500):
    """Réverbération de Schroeder : 4 peignes en parallèle puis 2 passe-tout."""
    out = np.zeros(len(x))
    for dly, g in ((1557, 0.84), (1617, 0.83), (1491, 0.82), (1422, 0.81)):
        out += _comb(x, int(dly * size), g)
    out = filt(out / 4, "lp", damp)
    for dly, g in ((225, 0.5), (556, 0.5)):
        out = _allpass(out, int(dly * size), g)
    return x * (1 - wet) + out * wet


def delay(x, seconds, feedback=0.35, mix=0.3):
    return x + _comb(x, int(seconds * RATE), feedback) * mix


def add_at(buf, start_s, sig):
    start = int(start_s * RATE)
    if start >= len(buf):
        return
    end = min(len(buf), start + len(sig))
    buf[start:end] += sig[: end - start]


# ------------------------------------------------------------------ fichiers
def normalize(x, peak=0.9):
    m = np.max(np.abs(x))
    return x if m < 1e-9 else x / m * peak


def save_wav(path, left, right=None, peak=0.9):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if right is None:
        data = normalize(left, peak)
        frames = (data * 32767).astype(np.int16)
        ch = 1
    else:
        m = max(np.max(np.abs(left)), np.max(np.abs(right)), 1e-9)
        stereo = np.stack([left / m * peak, right / m * peak], axis=1)
        frames = (stereo * 32767).astype(np.int16)
        ch = 2
    with wave.open(path, "wb") as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(frames.tobytes())


def lofi(x, rate=11025, bits=8):
    """Son « rétro » : échantillonnage réduit (comme un Amiga) et quantification 8 bits."""
    step = max(1, int(round(RATE / rate)))
    held = np.repeat(x[::step], step)[: len(x)]
    q = 2 ** (bits - 1)
    return np.round(np.clip(held, -1, 1) * q) / q


def pulse(freq, n, duty):
    """Onde carrée à largeur variable (duty peut être un tableau : modulation PWM)."""
    ph = phase(freq, n) % 1.0
    return np.where(ph < duty, 1.0, -1.0)
