"""Compose les musiques de Nova Strike (WAV stéréo 44,1 kHz, boucles sans coupure).

Utilisation : python tools/make_music.py
Produit assets/music/titre.wav, combat.wav et boss.wav.

Chaque morceau est un petit séquenceur : batterie, basse, nappe, arpège et mélodie,
avec compression « qui pompe » sur la grosse caisse, échos stéréo et réverbération.
Pour une boucle parfaite, le morceau est joué deux fois et on garde le second passage :
la réverbération de la fin retombe ainsi naturellement sur le début.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from audio_dsp import (RATE, add_at, delay, drive, env_adsr, env_exp, filt, midi,  # noqa: E402
                       noise, osc, reverb, save_wav, supersaw)

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "music")
MINOR = (0, 3, 7)
MAJOR = (0, 4, 7)


class Track:
    def __init__(self, bpm, bars):
        self.bpm = bpm
        self.beat = 60.0 / bpm
        self.bars = bars
        self.length = bars * 4 * self.beat
        n = int(self.length * 2 * RATE) + RATE * 3
        self.drums = np.zeros(n)
        self.bass = np.zeros(n)
        self.pad_l = np.zeros(n)
        self.pad_r = np.zeros(n)
        self.arp = np.zeros(n)
        self.lead_l = np.zeros(n)
        self.lead_r = np.zeros(n)
        self.side = np.ones(n)

    def at(self, bar, beat=0.0):
        return (bar * 4 + beat) * self.beat

    # ---------------------------------------------------------- batterie
    def kick(self, time, gain=1.0):
        m = int(0.35 * RATE)
        t = np.arange(m) / RATE
        k = osc("sine", 45 + 140 * np.exp(-t * 35), m) * env_exp(m, 9)
        k += filt(noise(m), "hp", 3000) * env_exp(m, 120) * 0.3
        add_at(self.drums, time, drive(k, 1.5) * gain)
        # Creux de volume pour faire « pomper » nappe et basse.
        start = int(time * RATE)
        dip = 1 - 0.75 * np.exp(-np.arange(int(self.beat * RATE)) / (0.09 * RATE))
        end = min(len(self.side), start + len(dip))
        self.side[start:end] = np.minimum(self.side[start:end], dip[: end - start])

    def snare(self, time, gain=1.0):
        m = int(0.3 * RATE)
        s = filt(noise(m), "bp", 2200, 0.7) * env_exp(m, 16)
        s += osc("tri", 185, m) * env_exp(m, 25) * 0.6
        add_at(self.drums, time, s * 0.8 * gain)

    def hat(self, time, open_=False, gain=1.0):
        m = int((0.25 if open_ else 0.06) * RATE)
        h = filt(noise(m), "hp", 7500) * env_exp(m, 10 if open_ else 70)
        add_at(self.drums, time, h * 0.28 * gain)

    # ---------------------------------------------------------- instruments
    def bass_note(self, time, note, dur, bright=1.0, dist=1.0):
        m = int(dur * RATE)
        t = np.arange(m) / RATE
        f = midi(note)
        s = osc("saw", f, m) * 0.7 + osc("square", f * 0.5, m) * 0.5 + osc("sine", f * 0.5, m) * 0.6
        s = filt(s, "lp", 180 + 1800 * bright * np.exp(-t * 14), 1.4)
        s = drive(s * dist, 1.0 + dist) * env_adsr(m, 0.003, 0.08, 0.7, 0.03)
        add_at(self.bass, time, s * 0.55)

    def pad_chord(self, time, root, quality, dur, cutoff=1500, gain=1.0):
        m = int(dur * RATE)
        l = np.zeros(m)
        r = np.zeros(m)
        for iv in quality + (12,):
            a, b = supersaw(midi(root + iv), m, 5, 0.01, stereo=True)
            l += a
            r += b
        e = env_adsr(m, 0.25, 0.4, 0.8, 0.5) * 0.09 * gain
        add_at(self.pad_l, time, filt(l, "lp", cutoff) * e)
        add_at(self.pad_r, time, filt(r, "lp", cutoff) * e)

    def arp_note(self, time, note, dur, gain=1.0):
        m = int(dur * RATE)
        s = osc("square", midi(note), m, 0.25) + osc("saw", midi(note) * 1.004, m) * 0.5
        s = filt(s, "lp", 4500, 1.0) * env_exp(m, 14)
        add_at(self.arp, time, s * 0.11 * gain)

    def lead_note(self, time, note, dur, gain=1.0, glide_from=None):
        m = int(dur * RATE)
        t = np.arange(m) / RATE
        f = np.full(m, float(midi(note)))
        if glide_from is not None:
            g = int(min(0.06, dur / 3) * RATE)
            f[:g] = np.linspace(float(midi(glide_from)), float(midi(note)), g)
        f *= 1 + 0.006 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t * 2.5 - 0.3, 0, 1)
        a, b = supersaw(f, m, 5, 0.008, stereo=True)
        e = env_adsr(m, 0.012, 0.15, 0.75, min(0.12, dur / 3)) * 0.16 * gain
        self.lead_l[int(time * RATE):int(time * RATE) + m] += filt(a, "lp", 5200)[: len(self.lead_l) - int(time * RATE)] * e[: len(self.lead_l) - int(time * RATE)]
        self.lead_r[int(time * RATE):int(time * RATE) + m] += filt(b, "lp", 5200)[: len(self.lead_r) - int(time * RATE)] * e[: len(self.lead_r) - int(time * RATE)]

    def melody(self, start_bar, notes, gain=1.0):
        """notes = [(note midi ou None, durée en temps), ...]"""
        tm = self.at(start_bar)
        prev = None
        for note, beats in notes:
            dur = beats * self.beat
            if note is not None:
                self.lead_note(tm, note, dur * 0.95, gain, prev if prev is not None and abs(prev - note) <= 5 else None)
            prev = note
            tm += dur

    # ---------------------------------------------------------- mixage
    def render(self, verb=0.22, bass_gain=1.0):
        side = self.side
        bass = self.bass * (0.35 + 0.65 * side) * bass_gain
        arp_l = delay(self.arp, self.beat * 0.75, 0.35, 0.45)
        arp_r = delay(self.arp, self.beat * 0.5, 0.35, 0.45)
        lead_l = delay(self.lead_l, self.beat * 0.75, 0.3, 0.25)
        lead_r = delay(self.lead_r, self.beat * 0.5, 0.3, 0.25)
        pad_l = self.pad_l * side
        pad_r = self.pad_r * side
        l = self.drums + bass + pad_l + arp_l * 0.8 + arp_r * 0.2 + lead_l
        r = self.drums + bass + pad_r + arp_l * 0.2 + arp_r * 0.8 + lead_r
        l = reverb(l, verb, 1.2, 4500)
        r = reverb(r, verb, 1.27, 4500)
        n = int(self.length * RATE)
        # Second passage = boucle parfaite.
        l = l[n:2 * n]
        r = r[n:2 * n]
        return drive(l * 1.1, 1.3), drive(r * 1.1, 1.3)


def play_twice(track, compose):
    """Écrit le morceau deux fois de suite (voir l'explication en haut du fichier)."""
    compose(track, 0)
    compose(track, track.bars)


# ------------------------------------------------------------------ morceaux
def compose_combat(tr, off):
    prog = [(57, MINOR), (53, MAJOR), (48, MAJOR), (55, MAJOR)]
    prog_b = [(53, MAJOR), (55, MAJOR), (57, MINOR), (57, MINOR)]
    for bar in range(16):
        b = off + bar
        root, q = (prog_b if bar >= 12 else prog)[bar % 4]
        section = 0 if bar < 4 else (1 if bar < 12 else 2)
        for beat in range(4):
            tr.kick(tr.at(b, beat))
            if beat % 2 == 1:
                tr.snare(tr.at(b, beat))
            for h in range(2 if section < 2 else 4):
                tr.hat(tr.at(b, beat + 0.5 * h if section < 2 else beat + 0.25 * h), open_=(h == 1 and section < 2))
        for i in range(8):
            n = root - 12 + (12 if i % 2 else 0)
            tr.bass_note(tr.at(b, i * 0.5), n, tr.beat * 0.45, 1.0 if section else 0.6)
        tr.pad_chord(tr.at(b), root, q, tr.beat * 4, 1300 if section < 2 else 2500, 1.0)
        arp = [0, q[1], q[2], 12, q[2], q[1], 12, 19]
        for i in range(16):
            tr.arp_note(tr.at(b, i * 0.25), root + 12 + arp[i % 8], tr.beat * 0.25, 0.7 if section == 0 else 1.0)
    verse = [
        (69, 1.5), (72, 0.5), (76, 1), (74, 1), (72, 1.5), (71, 0.5), (69, 2),
        (67, 1), (69, 1), (72, 1.5), (74, 0.5), (71, 3), (None, 1),
        (69, 1.5), (72, 0.5), (76, 1), (79, 1), (77, 1.5), (76, 0.5), (72, 2),
        (74, 1), (76, 1), (72, 1), (71, 1), (69, 3), (None, 1),
    ]
    chorus = [
        (77, 1), (76, 1), (74, 1), (72, 1), (74, 2), (79, 2),
        (81, 1.5), (79, 0.5), (76, 2), (None, 0.5), (76, 0.5), (79, 0.5), (81, 0.5),
        (84, 3), (83, 1), (81, 4),
    ]
    tr.melody(off + 4, verse)
    tr.melody(off + 12, chorus, 1.2)


def compose_boss(tr, off):
    prog = [(50, MINOR), (46, MAJOR), (43, MINOR), (45, MAJOR)]
    for bar in range(16):
        b = off + bar
        root, q = prog[bar % 4]
        heavy = bar >= 8
        for beat in range(4):
            tr.kick(tr.at(b, beat), 1.1)
            if heavy:
                tr.kick(tr.at(b, beat + 0.75), 0.6)
            if beat % 2 == 1:
                tr.snare(tr.at(b, beat), 1.2)
            for h in range(4):
                tr.hat(tr.at(b, beat + 0.25 * h), gain=1.2 if h == 2 else 0.8)
        for i in range(16):
            n = root - 12 + (0 if i % 4 != 3 else 12)
            tr.bass_note(tr.at(b, i * 0.25), n, tr.beat * 0.22, 1.3, 2.2)
        tr.pad_chord(tr.at(b), root, q, tr.beat * 4, 1800, 0.8)
        arp = [0, 12, q[1], 12, q[2], 12, q[1] + 12, 12]
        for i in range(16):
            tr.arp_note(tr.at(b, i * 0.25), root + 12 + arp[i % 8], tr.beat * 0.25, 1.1)
    riff = [
        (62, 0.5), (65, 0.5), (69, 1), (68, 1), (65, 1),
        (62, 0.5), (65, 0.5), (70, 1), (69, 2),
        (62, 0.5), (65, 0.5), (69, 1), (74, 1), (72, 1),
        (70, 1), (69, 1), (68, 2),
    ]
    high = [(n + 12 if n else None, d) for n, d in riff]
    tr.melody(off + 4, riff)
    tr.melody(off + 8, high, 1.1)
    tr.melody(off + 12, riff, 1.2)


def compose_title(tr, off):
    prog = [(57, MINOR), (53, MAJOR), (60, MAJOR), (55, MAJOR), (57, MINOR), (50, MINOR), (52, MAJOR), (52, MAJOR)]
    for bar in range(8):
        b = off + bar
        root, q = prog[bar]
        tr.kick(tr.at(b, 0), 0.6)
        tr.kick(tr.at(b, 2.5), 0.4)
        tr.hat(tr.at(b, 1), True, 0.6)
        tr.hat(tr.at(b, 3), True, 0.6)
        tr.bass_note(tr.at(b, 0), root - 12, tr.beat * 3.8, 0.4, 0.8)
        tr.pad_chord(tr.at(b), root, q, tr.beat * 4.2, 1100, 1.4)
        arp = [0, 7, 12, q[1] + 12, 19, q[1] + 12, 12, 7]
        for i in range(8):
            tr.arp_note(tr.at(b, i * 0.5), root + 12 + arp[i], tr.beat * 0.5, 0.8)
    theme = [(76, 3), (74, 1), (72, 4), (71, 3), (67, 1), (69, 4),
             (76, 3), (79, 1), (77, 2), (76, 2), (74, 4), (None, 4)]
    tr.melody(off + 0, theme, 0.7)


if __name__ == "__main__":
    np.random.seed(9)
    os.makedirs(OUT, exist_ok=True)
    for name, bpm, bars, fn, verb, bass in (
        ("titre", 92, 8, compose_title, 0.35, 0.45),
        ("combat", 128, 16, compose_combat, 0.2, 1.0),
        ("boss", 150, 16, compose_boss, 0.16, 1.0),
    ):
        tr = Track(bpm, bars)
        play_twice(tr, fn)
        left, right = tr.render(verb, bass)
        save_wav(os.path.join(OUT, name + ".wav"), left, right, 0.88)
        print("musique", name, "%.1f s" % (len(left) / RATE))
