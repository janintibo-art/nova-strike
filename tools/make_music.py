"""Compose les musiques de Nova Strike (boucles synthwave) sans fichier externe.

Utilisation : python tools/make_music.py
Produit assets/music/combat.wav et assets/music/boss.wav (mono, 22 050 Hz).
"""
import os
import wave

import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "music")
rng = np.random.default_rng(3)


def note(n):
    """Fréquence d'une note MIDI."""
    return 440.0 * 2 ** ((n - 69) / 12)


def saw(f, t):
    return 2 * ((t * f) % 1.0) - 1


def square(f, t, duty=0.5):
    return np.where((t * f) % 1.0 < duty, 1.0, -1.0)


def adsr(n, a, d, s, r):
    e = np.full(n, s)
    a_n, d_n, r_n = int(a * RATE), int(d * RATE), int(r * RATE)
    a_n = max(a_n, 1)
    e[:a_n] = np.linspace(0, 1, a_n)
    e[a_n:a_n + d_n] = np.linspace(1, s, len(e[a_n:a_n + d_n]))
    if r_n > 0:
        e[-r_n:] *= np.linspace(1, 0, r_n)
    return e


def lowpass(x, k):
    return np.convolve(x, np.ones(k) / k, mode="same")


def add(buf, start, sig):
    end = min(len(buf), start + len(sig))
    buf[start:end] += sig[: end - start]


def compose(bpm, chords, bars, lead_notes, intensity):
    beat = 60.0 / bpm
    step = beat / 4
    total = int(bars * 4 * beat * RATE)
    music = np.zeros(total)

    for bar in range(bars):
        root = chords[bar % len(chords)]
        bar_start = bar * 4 * beat
        # Basse en doubles croches, octave alternée.
        for i in range(16):
            n = root - 24 + (12 if i % 4 == 2 else 0)
            dur = step * 0.9
            t = np.arange(int(dur * RATE)) / RATE
            sig = lowpass(saw(note(n), t) + 0.5 * square(note(n) * 0.5, t), 6) * adsr(len(t), 0.003, 0.08, 0.5, 0.02)
            add(music, int((bar_start + i * step) * RATE), sig * 0.32)
        # Nappe d'accord mineur.
        dur = 4 * beat
        t = np.arange(int(dur * RATE)) / RATE
        pad = sum(saw(note(root + iv) * (1 + d), t) for iv in (0, 3, 7, 12) for d in (-0.003, 0.003))
        pad = lowpass(pad, 18) * adsr(len(t), 0.4, 0.5, 0.8, 0.4)
        add(music, int(bar_start * RATE), pad * 0.05)
        # Arpège.
        arp = [0, 7, 12, 15, 12, 7, 3, 7]
        for i in range(16):
            n = root + 12 + arp[i % len(arp)]
            t = np.arange(int(step * 0.8 * RATE)) / RATE
            sig = square(note(n), t, 0.3) * adsr(len(t), 0.002, 0.05, 0.3, 0.03)
            add(music, int((bar_start + i * step) * RATE), lowpass(sig, 3) * 0.07 * intensity)
        # Batterie.
        for b in range(4):
            kt = np.arange(int(0.25 * RATE)) / RATE
            kick = np.sin(2 * np.pi * (50 + 110 * np.exp(-kt * 30)) * kt) * np.exp(-kt * 12)
            add(music, int((bar_start + b * beat) * RATE), kick * 0.75)
            if b % 2 == 1:
                st = np.arange(int(0.2 * RATE)) / RATE
                snare = (rng.normal(0, 1, len(st)) * 0.7 + np.sin(2 * np.pi * 190 * st) * 0.5) * np.exp(-st * 18)
                add(music, int((bar_start + b * beat) * RATE), snare * 0.35)
            for h in range(2 if intensity < 1.2 else 4):
                ht = np.arange(int(0.05 * RATE)) / RATE
                hat = np.diff(rng.normal(0, 1, len(ht) + 1)) * np.exp(-ht * 60)
                add(music, int((bar_start + b * beat + h * beat / (2 if intensity < 1.2 else 4)) * RATE), hat * 0.12)
    # Mélodie principale.
    t_cursor = 0.0
    for n, length in lead_notes:
        dur = length * beat
        if n is not None:
            t = np.arange(int(dur * RATE)) / RATE
            vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(1, t * 3)
            sig = (saw(note(n) * vib, t) * 0.6 + square(note(n + 12) * vib, t, 0.25) * 0.2)
            sig = lowpass(sig, 4) * adsr(len(t), 0.01, 0.1, 0.7, 0.08)
            add(music, int(t_cursor * RATE), sig * 0.13)
        t_cursor += dur
    # Écho léger.
    d = int(beat * 0.75 * RATE)
    echo = np.zeros_like(music)
    echo[d:] = music[:-d] * 0.25
    music = music + echo
    return music


def save(name, sig):
    sig = np.tanh(sig * 1.2)
    sig = sig / (np.max(np.abs(sig)) + 1e-9) * 0.85
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((sig * 32767).astype(np.int16).tobytes())


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    # La mineur, Fa, Do, Sol : 8 mesures à 128 BPM.
    A, F, C, G, E, D = 57, 53, 48, 55, 52, 50
    lead = [
        (69, 1.5), (72, 0.5), (76, 1), (74, 1),
        (72, 1.5), (71, 0.5), (69, 2),
        (67, 1), (69, 1), (72, 1.5), (74, 0.5),
        (71, 3), (None, 1),
        (69, 1.5), (72, 0.5), (76, 1), (79, 1),
        (77, 1.5), (76, 0.5), (72, 2),
        (74, 1), (76, 1), (72, 1), (71, 1),
        (69, 3), (None, 1),
    ]
    save("combat", compose(128, [A, F, C, G], 8, lead, 1.0))
    # Boss : plus rapide et plus sombre (Ré mineur, Si bémol, Mi).
    boss_lead = [
        (62, 0.5), (65, 0.5), (69, 1), (68, 1), (65, 1),
        (62, 0.5), (65, 0.5), (70, 1), (69, 2),
        (62, 0.5), (65, 0.5), (69, 1), (74, 1), (72, 1),
        (70, 1), (69, 1), (68, 2),
    ]
    save("boss", compose(150, [D, 46, D, E], 8, boss_lead * 2, 1.4))
    print("ok")
