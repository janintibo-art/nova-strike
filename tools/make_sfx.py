"""Génère les bruitages de Nova Strike (WAV 16 bits mono) sans aucun fichier externe.

Utilisation : python tools/make_sfx.py
"""
import os
import wave

import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sfx")
rng = np.random.default_rng(7)


def save(name, sig):
    sig = np.clip(sig / (np.max(np.abs(sig)) + 1e-9) * 0.9, -1, 1)
    data = (sig * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data.tobytes())


def t(dur):
    return np.linspace(0, dur, int(RATE * dur), endpoint=False)


def env(x, attack=0.005, power=2.0):
    n = len(x)
    a = np.minimum(1, np.arange(n) / max(1, attack * RATE))
    d = (1 - np.arange(n) / n) ** power
    return a * d


def laser():
    x = t(0.16)
    f = 1800 * np.exp(-x * 18) + 300
    ph = np.cumsum(f) / RATE * 2 * np.pi
    return np.sign(np.sin(ph)) * 0.5 * env(x, power=1.5) + np.sin(ph) * 0.5 * env(x)


def missile():
    x = t(0.35)
    noise = rng.normal(0, 1, len(x))
    f = 200 + 600 * x
    return (noise * 0.6 + np.sin(np.cumsum(f) / RATE * 2 * np.pi)) * env(x, 0.02, 1.2)


def explosion(dur=0.9, low=True):
    x = t(dur)
    noise = rng.normal(0, 1, len(x))
    k = np.ones(12 if low else 4) / (12 if low else 4)
    noise = np.convolve(noise, k, mode="same")
    rumble = np.sin(2 * np.pi * (60 + 40 * np.exp(-x * 6)) * x)
    return (noise + rumble * 0.6) * env(x, 0.002, 2.5)


def powerup():
    x = t(0.5)
    f = 400 * 2 ** (np.floor(x * 12) / 4)
    ph = np.cumsum(f) / RATE * 2 * np.pi
    return (np.sin(ph) + 0.3 * np.sin(ph * 2)) * env(x, 0.01, 1.0)


def beam():
    x = t(2.6)
    base = np.sin(2 * np.pi * 55 * x) + 0.6 * np.sin(2 * np.pi * 110.5 * x) + 0.4 * np.sin(2 * np.pi * 221 * x)
    noise = np.convolve(rng.normal(0, 1, len(x)), np.ones(6) / 6, mode="same")
    swell = np.minimum(1, x * 6) * np.minimum(1, (2.6 - x) * 3)
    return (base + noise * 0.5) * swell


def hit():
    x = t(0.25)
    f = 220 * np.exp(-x * 8) + 60
    return (np.sign(np.sin(np.cumsum(f) / RATE * 2 * np.pi)) + rng.normal(0, 0.5, len(x))) * env(x, 0.002, 2)


def enemy_shot():
    x = t(0.12)
    f = 900 - 3000 * x
    return np.sin(np.cumsum(f) / RATE * 2 * np.pi) * env(x, 0.002, 1.2)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    save("laser", laser())
    save("missile", missile())
    save("explosion", explosion())
    save("explosion_big", explosion(2.0))
    save("powerup", powerup())
    save("beam", beam())
    save("hit", hit())
    save("enemy_shot", enemy_shot())
    print("ok")
