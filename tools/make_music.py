"""Compose les musiques de Nova Strike dans un style rétro (Amiga / consoles 16 bits).

Utilisation : python tools/make_music.py
Produit assets/music/titre.wav, combat.wav, boss.wav, course.wav, feerie.wav, feerie_boss.wav,
affiche.wav, affiche_nuit.wav, affiche_boss.wav, sonara_1 à 3.wav, kart.wav et kart_nuit.wav (stéréo 44,1 kHz, boucles sans coupure).

Comme un « tracker » de l'époque : quatre voix (batterie, basse, accords en arpèges
rapides, mélodie en onde carrée), panoramique gauche/droite marqué, son 8 bits
à échantillonnage réduit, batterie breakbeat avec roulements avant chaque partie.
Le morceau est joué deux fois et on garde le second passage : la queue d'écho
de la fin retombe sur le début, la boucle ne s'entend pas.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from audio_dsp import (RATE, add_at, delay, drive, env_adsr, env_exp, filt, lofi, midi,  # noqa: E402
                       noise, osc, pulse, reverb, save_wav, supersaw)

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "music")
MIN = (0, 3, 7)
MAJ = (0, 4, 7)

# Motifs de batterie sur 16 doubles croches : K = grosse caisse, S = caisse claire, h = charleston.
GROOVES = {
    "simple": ("K.......K.......", "....S.......S...", "h.h.h.h.h.h.h.h."),
    "break":  ("K......K..K.....", "....S..s....S..s", "hhhhhhhhhhhhhhhh"),
    "double": ("K.K...K.K.K...K.", "....S.......S...", "hhhhhhhhhhhhhhhh"),
    "demi":   ("K.........K.....", "........S.......", "h...h...h...h..."),
}


class Tracker:
    def __init__(self, bpm, bars):
        self.bpm = bpm
        self.beat = 60.0 / bpm
        self.step = self.beat / 4
        self.bars = bars
        self.length = bars * 4 * self.beat
        n = int(self.length * 2 * RATE) + RATE * 3
        self.drums = np.zeros(n)
        self.bass = np.zeros(n)
        self.arp = np.zeros(n)
        self.lead = np.zeros(n)
        self.lead2 = np.zeros(n)
        self.fx = np.zeros(n)

    def t(self, bar, step=0.0):
        return bar * 4 * self.beat + step * self.step

    # ------------------------------------------------------------------ batterie
    def kick(self, time, g=1.0):
        m = int(0.22 * RATE)
        tt = np.arange(m) / RATE
        k = osc("sine", 50 + 190 * np.exp(-tt * 45), m) * env_exp(m, 14)
        k[: int(0.004 * RATE)] += 0.6
        add_at(self.drums, time, drive(k * 1.4, 2.0) * g)

    def snare(self, time, g=1.0):
        m = int(0.2 * RATE)
        s = noise(m) * env_exp(m, 20) + osc("square", 200, m) * env_exp(m, 40) * 0.5
        add_at(self.drums, time, filt(s, "hp", 300) * 0.75 * g)

    def hat(self, time, g=1.0, long_=False):
        m = int((0.12 if long_ else 0.035) * RATE)
        add_at(self.drums, time, filt(noise(m), "hp", 8000) * env_exp(m, 25 if long_ else 90) * 0.3 * g)

    def tom(self, time, note, g=1.0):
        m = int(0.18 * RATE)
        tt = np.arange(m) / RATE
        s = osc("sine", midi(note) * (1 + 0.6 * np.exp(-tt * 30)), m) * env_exp(m, 16)
        add_at(self.drums, time, s * 0.8 * g)

    def crash(self, time, g=1.0):
        m = int(1.2 * RATE)
        add_at(self.drums, time, filt(noise(m), "hp", 5000) * env_exp(m, 3.5) * 0.35 * g)

    def groove(self, bar, name, g=1.0):
        kick, snare, hats = GROOVES[name]
        for i in range(16):
            if kick[i] == "K":
                self.kick(self.t(bar, i), g)
            if snare[i] in "Ss":
                self.snare(self.t(bar, i), g * (1.0 if snare[i] == "S" else 0.35))
            if hats[i] == "h":
                self.hat(self.t(bar, i), g * (1.0 if i % 4 == 2 else 0.6), long_=(i % 8 == 6))

    def fill(self, bar):
        """Roulement sur le dernier temps : caisse claire puis toms qui descendent."""
        for i, step in enumerate((12, 13, 14, 15)):
            self.snare(self.t(bar, step), 0.6 + 0.15 * i)
        for step, note in ((12.5, 55), (13.5, 50), (14.5, 45)):
            self.tom(self.t(bar, step), note)

    # ------------------------------------------------------------------ instruments
    def bass_note(self, time, note, dur, g=1.0):
        m = int(dur * RATE)
        tt = np.arange(m) / RATE
        f = midi(note)
        s = pulse(f, m, 0.5) * 0.6 + osc("saw", f, m) * 0.5
        s = filt(s, "lp", 300 + 2500 * np.exp(-tt * 22), 2.0)
        add_at(self.bass, time, s * env_adsr(m, 0.002, 0.05, 0.6, 0.02) * 0.5 * g)

    def bass_line(self, bar, root, pattern="octave", g=1.0):
        """Basse en doubles croches qui saute d'octave, typique des jeux 16 bits."""
        seqs = {
            "octave": [0, 12, 0, 12, 0, 12, 0, 12, 0, 12, 0, 12, 0, 12, 7, 12],
            "galop": [0, None, 0, 0, 12, None, 0, 0, 0, None, 0, 0, 10, None, 12, 7],
            "lourd": [0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 3, 0, 1, 0],
            "long": [0, None, None, None, None, None, None, None, 7, None, None, None, 12, None, None, None],
        }
        seq = seqs[pattern]
        for i, iv in enumerate(seq):
            if iv is None:
                continue
            length = 1
            while i + length < 16 and seq[i + length] is None:
                length += 1
            self.bass_note(self.t(bar, i), root - 24 + iv, self.step * length * 0.9, g)

    def chip_chord(self, time, root, quality, dur, speed=0.032, g=1.0, octave=12):
        """Accord joué en arpège ultra-rapide (une note toutes les 32 ms), le son « chiptune »."""
        m = int(dur * RATE)
        notes = [root + octave + iv for iv in quality]
        idx = (np.arange(m) / RATE / speed).astype(int) % len(notes)
        f = midi(np.array(notes))[idx]
        s = pulse(f, m, 0.125)
        add_at(self.arp, time, s * env_adsr(m, 0.003, 0.1, 0.55, 0.05) * 0.12 * g)

    def stab(self, time, root, quality, g=1.0):
        """Coup d'orchestre « sampler » des années 90 au début des parties."""
        m = int(0.5 * RATE)
        s = sum(osc("saw", midi(root + 12 + iv) * d, m) for iv in quality + (12,) for d in (0.995, 1.005))
        s = s / 8 + noise(m) * 0.2 * env_exp(m, 30)
        s = filt(s, "lp", 4000 * np.exp(-np.arange(m) / RATE * 6) + 400)
        add_at(self.fx, time, s * env_exp(m, 6) * 0.5 * g)

    def riser(self, bar, beats=8):
        m = int(beats * self.beat * RATE)
        tt = np.arange(m) / RATE
        s = filt(noise(m), "bp", 400 + 6000 * (tt / tt[-1]) ** 2, 3.0) * (tt / tt[-1]) ** 2
        add_at(self.fx, self.t(bar), s * 0.35)

    def lead_note(self, buf, time, note, dur, g=1.0, glide_from=None, duty=0.25):
        m = int(dur * RATE)
        tt = np.arange(m) / RATE
        f = np.full(m, float(midi(note)))
        if glide_from is not None:
            k = int(min(0.04, dur / 3) * RATE)
            f[:k] = np.linspace(float(midi(glide_from)), float(midi(note)), k)
        f *= 1 + 0.012 * np.sin(2 * np.pi * 6.5 * tt) * np.clip((tt - 0.12) * 6, 0, 1)
        pw = duty + 0.18 * np.sin(2 * np.pi * 1.7 * tt)
        s = pulse(f, m, pw) * 0.8 + pulse(f * 2.002, m, 0.5) * 0.15
        add_at(buf, time, s * env_adsr(m, 0.002, 0.08, 0.7, min(0.05, dur / 4)) * 0.16 * g)

    def melody(self, buf, bar, notes, g=1.0, transpose=0, duty=0.25):
        tm = self.t(bar)
        prev = None
        for note, beats in notes:
            dur = beats * self.beat
            if note is not None:
                n = note + transpose
                glide = prev if prev is not None and abs(prev - n) <= 4 else None
                self.lead_note(buf, tm, n, dur * 0.92, g, glide, duty)
                prev = n
            else:
                prev = None
            tm += dur

    # ------------------------------------------------------------------ mixage
    def render(self, verb=0.12):
        drums = lofi(self.drums, 16000, 9)
        bass = lofi(self.bass, 22050, 10)
        arp = lofi(self.arp, 11025, 8)
        lead = lofi(self.lead, 16000, 8)
        lead2 = lofi(self.lead2, 16000, 8)
        fx = lofi(self.fx, 16000, 9)
        lead_echo = delay(lead, self.beat * 0.75, 0.3, 0.35)
        # Panoramique « Amiga » : voix bien séparées entre gauche et droite.
        left = drums + bass + lead_echo * 0.7 + arp * 0.3 + lead2 * 0.3 + fx * 0.6
        right = drums + bass + lead_echo * 0.3 + arp * 0.7 + lead2 * 0.7 + fx * 0.6
        left = reverb(left, verb, 0.9, 6000)
        right = reverb(right, verb, 0.95, 6000)
        n = int(self.length * RATE)
        return drive(left[n:2 * n] * 1.15, 1.4), drive(right[n:2 * n] * 1.15, 1.4)


def twice(tr, compose):
    compose(tr, 0)
    compose(tr, tr.bars)


# ------------------------------------------------------------------ combat : 152 BPM, la mineur
COMBAT_CHORDS = [(57, MIN), (57, MIN), (53, MAJ), (55, MAJ)] * 2 + \
                [(53, MAJ), (55, MAJ), (52, MAJ), (57, MIN), (50, MIN), (53, MAJ), (55, MAJ), (52, MAJ)]
COMBAT_A = [
    (81, .5), (81, .5), (79, .5), (81, 1), (76, .5), (72, .5), (76, .5),
    (77, 1), (76, .5), (74, .5), (72, 1), (74, 1),
    (76, .5), (76, .5), (74, .5), (76, 1), (72, .5), (69, 1),
    (71, .5), (72, .5), (74, 1), (79, 1.5), (None, .5),
    (81, .5), (84, .5), (83, .5), (81, .5), (79, 1), (76, 1),
    (77, 1), (79, 1), (81, 2),
]
COMBAT_B = [
    (84, .25), (83, .25), (81, .5), (79, .5), (81, .5), (84, 1), (88, 1),
    (86, .5), (84, .5), (83, .5), (84, .5), (79, 2),
    (81, .25), (83, .25), (84, .5), (86, .5), (88, .5), (91, 1), (88, 1),
    (86, 1), (84, 1), (83, 1), (79, 1),
    (81, .5), (81, .5), (84, .5), (81, .5), (88, 1), (86, 1),
    (84, 1), (83, 1), (81, 2),
]


def compose_combat(tr, off):
    for bar in range(16):
        b = off + bar
        root, q = COMBAT_CHORDS[bar]
        if bar < 2:
            tr.groove(b, "simple", 0.9)
            tr.bass_line(b, root, "octave", 0.9)
        elif bar < 8:
            tr.groove(b, "break")
            tr.bass_line(b, root, "octave")
            tr.chip_chord(tr.t(b), root, q, tr.beat * 4)
        elif bar < 10:
            # Pause : seulement les accords et la montée, pour relancer ensuite.
            tr.chip_chord(tr.t(b), root, q, tr.beat * 4, 0.024, 1.2)
            tr.kick(tr.t(b, 0), 0.8)
            tr.kick(tr.t(b, 8), 0.8)
            if bar == 9:
                for i in range(8):
                    tr.snare(tr.t(b, 8 + i), 0.3 + i * 0.1)
        else:
            tr.groove(b, "double")
            tr.bass_line(b, root, "galop")
            tr.chip_chord(tr.t(b), root, q, tr.beat * 4, 0.028, 1.1)
        if bar in (1, 7, 15):
            tr.fill(b)
        if bar in (2, 10):
            tr.crash(tr.t(b))
            tr.stab(tr.t(b), root, q)
    tr.riser(off + 8, 8)
    tr.melody(tr.lead, off + 2, COMBAT_A)
    tr.melody(tr.lead, off + 10, COMBAT_B, 1.1)
    tr.melody(tr.lead2, off + 10, COMBAT_B, 0.5, -12, 0.5)


# ------------------------------------------------------------------ boss : 172 BPM, ré mineur sombre
BOSS_CHORDS = [(50, MIN), (50, MIN), (51, MAJ), (50, MIN), (50, MIN), (48, MAJ), (46, MAJ), (45, MAJ)] * 2
BOSS_RIFF = [
    (74, .75), (74, .25), (75, .5), (74, .5), (72, 1), (70, 1),
    (69, .5), (70, .5), (72, .5), (74, .5), (77, 2),
    (74, .75), (74, .25), (75, .5), (77, .5), (79, 1), (77, .5), (75, .5),
    (74, 3), (None, 1),
]


def compose_boss(tr, off):
    for bar in range(16):
        b = off + bar
        root, q = BOSS_CHORDS[bar]
        tr.groove(b, "double" if bar >= 8 else "break", 1.1)
        tr.bass_line(b, root, "lourd", 1.1)
        tr.chip_chord(tr.t(b), root, q, tr.beat * 4, 0.026, 1.0)
        if bar % 4 == 0:
            tr.stab(tr.t(b), root, q, 1.2)
            tr.crash(tr.t(b))
        if bar % 4 == 3:
            tr.fill(b)
    tr.melody(tr.lead, off + 4, BOSS_RIFF)
    tr.melody(tr.lead, off + 8, BOSS_RIFF, 1.05, 12)
    tr.melody(tr.lead2, off + 8, BOSS_RIFF, 0.6, 0, 0.5)
    tr.melody(tr.lead, off + 12, BOSS_RIFF, 1.1, 12)


# ------------------------------------------------------------------ titre : 116 BPM, héroïque
TITLE_CHORDS = [(57, MIN), (53, MAJ), (48, MAJ), (55, MAJ), (57, MIN), (53, MAJ), (55, MAJ), (52, MAJ)]
TITLE_THEME = [
    (76, 1.5), (74, .5), (72, 1), (76, 1), (77, 2), (76, 1), (74, 1),
    (72, 1.5), (74, .5), (76, 1), (79, 1), (74, 4),
    (76, 1.5), (74, .5), (72, 1), (69, 1), (77, 2), (76, 1), (77, 1),
    (79, 1.5), (77, .5), (76, 1), (74, 1), (76, 4),
]


def compose_title(tr, off):
    for bar in range(8):
        b = off + bar
        root, q = TITLE_CHORDS[bar]
        tr.groove(b, "demi", 0.8)
        tr.bass_line(b, root, "long", 0.9)
        tr.chip_chord(tr.t(b), root, q, tr.beat * 4, 0.04, 0.9)
        if bar == 7:
            tr.fill(b)
        if bar == 0:
            tr.crash(tr.t(b), 0.7)
    tr.melody(tr.lead, off, TITLE_THEME, 0.9, 0, 0.4)


# ------------------------------------------------------------------ course : 166 BPM, mi mineur, pied au plancher
COURSE_CHORDS = [(52, MIN), (48, MAJ), (50, MAJ), (47, MIN)] * 2 + [(48, MAJ), (50, MAJ), (52, MIN), (52, MIN),
                                                                    (45, MIN), (48, MAJ), (50, MAJ), (47, MAJ)]
COURSE_A = [
    (76, .5), (79, .5), (83, .5), (81, .5), (79, .5), (76, .5), (79, 1),
    (72, .5), (76, .5), (79, .5), (81, .5), (79, 1), (76, 1),
    (74, .5), (78, .5), (81, .5), (79, .5), (78, .5), (74, .5), (78, 1),
    (71, .5), (74, .5), (78, .5), (79, .5), (78, 1), (75, 1),
]
COURSE_B = [
    (84, .75), (83, .25), (81, .5), (79, .5), (81, 1), (76, 1),
    (86, .75), (84, .25), (83, .5), (81, .5), (83, 2),
    (88, .5), (86, .5), (84, .5), (83, .5), (84, .5), (86, .5), (88, 1),
    (91, 1), (90, 1), (88, 2),
]


def compose_course(tr, off):
    for bar in range(16):
        b = off + bar
        root, q = COURSE_CHORDS[bar]
        if bar < 8:
            tr.groove(b, "break" if bar < 2 else "double", 1.0)
            tr.bass_line(b, root, "octave", 1.0)
        else:
            tr.groove(b, "double", 1.1)
            tr.bass_line(b, root, "galop", 1.05)
        tr.chip_chord(tr.t(b), root, q, tr.beat * 4, 0.026, 1.0)
        if bar % 4 == 3:
            tr.fill(b)
        if bar in (0, 8):
            tr.crash(tr.t(b))
            tr.stab(tr.t(b), root, q, 1.1)
    tr.riser(off + 6, 8)
    tr.melody(tr.lead, off, COURSE_A)
    tr.melody(tr.lead, off + 4, COURSE_A, 1.0, 12)
    tr.melody(tr.lead, off + 8, COURSE_B, 1.1)
    tr.melody(tr.lead2, off + 8, COURSE_B, 0.5, -12, 0.5)
    tr.melody(tr.lead, off + 12, COURSE_B, 1.1, 0)
    tr.melody(tr.lead2, off + 12, COURSE_A, 0.45, 0, 0.5)


# ------------------------------------------------------------------ Luméria : petit orchestre de conte de fées
class Feerique:
    """Boîte à musique, harpe, flûte, cordes et clochettes : rien à voir avec le son 16 bits du reste."""

    def __init__(self, bpm, bars, beats):
        self.beat = 60.0 / bpm
        self.beats = beats
        self.bars = bars
        self.length = bars * beats * self.beat
        n = int(self.length * 2 * RATE) + RATE * 5
        self.left = np.zeros(n)
        self.right = np.zeros(n)
        self.basses = np.zeros(n)

    def t(self, bar, beat=0.0):
        return (bar * self.beats + beat) * self.beat

    def put(self, time, s, pan=0.5):
        add_at(self.left, time, s * np.sqrt(1 - pan))
        add_at(self.right, time, s * np.sqrt(pan))

    def celesta(self, time, note, g=1.0, pan=0.6):
        m = int(1.6 * RATE)
        f = float(midi(note))
        s = osc("sine", f, m) * env_exp(m, 3.2) + osc("sine", f * 4.0, m) * env_exp(m, 9) * 0.28 \
            + osc("sine", f * 10.1, m) * env_exp(m, 30) * 0.07
        self.put(time, s * 0.24 * g, pan)

    def harpe(self, time, note, g=1.0, pan=0.35):
        m = int(1.8 * RATE)
        f = float(midi(note))
        s = sum(osc("sine", f * k, m) * env_exp(m, 1.8 + 1.7 * k) / k ** 1.3 for k in range(1, 7))
        self.put(time, s * 0.17 * g, pan)

    def flute(self, time, note, dur, g=1.0, pan=0.45):
        m = int(dur * RATE)
        tt = np.arange(m) / RATE
        f = float(midi(note)) * (1 + 0.006 * np.sin(2 * np.pi * 5.2 * tt) * np.clip((tt - 0.15) * 4, 0, 1))
        s = osc("sine", f, m) + osc("sine", f * 2, m) * 0.22 + osc("sine", f * 3, m) * 0.07
        s += filt(noise(m), "bp", float(midi(note)) * 2, 3.0) * 0.12
        self.put(time, s * env_adsr(m, min(0.05, dur / 4), 0.1, 0.85, min(0.12, dur / 3)) * 0.2 * g, pan)

    def cordes(self, time, notes, dur, g=1.0, bright=1800):
        m = int((dur + 0.5) * RATE)
        for i, n in enumerate(notes):
            a, b = supersaw(float(midi(n)), m, 5, 0.006, stereo=True)
            e = env_adsr(m, 0.28, 0.2, 0.9, 0.6) * 0.075 * g
            add_at(self.left, time, filt(a, "lp", bright) * e)
            add_at(self.right, time, filt(b, "lp", bright) * e)

    def pizz(self, time, note, g=1.0):
        m = int(0.5 * RATE)
        f = float(midi(note))
        add_at(self.basses, time, (osc("tri", f, m) + osc("sine", f, m)) * env_exp(m, 7) * 0.26 * g)

    def grelot(self, time, g=1.0, pan=0.7):
        m = int(0.25 * RATE)
        s = filt(noise(m), "hp", 7500) * env_exp(m, 22) * 0.10 + osc("sine", 5200, m) * env_exp(m, 26) * 0.03
        self.put(time, s * g, pan)

    def timbale(self, time, note, g=1.0):
        m = int(0.7 * RATE)
        tt = np.arange(m) / RATE
        s = osc("sine", float(midi(note)) * (1 + 0.5 * np.exp(-tt * 35)), m) * env_exp(m, 6)
        s[: int(0.05 * RATE)] += filt(noise(int(0.05 * RATE)), "lp", 900) * 0.4
        add_at(self.basses, time, s * 0.55 * g)

    def render(self):
        n = int(self.length * RATE)
        left = reverb(self.left, 0.3, 1.3, 6500) + self.basses
        right = reverb(self.right, 0.3, 1.37, 6500) + self.basses
        return drive(left[n:2 * n], 1.1), drive(right[n:2 * n], 1.1)


# Valse en ré majeur, 168 à la noire : boîte à musique, puis flûte, puis tout l'orchestre.
FEERIE_CHORDS = [(50, MAJ), (57, MAJ), (47, MIN), (54, MIN), (55, MAJ), (50, MAJ), (52, MIN), (57, MAJ),
                 (50, MAJ), (57, MAJ), (47, MIN), (54, MIN), (55, MAJ), (57, MAJ), (50, MAJ), (50, MAJ),
                 (55, MAJ), (57, MAJ), (54, MIN), (47, MIN), (52, MIN), (57, MAJ), (50, MAJ), (50, (0, 4, 10)),
                 (55, MAJ), (57, MAJ), (54, MIN), (47, MIN), (55, MAJ), (57, MAJ), (50, MAJ), (57, MAJ)]
FEERIE_A = [(78, 2), (81, 1), (85, 2), (81, 1), (83, 1), (86, 1), (83, 1), (81, 3),
            (79, 1), (83, 1), (86, 1), (85, 1), (81, 1), (78, 1), (79, 2), (76, 1), (76, 3),
            (78, 2), (81, 1), (85, 2), (88, 1), (86, 1), (83, 1), (86, 1), (85, 3),
            (83, 1), (86, 1), (90, 1), (88, 1), (85, 1), (81, 1), (86, 3), (None, 3)]
FEERIE_B = [(83, 1), (86, 1), (91, 1), (90, 2), (88, 1), (85, 1), (88, 1), (90, 1), (86, 3),
            (88, 1), (86, 1), (83, 1), (85, 2), (88, 1), (86, 2), (81, 1), (84, 3),
            (83, 1), (86, 1), (91, 1), (93, 2), (91, 1), (90, 1), (85, 1), (88, 1), (86, 3),
            (91, 1), (90, 1), (88, 1), (85, 1), (88, 1), (91, 1), (90, 1), (88, 1), (86, 1), (85, 3)]


def _voix(fn, tr, bar, notes, transpose=0, g=1.0, tenue=False):
    b = 0.0
    for note, beats in notes:
        if note is not None:
            args = (tr.t(bar, b), note + transpose) + ((beats * tr.beat * 0.96,) if tenue else ())
            fn(*args, g=g)
        b += beats


def compose_feerie(tr, off):
    for bar in range(32):
        b = off + bar
        root, q = FEERIE_CHORDS[bar]
        tr.pizz(tr.t(b), root - 12, 1.1)
        tr.pizz(tr.t(b, 1), root + q[1], 0.45)
        tr.pizz(tr.t(b, 2), root + q[2], 0.45)
        tons = [root + 12 + iv for iv in q] + [root + 24, root + 24 + q[1], root + 24 + q[2]]
        for k, n in enumerate(tons if bar % 2 == 0 else tons[::-1]):
            tr.harpe(tr.t(b, k * 0.5), n, 0.8 if bar >= 8 else 0.55, 0.25 + 0.08 * k)
        if bar >= 8:
            tr.cordes(tr.t(b), [root + iv for iv in q] + [root + 12], 3 * tr.beat, 1.0 if bar >= 16 else 0.7)
        if bar >= 4:
            for k in (1, 2) if bar < 16 else (0, 1, 1.5, 2, 2.5):
                tr.grelot(tr.t(b, k), 0.9 if k == int(k) else 0.5)
        if bar >= 16 and bar % 2 == 0:
            tr.timbale(tr.t(b), root - 12, 0.6)
    for k in range(12):
        tr.harpe(tr.t(off + 15, k * 0.25), 62 + [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 26][k], 0.7, 0.2 + k * 0.05)
    _voix(tr.celesta, tr, off, FEERIE_A)
    _voix(tr.flute, tr, off + 16, FEERIE_B, -12, 1.0, True)
    _voix(tr.celesta, tr, off + 16, FEERIE_B, 0, 0.55)


# Le Dragon-Lune : ré mineur, cavalcade de timbales, cordes tendues, carillon.
DRAGON_CHORDS = [(50, MIN), (46, MAJ), (48, MAJ), (45, MAJ), (50, MIN), (46, MAJ), (43, MIN), (45, MAJ),
                 (46, MAJ), (48, MAJ), (50, MIN), (53, MAJ), (43, MIN), (50, MIN), (45, MAJ), (45, MAJ)]
DRAGON_A = [(74, 1), (77, .5), (81, 1.5), (79, 1), (77, 1), (74, .5), (70, 1.5), (74, 1),
            (76, 1), (79, .5), (84, 1.5), (82, 1), (81, 3), (73, 1),
            (74, 1), (77, .5), (81, 1.5), (86, 1), (84, 1), (82, .5), (81, 1.5), (77, 1),
            (79, 1), (82, .5), (86, 1.5), (82, 1), (81, 4)]
DRAGON_B = [(86, 1.5), (84, .5), (82, 1), (77, 1), (88, 1.5), (86, .5), (84, 1), (79, 1),
            (89, 1.5), (88, .5), (86, 1), (81, 1), (89, 1), (88, 1), (86, 1), (84, 1),
            (82, 1), (79, 1), (82, 1), (86, 1), (81, 1), (77, 1), (81, 1), (86, 1), (85, 4), (81, 2), (85, 2)]


def compose_dragon(tr, off):
    for bar in range(16):
        b = off + bar
        root, q = DRAGON_CHORDS[bar]
        for k, g in ((0, 1.0), (.75, .5), (1.5, .75), (2, .9), (2.75, .5), (3, .6), (3.5, .7)):
            tr.timbale(tr.t(b, k), root - 12 if k != 3.5 else root - 5, g)
        for k in range(8):
            tr.cordes(tr.t(b, k * 0.5), [root + 12 + q[(k * 2) % 3]], 0.02, 1.1, 2600)
            tr.pizz(tr.t(b, k * 0.5), root + (12 if k % 2 else 0), 0.7)
        tr.cordes(tr.t(b), [root + iv for iv in q] + [root + 12], 4 * tr.beat, 1.0, 1500)
        for k in range(16):
            tr.harpe(tr.t(b, k * 0.25), root + 24 + (q + (12,))[[0, 1, 2, 3, 2, 1, 3, 1][k % 8]], 0.35, 0.3 + 0.4 * (k % 2))
        for k in range(8):
            tr.grelot(tr.t(b, k * 0.5), 0.9 if k % 2 else 0.5)
    _voix(tr.flute, tr, off, DRAGON_A, 0, 1.0, True)
    _voix(tr.celesta, tr, off, DRAGON_A, 0, 0.5)
    _voix(tr.flute, tr, off + 8, DRAGON_B, 0, 1.0, True)
    _voix(tr.celesta, tr, off + 8, DRAGON_B, 0, 0.9)


# ------------------------------------------------------------------ Aéropolis : big band
class Swing(Feerique):
    """Big band des années 1930 : contrebasse qui marche, cymbale, cuivres en section, trompette bouchée, clarinette."""

    def __init__(self, bpm, bars, beats=4, swing=0.64):
        super().__init__(bpm, bars, beats)
        self.swing = swing

    def t(self, bar, beat=0.0):
        # Le contretemps arrive en retard : c'est ce qui fait swinguer.
        whole = np.floor(beat)
        frac = beat - whole
        frac = frac / 0.5 * self.swing if frac <= 0.5 else self.swing + (frac - 0.5) / 0.5 * (1 - self.swing)
        return (bar * self.beats + whole + frac) * self.beat

    def contrebasse(self, time, note, g=1.0):
        m = int(min(self.beat * 1.15, 0.6) * RATE)
        f = float(midi(note))
        s = osc("tri", f, m) * env_exp(m, 4.5) + osc("sine", f * 2, m) * env_exp(m, 9) * 0.35
        s[: int(0.012 * RATE)] += filt(noise(int(0.012 * RATE)), "lp", 2200) * 0.5
        s[-300:] *= np.linspace(1, 0, 300)
        add_at(self.basses, time, s * 0.34 * g)

    def cymbale(self, time, g=1.0, dur=0.5):
        m = int(dur * RATE)
        s = filt(noise(m), "hp", 6500) * env_exp(m, 9) * 0.14
        s += sum(osc("square", f, m) for f in (3130.0, 4177.0, 5391.0, 6743.0)) * env_exp(m, 14) * 0.011
        self.put(time, s * g, 0.66)

    def charley(self, time, g=1.0):
        m = int(0.09 * RATE)
        self.put(time, filt(noise(m), "hp", 7000) * env_exp(m, 45) * 0.13 * g, 0.36)

    def balai(self, time, g=1.0):
        m = int(0.2 * RATE)
        s = filt(noise(m), "bp", 2400, 0.8) * env_exp(m, 17) * 0.42 + osc("tri", 190, m) * env_exp(m, 30) * 0.12
        self.put(time, s * g, 0.45)

    def tom(self, time, note, g=1.0, pan=0.5):
        m = int(0.42 * RATE)
        tt = np.arange(m) / RATE
        s = osc("sine", float(midi(note)) * (1 + 0.45 * np.exp(-tt * 38)), m) * env_exp(m, 8.5)
        self.put(time, s * 0.5 * g, pan)

    def cuivres(self, time, notes, dur, g=1.0, chute=False):
        """Section de cuivres : attaque brillante qui s'assombrit ; chute = la note tombe à la fin."""
        m = int((dur + 0.06) * RATE)
        tt = np.arange(m) / RATE
        for i, n in enumerate(notes):
            f = float(midi(n)) * (1 - 0.03 * np.exp(-tt * 45))
            if chute:
                f = f * 2 ** (-np.clip(tt - dur * 0.45, 0, None) * 9 / 12 / max(dur, 0.1))
            a, b = supersaw(f, m, 3, 0.004, stereo=True)
            e = env_adsr(m, 0.018, 0.12, 0.72, 0.06)
            vif = np.exp(-tt * 7)
            for buf, x in ((self.left, a), (self.right, b)):
                add_at(buf, time, (filt(x, "lp", 1500) + filt(x, "lp", 4800) * vif * 0.9) * e * 0.085 * g)

    def bouchee(self, time, note, dur, g=1.0, pan=0.42):
        """Trompette avec sourdine : nasale, un léger vibrato en fin de note."""
        m = int(max(dur, 0.08) * RATE)
        tt = np.arange(m) / RATE
        f = float(midi(note)) * (1 - 0.025 * np.exp(-tt * 40)) * (1 + 0.007 * np.sin(2 * np.pi * 5.6 * tt) * np.clip((tt - 0.18) * 5, 0, 1))
        s = osc("saw", f, m)
        s = filt(s, "bp", 1750, 1.6) * 0.9 + filt(s, "bp", 900, 1.0) * 0.35
        self.put(time, s * env_adsr(m, min(0.02, dur / 5), 0.08, 0.8, min(0.07, dur / 3)) * 0.5 * g, pan)

    def clarinette(self, time, note, dur, g=1.0, pan=0.58):
        m = int(max(dur, 0.08) * RATE)
        tt = np.arange(m) / RATE
        f = float(midi(note)) * (1 + 0.005 * np.sin(2 * np.pi * 5.0 * tt) * np.clip((tt - 0.2) * 4, 0, 1))
        s = sum(osc("sine", f * k, m) / k ** 1.25 for k in (1, 3, 5, 7)) + osc("sine", f * 2, m) * 0.08
        self.put(time, s * env_adsr(m, min(0.03, dur / 4), 0.1, 0.85, min(0.08, dur / 3)) * 0.2 * g, pan)

    def piano(self, time, notes, g=1.0, pan=0.32):
        m = int(0.5 * RATE)
        for n in notes:
            f = float(midi(n))
            s = sum(osc("sine", f * k * (1 + 0.0004 * k * k), m) * env_exp(m, 5 + 2.5 * k) / k ** 1.1 for k in range(1, 6))
            self.put(time, s * 0.075 * g, pan)

    def vibraphone(self, time, note, g=1.0, pan=0.6):
        m = int(1.6 * RATE)
        tt = np.arange(m) / RATE
        f = float(midi(note))
        s = (osc("sine", f, m) * env_exp(m, 2.4) + osc("sine", f * 4, m) * env_exp(m, 8) * 0.18) * (1 + 0.28 * np.sin(2 * np.pi * 5.4 * tt))
        self.put(time, s * 0.2 * g, pan)

    def batterie(self, bar, force=1.0, relance=False):
        for k, g in ((0, 0.9), (1, 1.0), (1.5, 0.6), (2, 0.9), (3, 1.0), (3.5, 0.65)):
            self.cymbale(self.t(bar, k), g * force)
        for k in (1, 3):
            self.charley(self.t(bar, k), force)
            self.balai(self.t(bar, k), 0.45 * force)
        for k in range(4):
            self.tom(self.t(bar, k), 31, 0.32 * force)
        if relance:
            for k, n in ((2, 50), (2.5, 50), (3, 45), (3.5, 41)):
                self.tom(self.t(bar, k), n, 0.85, 0.35 + 0.08 * k)
                self.balai(self.t(bar, k), 0.8)

    def marche(self, bar, accord, suivant, g=1.0):
        """Quatre noires : fondamentale, tierce ou quinte, puis une note d'approche vers l'accord suivant."""
        root, tierce = accord
        but = suivant[0]
        ligne = [root, root + tierce, root + 7, but + (1 if (bar % 2 == 0) else -1)]
        if abs(ligne[3] - ligne[2]) > 7:
            ligne[2] = root + 5
        for k, n in enumerate(ligne):
            self.contrebasse(self.t(bar, k), n, g * (1.0 if k % 2 == 0 else 0.88))


def _chant(fn, tr, bar, notes, transpose=0, g=1.0, lie=0.92):
    """Mélodie en (note ou None, durée en temps) ; la durée réelle suit le swing."""
    b = 0.0
    for note, d in notes:
        if note is not None:
            t0 = tr.t(bar, b)
            fn(t0, note + transpose, (tr.t(bar, b + d) - t0) * lie, g=g)
        b += d


# « Matin d'exposition » : do mineur, 148 à la noire, forme AABA de 32 mesures.
# Accord : (basse, tierce), puis le voicing joué par le piano et les cuivres.
CM6 = ((36, 3), (63, 67, 69, 72))
FM6 = ((41, 3), (62, 65, 68, 72))
AB7 = ((44, 4), (60, 63, 66, 68))
G7 = ((43, 4), (59, 62, 65, 68))
BB7 = ((46, 4), (58, 62, 65, 68))
EB6 = ((39, 4), (60, 63, 67, 70))
D7 = ((38, 4), (60, 62, 66, 69))
AFF_A = [CM6, CM6, FM6, CM6, AB7, G7, CM6, G7]
AFF_B = [FM6, BB7, EB6, EB6, D7, D7, G7, G7]
CHANT_A = [(None, .5), (67, .5), (72, .5), (75, 1), (74, .5), (72, 1), (69, .5), (72, 1.5), (None, 2),
           (None, .5), (68, .5), (72, .5), (77, 1), (75, .5), (74, 1), (75, .5), (72, 2.5), (None, 1),
           (75, .5), (78, 1), (75, .5), (72, 1), (68, 1), (71, .5), (74, .5), (77, .5), (80, 1.5), (79, 1),
           (75, .5), (72, 2.5), (None, 1), (None, 4)]
CHANT_B = [(72, 1.5), (75, .5), (80, 2), (79, 1), (77, .5), (74, 2.5), (79, 3), (75, 1), (70, 1), (72, 1), (75, 1), (79, 1),
           (78, 1.5), (81, .5), (84, 2), (83, 1), (81, .5), (78, 2.5), (79, 2), (83, 2),
           (86, .5), (85, .5), (84, .5), (83, .5), (81, .5), (79, .5), (77, .5), (74, .5)]


def compose_affiche(tr, off):
    grille = AFF_A + AFF_A + AFF_B + AFF_A
    for i in range(32):
        b = off + i
        basse, voix = grille[i]
        tr.marche(b, basse, grille[(i + 1) % 32][0])
        tr.batterie(b, 1.0 if i >= 8 else 0.8, i % 8 == 7)
        for k, g in (((1.5, 0.9), (3, 0.6)) if i % 2 == 0 else ((0, 0.6), (2.5, 0.9))):
            tr.piano(tr.t(b, k), voix, g)
        if 8 <= i < 16 and i % 2 == 1:
            # Les cuivres répondent à la trompette.
            for k, d in ((2, 0.16), (2.5, 0.16), (3.5, 0.4)):
                tr.cuivres(tr.t(b, k), voix, d, 0.75, d > 0.3)
        if 16 <= i < 24:
            tr.cuivres(tr.t(b), [n - 12 for n in voix], tr.beat * 3.4, 0.5)
        if i >= 24:
            for k, d in ((0, 0.14), (1.5, 0.3)):
                tr.cuivres(tr.t(b, k), voix, d, 0.8)
            for k in (0, 0.5, 1.5, 2.5, 3):
                tr.tom(tr.t(b, k), 38 if k != 1.5 else 43, 0.5, 0.4)
        if i in (7, 15, 31):
            for k, dn in ((0, 0), (1, 1), (1.5, 3)):
                tr.cuivres(tr.t(b, k), [n + dn for n in voix], 0.22 if k < 1.5 else 0.7, 1.0, k == 1.5)
    _chant(tr.bouchee, tr, off, CHANT_A)
    _chant(tr.bouchee, tr, off + 8, CHANT_A)
    _chant(tr.clarinette, tr, off + 8, CHANT_A, 12, 0.35)
    _chant(tr.clarinette, tr, off + 16, CHANT_B, 0, 1.25)
    _chant(tr.bouchee, tr, off + 24, CHANT_A, 0, 1.1)
    _chant(lambda t, n, d, g: tr.cuivres(t, (n, n - 5, n - 12), d, g), tr, off + 24, CHANT_A, 0, 0.85)


# « Minuit jazz » : blues en fa mineur, 118 à la noire, vibraphone et balais.
NM = ((41, 3), (60, 63, 65, 68))
NB = ((34, 3), (61, 65, 68, 70))
ND = ((37, 4), (59, 63, 65, 68))
NC = ((36, 4), (58, 61, 64, 68))
NUIT = [NM, NM, NM, NM, NB, NB, NM, NM, ND, NC, NM, NC]
CHANT_N = [(None, 1), (80, .5), (77, 1), (75, .5), (72, 1), (None, 1.5), (75, .5), (77, 2),
           (None, 1), (80, .5), (77, 1), (75, .5), (71, .5), (70, .5), (68, 3), (None, 1),
           (None, 1), (82, .5), (80, 1), (77, .5), (73, 1), (None, 1.5), (77, .5), (80, 2),
           (None, 1), (80, .5), (77, 1), (75, .5), (72, 1), (75, .5), (77, 2.5), (None, 1),
           (83, 1.5), (80, .5), (77, 1), (75, 1), (76, 1.5), (73, .5), (70, 1), (68, 1),
           (72, .5), (68, .5), (65, 3), (None, 4)]


def compose_nuit(tr, off):
    for i in range(24):
        b = off + i
        basse, voix = NUIT[i % 12]
        tr.marche(b, basse, NUIT[(i + 1) % 12][0], 0.95)
        tr.batterie(b, 0.7 if i < 12 else 0.85, i % 12 == 11)
        tr.piano(tr.t(b, 1.5 if i % 2 == 0 else 0), voix, 0.7)
        tr.piano(tr.t(b, 3 if i % 2 == 0 else 2.5), voix, 0.5)
        if i >= 12:
            tr.cuivres(tr.t(b), [n - 12 for n in voix], tr.beat * 3.6, 0.42)
            if i % 4 == 3:
                tr.cuivres(tr.t(b, 1.5), voix, 0.18, 0.7)
                tr.cuivres(tr.t(b, 2.5), voix, 0.55, 0.7, True)
    _chant(lambda t, n, d, g: tr.vibraphone(t, n, g), tr, off, CHANT_N)
    _chant(tr.bouchee, tr, off + 12, CHANT_N, 0, 0.8)
    _chant(lambda t, n, d, g: tr.vibraphone(t, n, g), tr, off + 12, CHANT_N, -12, 0.6)


# « Le Colosse Zénith » : sol mineur, 184 à la noire, toms de jungle et cuivres graves.
GM6 = ((43, 3), (58, 62, 64, 67))
ZE7 = ((39, 4), (58, 61, 63, 67))
ZD7 = ((38, 4), (57, 60, 63, 66))
ZC6 = ((36, 3), (57, 60, 63, 67))
ZENITH = [GM6, GM6, GM6, GM6, ZE7, ZE7, ZD7, ZD7] * 2 + [ZC6, ZC6, GM6, GM6, ZE7, ZE7, ZD7, ZD7] + [GM6, GM6, GM6, GM6, ZE7, ZE7, ZD7, ZD7]
CHANT_Z = [(67, 1), (70, .5), (74, 1.5), (73, .5), (74, .5), (70, 1), (67, 1), (None, 2),
           (67, 1), (70, .5), (76, 1.5), (74, .5), (76, .5), (74, 1), (70, 1), (None, 2),
           (79, 1), (75, .5), (73, 1.5), (70, 1), (75, 1), (73, 1), (70, 1), (67, 1),
           (72, .5), (75, .5), (78, 2), (75, 1), (74, 3), (None, 1)]
CHANT_ZB = [(84, 1.5), (81, .5), (79, 2), (75, 1), (79, 1), (84, 2), (82, 1.5), (79, .5), (76, 2), (74, 1), (76, 1), (79, 2),
            (82, 1.5), (79, .5), (75, 2), (73, 1), (75, 1), (79, 2), (78, 1.5), (81, .5), (84, 2), (81, 1), (78, 1), (74, 2)]


def compose_zenith(tr, off):
    for i in range(32):
        b = off + i
        basse, voix = ZENITH[i]
        # L'ostinato de toms ne s'arrête jamais : la machine avance.
        for k, n, g in ((0, 38, 1.0), (.5, 38, .45), (1, 43, .7), (1.5, 38, .75), (2, 38, .6), (2.5, 43, .8), (3, 38, .9), (3.5, 45, .6)):
            tr.tom(tr.t(b, k), n, g * 0.85, 0.35 if n == 38 else 0.62)
        for k in (0, 1, 2, 3):
            tr.contrebasse(tr.t(b, k), basse[0] + (0, 0, 7, 0)[k], 1.05)
            tr.cymbale(tr.t(b, k), 0.7, 0.3)
        for k in (1, 3):
            tr.charley(tr.t(b, k), 1.0)
            tr.balai(tr.t(b, k), 0.7)
        # Grondement grave des trombones.
        tr.cuivres(tr.t(b), (basse[0], basse[0] + 7, basse[0] + 12), tr.beat * (1.4 if i % 2 == 0 else 0.5), 0.95)
        tr.cuivres(tr.t(b, 2.5), (basse[0], basse[0] + 12), tr.beat * 0.4, 0.85)
        if i % 2 == 1 or i >= 16:
            tr.cuivres(tr.t(b, 2.5), voix, 0.15, 0.7)
            tr.cuivres(tr.t(b, 3.5), voix, 0.3, 0.75, True)
        if i % 8 == 7:
            for k in range(8):
                tr.balai(tr.t(b, k * 0.5), 0.5 + k * 0.07)
        # Le tic-tac de l'horloge.
        for k in range(4):
            m = int(0.04 * RATE)
            tr.put(tr.t(b, k + 0.5), osc("sine", 2100 if k % 2 == 0 else 1650, m) * env_exp(m, 70) * 0.13, 0.75)
    _chant(tr.bouchee, tr, off, CHANT_Z, 0, 1.0)
    _chant(tr.bouchee, tr, off + 8, CHANT_Z, 0, 0.9)
    _chant(lambda t, n, d, g: tr.cuivres(t, (n, n - 12), d, g), tr, off + 8, CHANT_Z, 0, 0.8)
    _chant(tr.clarinette, tr, off + 16, CHANT_ZB, 0, 1.2)
    _chant(lambda t, n, d, g: tr.cuivres(t, (n - 12,), d, g), tr, off + 16, CHANT_ZB, 0, 0.7)
    _chant(lambda t, n, d, g: tr.cuivres(t, (n, n - 5, n - 12), d, g), tr, off + 24, CHANT_Z, 0, 0.95)


# ------------------------------------------------------------------ Sonara : musique électronique
class Onde(Tracker):
    """Son électronique moderne et large : nappes qui respirent avec la grosse caisse, basse ronde, synthé clair."""

    def __init__(self, bpm, bars):
        super().__init__(bpm, bars)
        self.nappe_g = np.zeros_like(self.drums)
        self.nappe_d = np.zeros_like(self.drums)
        self.coups = []

    def gros(self, time, g=1.0):
        self.kick(time, g)
        self.coups.append(time)

    def nappe(self, time, notes, dur, g=1.0, clair=1400):
        m = int(dur * RATE)
        for n in notes:
            a, b = supersaw(float(midi(n)), m, 5, 0.008, stereo=True)
            e = env_adsr(m, 0.12, 0.2, 0.85, 0.15) * 0.07 * g
            add_at(self.nappe_g, time, filt(a, "lp", clair) * e)
            add_at(self.nappe_d, time, filt(b, "lp", clair) * e)

    def ronde(self, time, note, dur, g=1.0):
        m = int(dur * RATE)
        tt = np.arange(m) / RATE
        f = float(midi(note))
        s = osc("sine", f, m) + filt(osc("saw", f, m), "lp", 180 + 900 * np.exp(-tt * 14), 1.6) * 0.6
        add_at(self.bass, time, s * env_adsr(m, 0.004, 0.08, 0.75, 0.03) * 0.42 * g)

    def perle(self, time, note, g=1.0):
        m = int(0.28 * RATE)
        s = osc("tri", float(midi(note)), m) * env_exp(m, 13) + osc("sine", float(midi(note + 12)), m) * env_exp(m, 20) * 0.4
        add_at(self.arp, time, s * 0.13 * g)

    def chante(self, time, note, dur, g=1.0):
        m = int(max(dur, 0.12) * RATE)
        tt = np.arange(m) / RATE
        f = float(midi(note)) * (1 + 0.006 * np.sin(2 * np.pi * 5.5 * tt) * np.clip((tt - 0.2) * 4, 0, 1))
        a = supersaw(f, m, 3, 0.006)
        s = filt(a, "lp", 1300 + 4200 * np.exp(-tt * 9), 1.1) + osc("sine", f, m) * 0.5
        add_at(self.lead, time, s * env_adsr(m, 0.006, 0.1, 0.65, min(0.08, dur / 3)) * 0.2 * g)

    def render(self, verb=0.16):
        # Les nappes s'effacent à chaque coup de grosse caisse : tout le morceau respire.
        creux = np.ones_like(self.drums)
        k = int(0.24 * RATE)
        forme = np.linspace(0.3, 1.0, k) ** 0.8
        for t in self.coups:
            i = int(t * RATE)
            if 0 <= i < len(creux) - k:
                creux[i:i + k] = np.minimum(creux[i:i + k], forme)
        echo = delay(self.lead, self.beat * 0.75, 0.35, 0.3)
        perles = delay(self.arp, self.beat * 0.5, 0.4, 0.35)
        centre = self.drums * 0.95 + self.bass * creux + self.fx * 0.6
        left = centre + self.nappe_g * creux + echo * 0.8 + perles * 0.55
        right = centre + self.nappe_d * creux + echo * 0.8 + perles
        left = reverb(left, verb, 1.1, 5000)
        right = reverb(right, verb, 1.17, 5000)
        n = int(self.length * RATE)
        return drive(left[n:2 * n], 1.25), drive(right[n:2 * n], 1.25)


# Mélodies par phrases de quatre mesures (16 temps) : (note, durée) ; None = silence.
_ = None
SONARA = {
    # la mineur, 120 à la noire : calme, chantant
    "sonara_1": {
        "bpm": 120, "racines": [57, 53, 60, 55, 57, 53, 50, 52], "types": [MIN, MAJ, MAJ, MAJ, MIN, MAJ, MIN, MAJ], "style": "calme",
        "A": [(69, 2), (72, 1), (76, 1), (77, 2), (76, 1), (72, 1), (79, 2), (76, 1), (72, 1), (74, 2), (71, 1), (67, 1)],
        "B": [(69, 1), (72, 1), (76, 1), (81, 1), (77, 1.5), (76, .5), (72, 2), (74, 1), (77, 1), (81, 1), (77, 1), (76, 2), (80, 1), (_, 1)],
        "C": [(81, 1.5), (79, .5), (76, 1), (72, 1), (77, 1.5), (76, .5), (72, 1), (69, 1), (76, 1), (79, 1), (84, 1), (79, 1), (79, 1.5), (74, .5), (71, 2)],
        "D": [(76, .5), (72, .5), (69, 1), (72, 1), (76, 1), (77, 1), (72, 1), (69, 1), (72, 1), (74, 1), (77, 1), (81, 1), (77, 1), (76, 1), (71, 1), (68, 2)],
        "plan": "ABABCDCD"},
    # ré mineur, 150 : nerveux
    "sonara_2": {
        "bpm": 150, "racines": [50, 58, 53, 60, 50, 58, 55, 57], "types": [MIN, MAJ, MAJ, MAJ, MIN, MAJ, MIN, MAJ], "style": "pompe",
        "A": [(74, 1), (77, .5), (74, .5), (81, 1), (77, 1), (74, 1), (77, .5), (74, .5), (82, 1), (77, 1), (72, 1), (77, .5), (72, .5), (81, 1), (77, 1), (76, 1), (79, 1), (84, 1), (79, 1)],
        "B": [(74, 1), (81, 1), (77, .5), (76, .5), (74, 1), (74, 1), (82, 1), (81, .5), (77, .5), (74, 1), (79, 1), (82, 1), (79, .5), (77, .5), (74, 1), (73, 1), (76, 1), (81, 2)],
        "C": [(86, 1), (84, .5), (81, .5), (77, 1), (81, 1), (82, 1), (81, .5), (77, .5), (74, 1), (77, 1), (84, 1), (81, .5), (77, .5), (72, 1), (77, 1), (79, 1), (76, .5), (79, .5), (84, 2)],
        "D": [(81, .5), (77, .5), (74, 1), (77, 1), (81, 1), (82, .5), (77, .5), (74, 1), (77, 1), (82, 1), (82, .5), (79, .5), (74, 1), (79, 1), (82, 1), (81, 1), (76, 1), (73, 1), (_, 1)],
        "plan": "ABABCDCD"},
    # mi mineur, 174 : batterie brisée, mélodie ample
    "sonara_3": {
        "bpm": 174, "racines": [52, 48, 55, 50, 52, 48, 57, 59], "types": [MIN, MAJ, MAJ, MAJ, MIN, MAJ, MIN, MAJ], "style": "brise",
        "A": [(76, 1.5), (79, 1.5), (83, 1), (79, 1.5), (76, 1.5), (72, 1), (74, 1.5), (79, 1.5), (83, 1), (81, 1.5), (78, 1.5), (74, 1)],
        "B": [(76, 1), (79, 1), (83, 1), (88, 1), (84, 1.5), (83, 1.5), (79, 1), (84, 1), (81, 1), (76, 1), (81, 1), (83, 1.5), (78, 1.5), (75, 1)],
        "C": [(88, 1), (86, 1), (83, 1), (79, 1), (84, 1), (83, 1), (79, 1), (76, 1), (83, 1), (79, 1), (74, 1), (79, 1), (81, 1), (78, 1), (74, 1), (78, 1)],
        "D": [(83, 1), (79, 1), (76, 1), (79, 1), (84, 1), (79, 1), (76, 1), (72, 1), (76, 1), (81, 1), (84, 1), (81, 1), (83, 1.5), (81, .5), (78, 1), (75, 1)],
        "plan": "ABABCDCD"},
}


def chant_sonara(nom):
    """Toute la mélodie du morceau : [(temps, note, durée)] sur 32 mesures. Le jeu en fait sa route de notes."""
    s = SONARA[nom]
    r = []
    for i, lettre in enumerate(s["plan"]):
        t = i * 16.0
        for note, dur in s[lettre]:
            if note is not None:
                r.append((t, note, dur))
            t += dur
        assert abs(t - (i + 1) * 16.0) < 1e-6, (nom, lettre, t)
    return r


def ecrire_partitions():
    """Écrit scripts/partitions.gd : à relancer si une mélodie change."""
    path = os.path.join(OUT, "..", "..", "scripts", "partitions.gd")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("class_name Partitions\nextends RefCounted\n## Écrit par « python tools/make_music.py partitions » : les mélodies de Sonara, [temps, note].\n\n")
        f.write("const TEMPS := 128.0\nconst CHANTS := {\n")
        for nom in SONARA:
            f.write('\t"%s": [%s],\n' % (nom, ", ".join("[%g, %d]" % (t, n) for t, n, _d in chant_sonara(nom))))
        f.write("}\n")
    print("partitions : ok")


def compose_sonara(tr, off, nom):
    s = SONARA[nom]
    style = s["style"]
    for bar in range(32):
        b = off + bar
        root, q = s["racines"][bar % 8], s["types"][bar % 8]
        accord = [root + iv for iv in q]
        fort = bar >= 16
        tr.nappe(tr.t(b), accord + [root + 12], tr.beat * 4, 1.0 if fort else 0.8, 2200 if fort else 1200)
        for k in range(4):
            if style != "brise":
                tr.gros(tr.t(b, k * 4), 0.95)
                tr.hat(tr.t(b, k * 4 + 2), 0.8, True)
            if k % 2 == 1:
                tr.snare(tr.t(b, k * 4), 0.8)
        if style == "brise":
            for k in (0, 10):
                tr.gros(tr.t(b, k), 1.0)
            for k in (7, 9, 15):
                tr.snare(tr.t(b, k), 0.22)
        for k in range(16):
            if style != "calme" or fort:
                tr.hat(tr.t(b, k), 0.45 if k % 2 == 0 else 0.25)
        if style == "calme":
            for k, iv in ((0, 0), (6, 0), (8, 7), (14, 12)):
                tr.ronde(tr.t(b, k), root - 24 + iv, tr.step * 2.6)
        elif style == "pompe":
            for k in range(16):
                if k % 4:
                    tr.ronde(tr.t(b, k), root - 24 + (12 if k % 4 == 3 else 0), tr.step * 0.9, 0.9)
        else:
            for k, iv, d in ((0, 0, 6), (6, 0, 3), (10, 7, 3), (13, 12, 3)):
                tr.ronde(tr.t(b, k), root - 24 + iv, tr.step * d * 0.95, 1.1)
        for k in range(8 if style == "calme" and not fort else 16):
            pas = 2 if style == "calme" and not fort else 1
            tr.perle(tr.t(b, k * pas), accord[k % 3] + 12 + 12 * ((k // 3) % 2), 0.8)
        if bar % 8 == 7:
            tr.fill(b)
        if bar in (0, 16):
            tr.crash(tr.t(b))
    tr.riser(off + 14, 8)
    for t, note, dur in chant_sonara(nom):
        # Le même calcul de temps que le jeu : chaque note tombe exactement sur la route.
        tr.chante(tr.t(off) + t * tr.beat, note, dur * tr.beat * 0.92)


# ------------------------------------------------------------------ karts : fanfare de fête foraine, ska et marimba
class Fanfare(Tracker):
    """Basse qui rebondit, orgue à contretemps, marimba, trompettes et sifflet : la bonne humeur d'une fête foraine."""

    def orgue(self, time, notes, dur, g=1.0):
        m = int(dur * RATE)
        s = sum(osc("sine", float(midi(n)) * k, m) * a for n in notes for k, a in ((1, 1.0), (2, 0.6), (3, 0.35), (4, 0.2)))
        add_at(self.arp, time, s * env_adsr(m, 0.004, 0.03, 0.8, 0.03) * 0.045 * g)

    def marimba(self, time, note, g=1.0):
        m = int(0.4 * RATE)
        f = float(midi(note))
        s = osc("sine", f, m) * env_exp(m, 9) + osc("sine", f * 3.9, m) * env_exp(m, 28) * 0.35 + osc("sine", f * 9.2, m) * env_exp(m, 60) * 0.12
        add_at(self.lead2, time, s * 0.2 * g)

    def cuivre(self, time, note, dur, g=1.0):
        m = int(max(dur, 0.1) * RATE)
        tt = np.arange(m) / RATE
        f = float(midi(note)) * (1 - 0.03 * np.exp(-tt * 40)) * (1 + 0.006 * np.sin(2 * np.pi * 5.8 * tt) * np.clip((tt - 0.18) * 5, 0, 1))
        s = osc("saw", f, m) + osc("saw", f * 1.004, m) * 0.7
        s = filt(s, "lp", 900 + 3200 * np.clip(tt * 25, 0, 1) * np.exp(-tt * 2.5), 1.2)
        add_at(self.lead, time, s * env_adsr(m, 0.012, 0.08, 0.75, min(0.05, dur / 3)) * 0.17 * g)

    def sifflet(self, time, note, dur, g=1.0):
        m = int(max(dur, 0.1) * RATE)
        tt = np.arange(m) / RATE
        f = float(midi(note)) * (1 + 0.009 * np.sin(2 * np.pi * 6 * tt) * np.clip((tt - 0.1) * 6, 0, 1))
        add_at(self.fx, time, (osc("sine", f, m) + filt(noise(m), "bp", float(midi(note)), 4.0) * 0.1) * env_adsr(m, 0.02, 0.05, 0.85, 0.05) * 0.16 * g)

    def rebond(self, time, note, dur, g=1.0):
        m = int(dur * RATE)
        tt = np.arange(m) / RATE
        f = float(midi(note))
        s = osc("sine", f, m) + filt(osc("saw", f, m), "lp", 250 + 1500 * np.exp(-tt * 20), 1.5) * 0.6
        add_at(self.bass, time, s * env_adsr(m, 0.003, 0.06, 0.6, 0.03) * 0.42 * g)

    def render(self, verb=0.1):
        echo = delay(self.lead, self.beat * 0.75, 0.2, 0.25)
        centre = self.drums * 0.72 + self.bass
        left = centre + self.arp * 1.0 + self.lead2 * 0.5 + echo * 0.8 + self.fx * 0.9
        right = centre + self.arp * 0.6 + self.lead2 * 1.0 + echo * 0.8 + self.fx * 0.7
        left, right = reverb(left, verb, 0.8, 6000), reverb(right, verb, 0.86, 6000)
        n = int(self.length * RATE)
        return drive(left[n:2 * n], 1.2), drive(right[n:2 * n], 1.2)


# Plage et bonbons : ré majeur, 156 BPM. Deux thèmes de huit mesures.
KART_ACC = [(50, MAJ), (59, MIN), (55, MAJ), (57, MAJ), (50, MAJ), (54, MIN), (55, MAJ), (57, MAJ),
            (55, MAJ), (57, MAJ), (54, MIN), (59, MIN), (52, MIN), (57, MAJ), (50, MAJ), (57, MAJ)]
KART_A = [(74, .5), (78, .5), (None, .5), (81, 1), (78, .5), (81, 1), (83, 1.5), (81, .5), (78, 1), (74, 1),
          (79, .5), (83, .5), (None, .5), (86, 1), (83, .5), (79, 1), (81, 1), (85, .5), (83, .5), (81, 2),
          (78, .5), (81, .5), (None, .5), (86, 1), (81, .5), (78, 1), (85, 1.5), (81, .5), (78, 1), (76, 1),
          (74, .5), (76, .5), (79, 1), (83, 1), (81, 1), (79, .5), (78, .5), (76, 1), (73, 2)]
KART_B = [(86, 1.5), (83, .5), (79, 1), (83, 1), (85, 1.5), (81, .5), (76, 1), (81, 1),
          (81, .5), (85, .5), (81, .5), (78, .5), (81, 2), (83, .5), (86, .5), (83, .5), (78, .5), (83, 2),
          (79, 1), (83, 1), (88, 1), (86, 1), (85, .5), (83, .5), (81, 1), (79, 1), (76, 1),
          (78, .5), (79, .5), (81, .5), (83, .5), (86, 2), (85, .5), (83, .5), (81, .5), (79, .5), (76, 1), (73, 1)]
# Volcan et lanternes : si mineur, 166 BPM, plus nerveux.
NUIT_ACC = [(59, MIN), (59, MIN), (55, MAJ), (57, MAJ), (59, MIN), (52, MIN), (54, MAJ), (54, MAJ),
            (55, MAJ), (57, MAJ), (59, MIN), (59, MIN), (52, MIN), (55, MAJ), (54, MAJ), (54, MAJ)]
NUIT_A = [(71, .5), (74, .5), (78, 1), (76, .5), (74, .5), (76, 1), (78, 1.5), (74, .5), (71, 2),
          (79, .5), (78, .5), (74, 1), (79, .5), (81, .5), (83, 1), (81, 1.5), (79, .5), (76, 2),
          (78, .5), (83, .5), (81, .5), (78, .5), (74, 1), (76, 1), (79, 1), (76, .5), (71, .5), (76, 2),
          (78, .5), (82, .5), (85, 1), (82, .5), (78, .5), (76, 1), (78, 3), (None, 1)]
NUIT_B = [(86, 1), (83, .5), (79, .5), (83, 1), (86, 1), (85, 1), (81, .5), (76, .5), (81, 1), (85, 1),
          (83, .5), (85, .5), (86, 1), (90, 1), (86, 1), (85, .5), (83, .5), (78, 1), (83, 2),
          (88, 1), (86, .5), (83, .5), (79, 1), (83, 1), (86, .5), (83, .5), (79, .5), (74, .5), (79, 2),
          (78, 1), (82, 1), (85, 1), (88, 1), (90, 2), (85, .5), (82, .5), (78, 1)]


def compose_kart(tr, off, nuit):
    acc, th_a, th_b = (NUIT_ACC, NUIT_A, NUIT_B) if nuit else (KART_ACC, KART_A, KART_B)
    for bar in range(32):
        b = off + bar
        root, q = acc[bar % 16]
        fort = bar >= 8
        for t in range(4):
            tr.kick(tr.t(b, t * 4), 0.75 if fort or t % 2 == 0 else 0.0)
            if t % 2 == 1:
                tr.snare(tr.t(b, t * 4), 0.7)
            tr.hat(tr.t(b, t * 4), 0.4)
            tr.hat(tr.t(b, t * 4 + 2), 0.9, long_=t == 3)
            tr.orgue(tr.t(b, t * 4 + 2), [root + 12 + i for i in q], tr.step * 1.4, 1.1 if fort else 0.8)
            tr.rebond(tr.t(b, t * 4), root - 12 + (0, 7, 12, 7)[t], tr.beat * 0.7)
            if nuit or t == 3:
                tr.rebond(tr.t(b, t * 4 + 2), root - 12 + (0, 12, 7, 10 if q == MIN else 9)[t], tr.beat * 0.4, 0.8)
        for i in range(8 if fort else 4):
            iv = (q + (12, 7, 12, q[1], 0, 7))[i % 8] if fort else (q + (12,))[i]
            tr.marimba(tr.t(b, i * (2 if fort else 4)), root + 24 + iv, 0.55)
        if bar % 8 == 7:
            tr.fill(b)
        if bar % 8 == 0:
            tr.crash(tr.t(b), 0.6)

    def joue(fn, bar, notes, g=1.0, trans=0):
        beat = 0.0
        for note, d in notes:
            if note is not None:
                fn(tr.t(off + bar) + beat * tr.beat, note + trans, d * tr.beat * 0.85, g)
            beat += d
        assert abs(beat - 32) < 1e-6, (bar, beat)

    joue(tr.sifflet, 0, th_a)
    joue(tr.cuivre, 8, th_b, 0.9)
    joue(tr.cuivre, 16, th_a, 1.0)
    joue(tr.sifflet, 16, th_a, 0.5, 12)
    joue(tr.cuivre, 24, th_b, 1.0)
    joue(tr.cuivre, 24, th_b, 0.4, -12)


if __name__ == "__main__":
    if sys.argv[1:] == ["partitions"]:
        ecrire_partitions()
        sys.exit()
    # « python tools/make_music.py affiche affiche_boss » ne refait que ces morceaux.
    choix = sys.argv[1:]
    np.random.seed(9)
    os.makedirs(OUT, exist_ok=True)
    for name, bpm, bars, fn, verb in (
        ("titre", 116, 8, compose_title, 0.2),
        ("combat", 152, 16, compose_combat, 0.1),
        ("boss", 172, 16, compose_boss, 0.08),
        ("course", 166, 16, compose_course, 0.08),
    ):
        if choix and name not in choix:
            continue
        tr = Tracker(bpm, bars)
        twice(tr, fn)
        left, right = tr.render(verb)
        save_wav(os.path.join(OUT, name + ".wav"), left, right, 0.88)
        print("musique", name, "%.1f s" % (len(left) / RATE))
    for name, bpm, bars, beats, fn in (("feerie", 168, 32, 3, compose_feerie), ("feerie_boss", 150, 16, 4, compose_dragon)):
        if choix and name not in choix:
            continue
        fe = Feerique(bpm, bars, beats)
        twice(fe, fn)
        left, right = fe.render()
        save_wav(os.path.join(OUT, name + ".wav"), left, right, 0.88)
        print("musique", name, "%.1f s" % (len(left) / RATE))
    for name, bpm, bars, fn in (("affiche", 148, 32, compose_affiche), ("affiche_nuit", 118, 24, compose_nuit), ("affiche_boss", 184, 32, compose_zenith)):
        if choix and name not in choix:
            continue
        sw = Swing(bpm, bars, 4, 0.6 if bpm > 170 else 0.65)
        twice(sw, fn)
        left, right = sw.render()
        save_wav(os.path.join(OUT, name + ".wav"), left, right, 0.88)
        print("musique", name, "%.1f s" % (len(left) / RATE))
    for name in SONARA:
        if choix and name not in choix:
            continue
        on = Onde(SONARA[name]["bpm"], 32)
        twice(on, lambda tr, off: compose_sonara(tr, off, name))
        left, right = on.render()
        save_wav(os.path.join(OUT, name + ".wav"), left, right, 0.88)
        print("musique", name, "%.1f s" % (len(left) / RATE))
    for name, bpm, nuit in (("kart", 156, False), ("kart_nuit", 166, True)):
        if choix and name not in choix:
            continue
        fa = Fanfare(bpm, 32)
        twice(fa, lambda tr, off: compose_kart(tr, off, nuit))
        left, right = fa.render()
        save_wav(os.path.join(OUT, name + ".wav"), left, right, 0.88)
        print("musique", name, "%.1f s" % (len(left) / RATE))
