"""Compose les musiques de Nova Strike dans un style rétro (Amiga / consoles 16 bits).

Utilisation : python tools/make_music.py
Produit assets/music/titre.wav, combat.wav, boss.wav et course.wav (stéréo 44,1 kHz, boucles sans coupure).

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
                       noise, osc, pulse, reverb, save_wav)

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


if __name__ == "__main__":
    np.random.seed(9)
    os.makedirs(OUT, exist_ok=True)
    for name, bpm, bars, fn, verb in (
        ("titre", 116, 8, compose_title, 0.2),
        ("combat", 152, 16, compose_combat, 0.1),
        ("boss", 172, 16, compose_boss, 0.08),
        ("course", 166, 16, compose_course, 0.08),
    ):
        tr = Tracker(bpm, bars)
        twice(tr, fn)
        left, right = tr.render(verb)
        save_wav(os.path.join(OUT, name + ".wav"), left, right, 0.88)
        print("musique", name, "%.1f s" % (len(left) / RATE))
