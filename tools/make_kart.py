"""Musiques et bruitages de la Coupe des karts, en pleine qualité (44,1 kHz, 16 bits, sans effet rétro).

Appelé par make_sfx.py (bruitages) et make_music.py (musiques) ; tout est fabriqué ici, aucun fichier extérieur.
Seul : python tools/make_kart.py            (tout)
       python tools/make_kart.py kart_nuit  (un morceau)
       python tools/make_kart.py sons       (les bruitages)
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from audio_dsp import RATE, add_at, drive, env_adsr, env_exp, filt, midi, osc, pulse, reverb, save_wav  # noqa: E402
from kart_airs import AIRS  # noqa: E402

ICI = os.path.dirname(os.path.abspath(__file__))
SFX = os.path.join(ICI, "..", "assets", "sfx")
MUS = os.path.join(ICI, "..", "assets", "music")
rng = np.random.default_rng(27)


def bruit(n):
    return rng.uniform(-1, 1, n)


def temps(n):
    return np.arange(n) / RATE


def corde(f, dur, clair=0.5, tenue=0.996):
    """Corde pincée (Karplus-Strong) calculée période par période, puis accordée exactement."""
    n = int(dur * RATE)
    p = max(8, int(round(RATE / f)))
    b = bruit(p)
    b = (1 - clair) * (b + np.roll(b, 1) + np.roll(b, 2)) / 3 + clair * b
    blocs = []
    for _ in range(n // p + 2):
        blocs.append(b)
        b = tenue * (0.5 * b + 0.5 * np.roll(b, 1))
    y = np.concatenate(blocs)
    # La moyenne retarde d'un demi-échantillon : période réelle p + 0,5.
    pas = f * (p + 0.5) / RATE
    y = np.interp(np.arange(n) * pas, np.arange(len(y)), y)
    y[-min(n, 400):] *= np.linspace(1, 0, min(n, 400))
    return y - y.mean()


# ================================================================== musique
class Groupe:
    """Un petit orchestre : chaque son est calculé une fois puis recopié, placé à gauche ou à droite."""

    def __init__(self, bpm, mesures, swing=0.5):
        self.beat = 60.0 / bpm
        self.swing = swing
        self.length = mesures * 4 * self.beat
        n = int(self.length * 2 * RATE) + RATE * 4
        self.g, self.d = np.zeros(n), np.zeros(n)
        self.vg, self.vd = np.zeros(n), np.zeros(n)
        self.cache = {}

    def t(self, mesure, temps_=0.0):
        e = int(np.floor(temps_ + 1e-9))
        f = temps_ - e
        f = f / 0.5 * self.swing if f <= 0.5 else self.swing + (f - 0.5) / 0.5 * (1 - self.swing)
        return (mesure * 4 + e + f) * self.beat

    def pose(self, quand, s, vol, pan=0.5, salle=0.2):
        a, b = np.cos(pan * np.pi / 2) * vol, np.sin(pan * np.pi / 2) * vol
        add_at(self.g, quand, s * a)
        add_at(self.d, quand, s * b)
        if salle > 0:
            add_at(self.vg, quand, s * a * salle)
            add_at(self.vd, quand, s * b * salle)

    def son(self, nom, *args):
        cle = (nom,) + args
        if cle not in self.cache:
            self.cache[cle] = getattr(self, "_" + nom)(*args)
        return self.cache[cle]

    def rendu(self):
        n = int(self.length * RATE)
        vg = reverb(filt(self.vg, "hp", 220), 1.0, 1.15, 5200)
        vd = reverb(filt(self.vd, "hp", 220), 1.0, 1.23, 5200)
        g, d = (self.g + vg)[n:2 * n], (self.d + vd)[n:2 * n]
        # Compression douce commune, puis limite sans écrêtage dur.
        e = filt(np.maximum(np.abs(g), np.abs(d)), "lp", 9)
        e = np.maximum(e, 1e-4)
        ref = np.percentile(e, 70)
        gain = np.minimum(1.0, (ref / e) ** 0.35)
        g, d = g * gain, d * gain
        m = np.percentile(np.abs(np.concatenate([g, d])), 99.7)
        return np.tanh(g / m * 0.85), np.tanh(d / m * 0.85)

    # ------------------------------------------------ batterie
    def _caisse(self):
        n = int(0.32 * RATE)
        t = temps(n)
        s = osc("sine", 47 + 120 * np.exp(-t * 38), n) * np.exp(-t * 11)
        return np.tanh((s + filt(bruit(n), "lp", 3500) * np.exp(-t * 260) * 0.5) * 1.6)

    def _claire(self):
        n = int(0.28 * RATE)
        t = temps(n)
        corps = (osc("sine", 185 + 60 * np.exp(-t * 60), n) + osc("sine", 331, n) * 0.5) * np.exp(-t * 26)
        return corps * 0.7 + filt(bruit(n), "hp", 1400) * np.exp(-t * 17) * 0.55 + filt(bruit(n), "bp", 5200, 0.8) * np.exp(-t * 30) * 0.5

    def _clap(self):
        n = int(0.25 * RATE)
        t = temps(n)
        e = sum(np.where(t >= q, np.exp(-(t - q) * 180), 0) for q in (0, 0.011, 0.023)) + np.where(t >= 0.03, np.exp(-(t - 0.03) * 22), 0)
        return filt(bruit(n), "bp", 1500, 0.9) * e

    def _charley(self, ouvert):
        n = int((0.3 if ouvert else 0.07) * RATE)
        t = temps(n)
        metal = sum(osc("square", f, n) for f in (3170, 4210, 5430, 6790, 8230)) * 0.12
        return filt(metal + bruit(n) * 0.7, "hp", 7600) * np.exp(-t * (13 if ouvert else 70))

    def _maracas(self):
        n = int(0.07 * RATE)
        t = temps(n)
        return filt(bruit(n), "bp", 6500, 0.7) * np.clip(t * 90, 0, 1) * np.exp(-t * 55)

    def _peau(self, note, dur, claque):
        n = int(dur * RATE)
        t = temps(n)
        f = float(midi(note))
        s = osc("sine", f * (1 + 0.35 * np.exp(-t * 45)), n) * np.exp(-t * 3.2 / dur) + osc("sine", f * 1.59, n) * np.exp(-t * 8 / dur) * 0.35
        return s + filt(bruit(n), "bp", 1800, 0.8) * np.exp(-t * 90) * claque

    def _cymbale(self):
        n = int(1.8 * RATE)
        t = temps(n)
        m = sum(osc("square", f, n) for f in (2417, 3331, 4873, 6121, 7919)) * 0.1
        return filt(m + bruit(n), "hp", 4500) * np.exp(-t * 2.6)

    def _enclume(self):
        n = int(0.6 * RATE)
        t = temps(n)
        return sum(osc("sine", f, n) * np.exp(-t * d) * a for f, d, a in ((1180, 7, 1), (1890, 9, .8), (3120, 13, .6), (4630, 18, .5))) * 0.4 + filt(bruit(n), "hp", 3000) * np.exp(-t * 120) * 0.5

    # ------------------------------------------------ instruments
    def _basse(self, note, dur, style):
        f = float(midi(note))
        n = int(dur * RATE)
        t = temps(n)
        if style == "tuba":
            s = osc("sine", f, n) + osc("sine", 2 * f, n) * 0.5 + osc("sine", 3 * f, n) * 0.28 + osc("sine", 4 * f, n) * 0.12
            return np.tanh(s * 1.1) * env_adsr(n, 0.02, 0.08, 0.75, min(0.06, dur / 3)) * 0.62
        if style == "synthe":
            s = osc("saw", f, n) + pulse(f * 1.003, n, 0.4) * 0.7
            s = filt(s, "lp", 220 + 1900 * np.exp(-t * 11), 1.6) + osc("sine", f, n) * 0.8
            return s * env_adsr(n, 0.004, 0.08, 0.7, min(0.05, dur / 3)) * 0.5
        s = corde(f, dur, 0.25 if style == "ronde" else 0.7, 0.998)
        s = filt(s, "lp", 900 if style == "ronde" else 2400) * 2.0 + osc("sine", f, n) * env_exp(n, 3.0) * 0.6
        return np.tanh(s * 1.3) * env_adsr(n, 0.003, 0.1, 0.8, min(0.05, dur / 3)) * 0.7

    def _guitare(self, notes, dur, etouffe):
        s = sum(corde(float(midi(q)), dur, 0.8, 0.985 if etouffe else 0.996) for q in notes)
        s = filt(filt(s, "hp", 260), "lp", 5200)
        n = len(s)
        return s * env_adsr(n, 0.002, 0.05, 0.9, min(0.03, dur / 3)) * 0.5

    def _saturee(self, notes, dur):
        n = int(dur * RATE)
        s = sum(corde(float(midi(q)) * k, dur, 0.9, 0.9985) for q in notes for k in (0.998, 1.003))
        s = np.tanh(filt(s, "hp", 110) * 3.2)
        # Haut-parleur d'ampli : médiums, rien au-dessus.
        s = filt(filt(s, "lp", 3600, 0.9), "bp", 1100, 0.35) * 0.9 + filt(s, "lp", 900) * 0.35
        return s * env_adsr(n, 0.003, 0.05, 0.95, min(0.05, dur / 3)) * 0.8

    def _solo(self, note, dur):
        """Guitare « surf » : corde saturée et trémolo de ressort."""
        n = int((dur + 0.12) * RATE)
        t = temps(n)
        f = float(midi(note))
        s = corde(f, dur + 0.12, 0.8, 0.9988) + osc("saw", f * (1 + 0.006 * np.sin(2 * np.pi * 5.6 * t) * np.clip(t * 5 - 0.6, 0, 1)), n) * 0.16
        s = np.tanh(s * 2.6) * (1 + 0.18 * np.sin(2 * np.pi * 7 * t))
        return filt(filt(s, "hp", 300), "lp", 4300, 1.0) * env_adsr(n, 0.003, 0.1, 0.75, 0.1) * 0.55

    def _acier(self, note, dur):
        """Tambour d'acier des plages."""
        n = int(max(dur, 0.55) * RATE)
        t = temps(n)
        f = float(midi(note))
        s = osc("sine", f * (1 + 0.004 * np.exp(-t * 20)), n) * np.exp(-t * 4.5) + osc("sine", f * 2.003, n) * np.exp(-t * 6.5) * 0.75
        s += osc("sine", f * 3.01, n) * np.exp(-t * 11) * 0.35 + osc("sine", f * 4.16, n) * np.exp(-t * 17) * 0.2 + filt(bruit(n), "bp", 2600, 1.0) * np.exp(-t * 140) * 0.3
        return s * (1 + 0.1 * np.sin(2 * np.pi * 7 * t)) * 0.5

    def _boite(self, note, dur):
        """Boîte à musique."""
        n = int(1.1 * RATE)
        t = temps(n)
        f = float(midi(note))
        return (osc("sine", f, n) * np.exp(-t * 4) + osc("sine", f * 2.76, n) * np.exp(-t * 9) * 0.4 + osc("sine", f * 5.4, n) * np.exp(-t * 22) * 0.25) * 0.5

    def _marimba(self, note, dur):
        n = int(0.45 * RATE)
        t = temps(n)
        f = float(midi(note))
        return (osc("sine", f, n) * np.exp(-t * 9) + osc("sine", f * 3.93, n) * np.exp(-t * 26) * 0.35 + osc("sine", f * 9.2, n) * np.exp(-t * 60) * 0.12) * 0.55

    def _cuivre(self, note, dur):
        n = int((dur + 0.05) * RATE)
        t = temps(n)
        f = float(midi(note)) * (1 - 0.025 * np.exp(-t * 35)) * (1 + 0.005 * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - 0.2) * 5, 0, 1))
        s = osc("saw", f, n) + osc("saw", f * 1.0035, n) * 0.8 + osc("saw", f * 0.9968, n) * 0.8
        s = filt(s, "lp", 700 + 3900 * np.clip(t * 22, 0, 1) * (0.45 + 0.55 * np.exp(-t * 5)), 0.9)
        return s * env_adsr(n, 0.018, 0.08, 0.78, min(0.08, dur / 2)) * 0.26

    def _clarinette(self, note, dur):
        n = int((dur + 0.04) * RATE)
        t = temps(n)
        f = float(midi(note)) * (1 + 0.004 * np.sin(2 * np.pi * 5 * t) * np.clip((t - 0.15) * 5, 0, 1))
        s = osc("sine", f, n) + osc("sine", 3 * f, n) * 0.42 + osc("sine", 5 * f, n) * 0.2 + osc("sine", 7 * f, n) * 0.09 + osc("sine", 2 * f, n) * 0.05
        return (s + filt(bruit(n), "bp", 2500, 1.0) * 0.03) * env_adsr(n, 0.025, 0.05, 0.85, 0.05) * 0.36

    def _flute(self, note, dur):
        """Flûte de bambou : souffle, attaque qui glisse, vibrato lent."""
        n = int((dur + 0.08) * RATE)
        t = temps(n)
        f0 = float(midi(note))
        f = f0 * (1 - 0.045 * np.exp(-t * 28)) * (1 + 0.011 * np.sin(2 * np.pi * 5 * t) * np.clip((t - 0.2) * 3, 0, 1))
        s = osc("sine", f, n) + osc("sine", 2 * f, n) * 0.3 + osc("sine", 3 * f, n) * 0.1
        return (s + filt(bruit(n), "bp", f0 * 1.5, 1.5) * (0.12 + 0.5 * np.exp(-t * 30))) * env_adsr(n, 0.03, 0.1, 0.85, 0.09) * 0.42

    def _koto(self, note, dur):
        s = corde(float(midi(note)), 1.3, 0.85, 0.9975)
        return filt(s, "hp", 180) * np.exp(-temps(len(s)) * 2.0) * 0.95

    def _nappe(self, notes, dur, clair):
        n = int((dur + 0.4) * RATE)
        s = sum(osc("saw", float(midi(q)) * k, n) for q in notes for k in (0.994, 1.0, 1.0063))
        return filt(s, "lp", clair) * env_adsr(n, 0.12, 0.2, 0.85, 0.4) * 0.045

    # ------------------------------------------------ circuits 5 à 14
    def _banjo(self, note, dur):
        s = corde(float(midi(note)), 0.7, 1.0, 0.992)
        return filt(filt(s, "hp", 350), "bp", 1700, 0.35) * np.exp(-temps(len(s)) * 6) * 1.3

    def _violon(self, note, dur):
        """Deux archets : dents de scie adoucies, caisse en bois, vibrato qui s'installe."""
        n = int((dur + 0.08) * RATE)
        t = temps(n)
        s = np.zeros(n)
        for k, v in ((1.0, 5.6), (1.0042, 6.1), (0.9965, 5.1)):
            f = float(midi(note)) * k * (1 - 0.02 * np.exp(-t * 30)) * (1 + 0.008 * np.sin(2 * np.pi * v * t) * np.clip((t - 0.12) * 5, 0, 1))
            s += osc("saw", f, n)
        s = filt(s, "lp", 4200, 0.7) * 0.5 + filt(s, "bp", 480, 1.2) * 0.35 + filt(s, "bp", 2900, 1.5) * 0.25
        return s * env_adsr(n, 0.035, 0.08, 0.85, min(0.1, dur / 2)) * 0.24

    def _sifflet(self, note, dur):
        n = int((dur + 0.05) * RATE)
        t = temps(n)
        f = float(midi(note)) * (1 - 0.06 * np.exp(-t * 26)) * (1 + 0.009 * np.sin(2 * np.pi * 6 * t) * np.clip((t - 0.15) * 4, 0, 1))
        return (osc("sine", f, n) + filt(bruit(n), "bp", float(midi(note)), 6.0) * 0.25) * env_adsr(n, 0.03, 0.05, 0.9, 0.06) * 0.42

    def _orgue(self, note, dur):
        """Orgue de barbarie : tuyaux désaccordés d'un cheveu et soufflet qui tremble."""
        if isinstance(note, tuple):
            return sum(self._orgue(q, dur) for q in note) * 0.6
        n = int((dur + 0.04) * RATE)
        t = temps(n)
        f = float(midi(note))
        s = sum(osc("sine", f * h * k, n) * a for h, a in ((1, 1), (2, .55), (3, .32), (4, .2), (6, .08)) for k in (0.9985, 1.002))
        return s * (1 + 0.14 * np.sin(2 * np.pi * 7 * t)) * env_adsr(n, 0.014, 0.03, 0.92, 0.04) * 0.2

    def _clavecin(self, note, dur):
        if isinstance(note, tuple):
            return sum(self._clavecin(q, dur) for q in note) * 0.7
        f = float(midi(note))
        n = int(max(dur, 0.5) * RATE)
        s = corde(f, n / RATE, 1.0, 0.996) + corde(f * 2, n / RATE, 1.0, 0.994) * 0.5
        return filt(s[:n], "hp", 400) * np.exp(-temps(len(s[:n])) * 3.0) * 0.6

    def _theremine(self, note, dur):
        n = int((dur + 0.1) * RATE)
        t = temps(n)
        f = float(midi(note)) * (1 - 0.11 * np.exp(-t * 14)) * (1 + 0.018 * np.sin(2 * np.pi * 6.2 * t) * np.clip(t * 4, 0, 1))
        s = osc("sine", f, n) + osc("sine", 2 * f, n) * 0.22 + osc("sine", 3 * f, n) * 0.1
        return s * env_adsr(n, 0.06, 0.08, 0.9, 0.12) * 0.42

    def _pianet(self, note, dur):
        """Piano d'enfant : lames de métal frappées par des marteaux de plastique."""
        if isinstance(note, tuple):
            return sum(self._pianet(q, dur) for q in note) * 0.7
        n = int(0.9 * RATE)
        t = temps(n)
        f = float(midi(note))
        s = osc("sine", f, n) * np.exp(-t * 5) + osc("sine", f * 2.0, n) * np.exp(-t * 8) * 0.4 + osc("sine", f * 3.93, n) * np.exp(-t * 16) * 0.35
        return (s + filt(bruit(n), "bp", 3000, 1.0) * np.exp(-t * 180) * 0.5) * 0.5

    def _mirliton(self, note, dur):
        n = int((dur + 0.04) * RATE)
        t = temps(n)
        f = float(midi(note)) * (1 - 0.05 * np.exp(-t * 20)) * (1 + 0.012 * np.sin(2 * np.pi * 5.5 * t))
        s = pulse(f, n, 0.3) + osc("saw", f, n) * 0.6
        s = filt(s, "bp", 1500, 0.7) + filt(s, "bp", 3100, 1.4) * 0.6
        return np.tanh(s * 1.6) * env_adsr(n, 0.02, 0.05, 0.9, 0.05) * 0.3

    def _nappeur(self, note, dur):
        """Voix électronique douce des circuits de la mer et de la lune."""
        n = int((dur + 0.18) * RATE)
        t = temps(n)
        f = float(midi(note)) * (1 + 0.006 * np.sin(2 * np.pi * 5 * t) * np.clip((t - 0.15) * 4, 0, 1))
        s = osc("saw", f * 0.996, n) + osc("saw", f * 1.004, n) + pulse(f, n, 0.5) * 0.5
        return filt(s, "lp", 900 + 2600 * np.exp(-t * 3.5), 1.3) * env_adsr(n, 0.012, 0.12, 0.75, 0.18) * 0.24

    def _synthe_a(self, note, dur):
        n = int(0.22 * RATE)
        t = temps(n)
        return filt(pulse(float(midi(note)), n, 0.35), "lp", 500 + 4200 * np.exp(-t * 22), 1.8) * np.exp(-t * 14) * 0.6

    def _cloches(self, note, dur):
        return cloche(float(midi(note)), 1.8, 2.2) * 0.4

    def _grelots(self):
        n = int(0.16 * RATE)
        t = temps(n)
        m = sum(osc("sine", f, n) for f in (5210, 6130, 7040, 8350, 9470)) * 0.16
        return (m + filt(bruit(n), "bp", 7500, 1.0) * 0.4) * np.exp(-t * 26)

    def _cymbalette(self):
        n = int(0.4 * RATE)
        return filt(bruit(n) + sum(osc("square", f, n) for f in (3917, 5331, 6873)) * 0.15, "hp", 5200) * np.exp(-temps(n) * 11)

    def _fouet(self):
        n = int(0.3 * RATE)
        t = temps(n)
        return filt(bruit(n), "bp", 1200 + 5000 * np.clip(t / 0.09, 0, 1), 1.4) * np.where(t < 0.09, (t / 0.09) ** 3 * 0.5, np.exp(-(t - 0.09) * 45) * 1.6)

    def _bulles(self):
        return _bulles(0.4, 5, 500, 1300)


MAJ, MINE, SEPT = (0, 4, 7), (0, 3, 7), (0, 4, 7, 10)
_NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def accords(texte):
    r = []
    for a in texte.split():
        base = _NOTES[a[0]]
        reste = a[1:]
        if reste[:1] in "#b" and reste:
            base += 1 if reste[0] == "#" else -1
            reste = reste[1:]
        r.append((48 + base if base < 8 else 36 + base, MINE if reste == "m" else (SEPT if reste == "7" else MAJ)))
    assert len(r) == 8, texte
    return r


def chant(texte):
    """« D5 1 | - .5 » : note puis durée en temps ; chaque mesure (|) doit faire quatre temps."""
    notes = []
    mesures = texte.split("|")
    assert len(mesures) == 8, len(mesures)
    for m in mesures:
        x = m.split()
        total = 0.0
        for nom, d in zip(x[::2], x[1::2]):
            d = float(d)
            total += d
            if nom == "-":
                notes.append((None, d))
            else:
                alt = 1 if "#" in nom else (-1 if "b" in nom else 0)
                notes.append((12 * (int(nom[-1]) + 1) + _NOTES[nom[0]] + alt, d))
        assert abs(total - 4) < 1e-9, m
    return notes


# Chaque circuit : trois thèmes de huit mesures (A, B, C), joués A B A C B.
MORCEAUX = {
    "kart": {"bpm": 156, "swing": 0.5, "acc": {
        "A": "D Bm G A D F#m G A", "B": "G A F#m Bm Em A D A", "C": "Bm F#m G D Em G A A"}, "chant": {
        "A": "D5 .5 F#5 .5 - .5 A5 1 F#5 .5 A5 1 | B5 1.5 A5 .5 F#5 1 D5 1 | G5 .5 B5 .5 - .5 D6 1 B5 .5 G5 1 | A5 1 C#6 .5 B5 .5 A5 2 | F#5 .5 A5 .5 - .5 D6 1 A5 .5 F#5 1 | C#6 1.5 A5 .5 F#5 1 E5 1 | D5 .5 E5 .5 G5 1 B5 1 A5 1 | G5 .5 F#5 .5 E5 1 C#5 2",
        "B": "D6 1.5 B5 .5 G5 1 B5 1 | C#6 1.5 A5 .5 E5 1 A5 1 | A5 .5 C#6 .5 A5 .5 F#5 .5 A5 2 | B5 .5 D6 .5 B5 .5 F#5 .5 B5 2 | G5 1 B5 1 E6 1 D6 1 | C#6 .5 B5 .5 A5 1 G5 1 E5 1 | F#5 .5 G5 .5 A5 .5 B5 .5 D6 2 | C#6 .5 B5 .5 A5 .5 G5 .5 E5 1 C#5 1",
        "C": "F#6 1 D6 .5 B5 .5 D6 2 | E6 1 C#6 .5 A5 .5 C#6 2 | D6 .5 B5 .5 G5 .5 B5 .5 D6 1 G6 1 | F#6 1 D6 1 A5 2 | G5 .5 B5 .5 E6 .5 D6 .5 B5 1 G5 1 | B5 .5 D6 .5 G6 .5 F#6 .5 D6 1 B5 1 | C#6 1 E6 1 A6 1 G6 1 | E6 .5 C#6 .5 A5 .5 G5 .5 A5 2"}},
    "kart_bonbon": {"bpm": 146, "swing": 0.62, "acc": {
        "A": "F Dm Gm C7 F D7 Gm F", "B": "Bb C Am Dm Gm C7 F F", "C": "Db Eb F F Bb C Dm C7"}, "chant": {
        "A": "C5 .5 F5 .5 A5 1 G5 .5 F5 .5 A5 1 | F5 .5 A5 .5 D6 1 C6 .5 A5 .5 F5 1 | G5 .5 Bb5 .5 D6 1 Bb5 .5 G5 .5 Bb5 1 | C6 .5 Bb5 .5 G5 .5 E5 .5 G5 2 | A5 1 A5 .5 C6 .5 F6 1 C6 1 | A5 .5 F#5 .5 A5 1 D6 1 C6 1 | Bb5 .5 D6 .5 Bb5 .5 G5 .5 E5 1 G5 1 | F5 1 A5 .5 C6 .5 F5 2",
        "B": "D6 1.5 Bb5 .5 F5 1 Bb5 1 | E6 1.5 C6 .5 G5 1 C6 1 | C6 .5 A5 .5 E5 .5 A5 .5 C6 2 | D6 .5 C6 .5 A5 .5 F5 .5 D5 1 F5 1 | G5 .5 A5 .5 Bb5 .5 C6 .5 D6 1 G6 1 | E6 1 C6 1 Bb5 .5 G5 .5 E5 1 | F5 .5 A5 .5 C6 .5 A5 .5 F6 2 | - 1 C6 .5 C6 .5 C6 1 - 1",
        "C": "F5 1 Ab5 1 Db6 2 | G5 1 Bb5 1 Eb6 2 | F6 .5 C6 .5 A5 .5 C6 .5 F5 2 | A5 .5 C6 .5 A5 .5 F5 .5 C5 2 | D6 1 F6 .5 D6 .5 Bb5 2 | E6 1 G6 .5 E6 .5 C6 2 | F6 .5 E6 .5 D6 .5 C6 .5 A5 1 D6 1 | C6 .5 Bb5 .5 G5 .5 E5 .5 C5 2"}},
    "kart_volcan": {"bpm": 172, "swing": 0.5, "acc": {
        "A": "Em Em C D Em G B B", "B": "C D Em Em C D B B", "C": "Am Am Em Em F F B B"}, "chant": {
        "A": "E5 .5 E5 .5 G5 .5 B5 .5 A5 .5 G5 .5 F#5 1 | E5 .5 G5 .5 B5 1 E6 1 D6 1 | C6 .5 B5 .5 G5 .5 E5 .5 G5 1 C6 1 | A5 .5 B5 .5 A5 .5 F#5 .5 D5 1 F#5 1 | E5 .5 E5 .5 G5 .5 B5 .5 A5 .5 G5 .5 B5 1 | D6 1 B5 .5 G5 .5 D6 1 G6 1 | F#6 1 D#6 1 B5 1 A5 .5 F#5 .5 | B5 3 - 1",
        "B": "G6 1.5 E6 .5 C6 1 E6 1 | F#6 1.5 D6 .5 A5 1 D6 1 | E6 .5 F#6 .5 G6 .5 F#6 .5 E6 1 B5 1 | G5 .5 A5 .5 B5 1 E6 2 | E6 1 C6 .5 G5 .5 C6 1 E6 1 | D6 1 A5 .5 F#5 .5 A5 1 D6 1 | D#6 .5 B5 .5 F#5 .5 B5 .5 D#6 1 F#6 1 | B6 1 A6 .5 F#6 .5 D#6 1 B5 1",
        "C": "E6 .5 C6 .5 A5 .5 C6 .5 E6 .5 C6 .5 A5 .5 C6 .5 | A6 2 E6 2 | B5 .5 G5 .5 E5 .5 G5 .5 B5 .5 G5 .5 E5 .5 G5 .5 | E6 2 B5 2 | F6 .5 C6 .5 A5 .5 C6 .5 F6 .5 C6 .5 A5 .5 C6 .5 | A6 1 G6 1 F6 1 C6 1 | D#6 .5 F#6 .5 B5 .5 F#6 .5 D#6 .5 F#6 .5 B5 .5 F#6 .5 | B5 1 C6 .5 C#6 .5 D6 1 D#6 1"}},
    "kart_nuit": {"bpm": 164, "swing": 0.5, "acc": {
        "A": "Bm Bm G A Bm Em F# F#", "B": "G A Bm Bm Em G F# F#", "C": "Bm Bm G G Em Em F# F#"}, "chant": {
        "A": "B4 .5 D5 .5 F#5 1 E5 .5 D5 .5 E5 1 | F#5 1.5 D5 .5 B4 2 | G5 .5 F#5 .5 D5 1 G5 .5 A5 .5 B5 1 | A5 1.5 G5 .5 E5 2 | F#5 .5 B5 .5 A5 .5 F#5 .5 D5 1 E5 1 | G5 1 E5 .5 B4 .5 E5 2 | F#5 .5 A#5 .5 C#6 1 A#5 .5 F#5 .5 E5 1 | F#5 3 - 1",
        "B": "D6 1 B5 .5 G5 .5 B5 1 D6 1 | C#6 1 A5 .5 E5 .5 A5 1 C#6 1 | B5 .5 C#6 .5 D6 1 F#6 1 D6 1 | C#6 .5 B5 .5 F#5 1 B5 2 | E6 1 D6 .5 B5 .5 G5 1 B5 1 | D6 .5 B5 .5 G5 .5 D5 .5 G5 2 | F#5 1 A#5 1 C#6 1 E6 1 | F#6 2 C#6 .5 A#5 .5 F#5 1",
        "C": "F#6 2 B5 1 D6 1 | E6 1 D6 1 B5 2 | D6 2 G5 1 B5 1 | A5 1 B5 1 D6 2 | E6 2 B5 1 G5 1 | B5 1 D6 1 E6 2 | F#6 1.5 E6 .5 C#6 1 A#5 1 | C#6 1 F#5 1 - 2"}},
}

MORCEAUX.update(AIRS)


def echelle(m, accord, tout):
    """Les notes de l'accord (ou de la gamme) à partir de « bas », de plus en plus aiguës."""
    root, iv = accord
    base = [(root + k) % 12 for k in iv[:3]]
    if tout:
        ton, mode = m["gamme"]
        t = _NOTES[ton[0]] + {"#": 1, "b": -1}.get(ton[1:], 0)
        g = {(t + k) % 12 for k in mode}
        # L'accord a le dernier mot : une note étrangère remplace sa voisine de la gamme.
        for b in base:
            if b not in g:
                g -= {(b + 1) % 12, (b - 1) % 12} - set(base)
                g.add(b)
        base = g
    return [n for n in range(m["bas"] - 12, m["bas"] + 40) if n % 12 in base]


def chant_motifs(m, theme):
    notes = []
    for accord, lettre in zip(accords(m["acc"][theme]), m["forme"][theme]):
        x = m["motifs"][lettre].split()
        assert abs(sum(map(float, x[1::2])) - 4) < 1e-9, lettre
        ech = [n for n in echelle(m, accord, False) if n >= m["bas"] - 2]
        gam = echelle(m, accord, True)
        for b, d in zip(x[::2], x[1::2]):
            if b == "x":
                notes.append((None, float(d)))
                continue
            n = ech[int(b.rstrip("+-"))]
            if b[-1] == "+":
                n = min(q for q in gam if q > n)
            elif b[-1] == "-":
                n = max(q for q in gam if q < n)
            notes.append((n, float(d)))
    return notes


def _section(g, m, b, i, root, iv, theme, plein):
    """Rythmique décrite par la partition (champ « jeu »)."""
    j, beat = m["jeu"], g.beat
    hum = lambda: 0.85 + 0.3 * rng.random()  # noqa: E731
    deg = {0: 0, 3: iv[1], 5: iv[2], 8: 12}
    ech = [root + o + k for o in (0, 12, 24) for k in iv[:3]]
    if i == 0:
        g.pose(g.t(b), g.son("cymbale"), 0.2, 0.62, 0.3)
    fin = i == 7
    for t in j.get("caisse", ()):
        g.pose(g.t(b, t), g.son("caisse"), 0.62, 0.5, 0)
    for t, v in j.get("claire", ()):
        if v > 0.25 or plein:
            g.pose(g.t(b, t), g.son("claire"), v * hum(), 0.5, 0.2)
    for t in j.get("clap", ()):
        g.pose(g.t(b, t), g.son("clap"), 0.36, 0.5, 0.25)
    for t in j.get("cymbalette", ()):
        g.pose(g.t(b, t), g.son("cymbalette"), 0.2, 0.66, 0.2)
    for nom, v, p in (("charley", 0.24, 0.36), ("maracas", 0.24, 0.76), ("grelots", 0.34, 0.6)):
        if nom in j:
            for k in range(int(4 / j[nom])):
                t = k * j[nom]
                a = (True if j.get("contre") and t % 1 == 0.5 else fin and t == 3.5,) if nom == "charley" else ()
                g.pose(g.t(b, t), g.son(nom, *a), v * (1.0 if t % 1 == 0.5 else 0.6) * hum(), p, 0.06)
    for n, t, v in j.get("peaux", ()):
        g.pose(g.t(b, t), g.son("peau", n, 0.4, 0.4), v * hum(), 0.3 + (n % 5) * 0.1, 0.3)
    if fin:
        for k, t in enumerate((2.5, 3.0, 3.25, 3.5, 3.75)):
            g.pose(g.t(b, t), g.son("claire"), 0.2 + 0.06 * k, 0.5, 0.2)
    style, notes = j["basse"]
    for d, t, dur in notes:
        g.pose(g.t(b, t), g.son("basse", root - 12 + deg[d], round(dur * beat, 4), style), 0.56, 0.5, 0)
    if "accord" in j:
        nom, ts, dur, o, v = j["accord"]
        a = tuple(root + o + k for k in iv[:3])
        for t in ts:
            g.pose(g.t(b, t), g.son(nom, a, round(dur * beat, 4), True) if nom == "guitare" else g.son(nom, a, round(dur * beat, 4)), v * hum(), 0.3, 0.2)
    if "nappe" in j:
        g.pose(g.t(b), g.son("nappe", tuple(root + 12 + k for k in iv[:3]), round(beat * 3.7, 4), j["nappe"]), 0.9, 0.5, 0.5)
    if "arpege" in j and (plein or theme != "A"):
        nom, pas, motif, o, v = j["arpege"]
        for k in range(int(4 / pas)):
            g.pose(g.t(b, k * pas), g.son(nom, ech[motif[k % len(motif)]] + o - 12, 0.3), v * (1.2 if k % 4 == 0 else 1.0) * hum(), 0.3 + 0.4 * (k % 2), 0.3)
    if "coup" in j and i % 2 == 1:
        nom, ts, v = j["coup"][:3]
        for t in ts:
            g.pose(g.t(b, t), g.son(nom, root + j["coup"][3], 1.0) if len(j["coup"]) > 3 else g.son(nom), v, 0.6, 0.4)


def _joue(g, off, notes, nom, vol, pan=0.5, trans=0, lie=0.9, salle=0.3):
    b = 0.0
    for note, d in notes:
        if note is not None:
            g.pose(g.t(off, b), g.son(nom, note + trans, round(d * g.beat * lie, 4)), vol, pan, salle)
        b += d


def _tierce(notes, acc):
    """Seconde voix : la note de l'accord juste en dessous du chant."""
    r = []
    b = 0.0
    for note, d in notes:
        q = None
        if note is not None:
            root, iv = acc[min(int(b // 4), 7)]
            q = next((note - k for k in range(3, 10) if (note - k - root) % 12 in iv), None)
        r.append((q, d))
        b += d
    return r


def composer(nom):
    m = MORCEAUX[nom]
    g = Groupe(m["bpm"], 40, m["swing"])
    for tour in range(2):
        for bloc, theme in enumerate("ABACB"):
            off = tour * 40 + bloc * 8
            acc = accords(m["acc"][theme])
            plein = bloc >= 2
            if "motifs" in m:
                notes = chant_motifs(m, theme)
                for i, (root, iv) in enumerate(acc):
                    _section(g, m, off + i, i, root, iv, theme, plein)
                # Une voix : instrument, force, côté, transposition, rôle (0 chant, 1 seconde voix, 2 chant à la reprise).
                for nom_i, vol, pan, trans, role in m["voix"][theme]:
                    if role != 2 or plein:
                        _joue(g, off, _tierce(notes, acc) if role == 1 else notes, nom_i, vol, pan, trans, salle=0.35)
                continue
            notes = chant(m["chant"][theme])
            for i, (root, iv) in enumerate(acc):
                _rythme(g, nom, off + i, i, root, iv, theme, plein)
            _melodie(g, nom, off, notes, acc, theme, bloc)
    return g.rendu()


def _rythme(g, nom, b, i, root, iv, theme, plein):
    beat = g.beat
    caisse, claire, peau = g.son("caisse"), g.son("claire"), lambda n, v, t, p: g.pose(g.t(b, t), g.son("peau", n, 0.3, 0.5), v, p, 0.25)
    hum = lambda: 0.85 + 0.3 * rng.random()  # noqa: E731
    if i == 0:
        g.pose(g.t(b), g.son("cymbale"), 0.22, 0.62, 0.3)
    if i == 7:
        for k, t in enumerate((2.5, 3.0, 3.25, 3.5, 3.75)):
            g.pose(g.t(b, t), claire, 0.3 + 0.07 * k, 0.5, 0.2)
        peau(50, 0.5, 2.0, 0.35)
        peau(45, 0.5, 3.0, 0.65)
    if nom == "kart":
        # Soleil : contretemps de guitare, congas, maracas, basse ronde qui danse.
        for t in (0, 1, 2, 3):
            g.pose(g.t(b, t), caisse, 0.62 if t % 2 == 0 or plein else 0.4, 0.5, 0)
            g.pose(g.t(b, t + 0.5), g.son("guitare", tuple(root + 12 + k for k in iv), round(beat * 0.28, 4), True), 0.42 * hum(), 0.24, 0.15)
            g.pose(g.t(b, t + 0.5), g.son("charley", t == 3), 0.3 * hum(), 0.62, 0.05)
            for q in (0, 0.25, 0.5, 0.75):
                g.pose(g.t(b, t + q), g.son("maracas"), (0.26 if q == 0.5 else 0.13) * hum(), 0.78, 0.05)
        for t in (1, 3):
            g.pose(g.t(b, t), claire, 0.42, 0.5, 0.18)
        for n, t, v in ((62, 0.75, .3), (62, 1.5, .24), (57, 2.0, .34), (62, 2.75, .3), (57, 3.25, .26), (57, 3.5, .34)):
            peau(n, v * hum(), t, 0.3)
        for iv2, t, d in ((0, 0, .7), (7, 1, .4), (12, 1.5, .45), (0, 2, .7), (7, 3, .4), (iv[1], 3.5, .45)):
            g.pose(g.t(b, t), g.son("basse", root - 12 + iv2, round(d * beat, 4), "ronde"), 0.62, 0.5, 0)
        if plein:
            for k in range(8):
                g.pose(g.t(b, k * 0.5), g.son("marimba", root + 24 + (iv + (12, iv[2], iv[1], 12, 7))[k], 0.3), 0.2 * hum(), 0.72, 0.25)
    elif nom == "kart_bonbon":
        # Fanfare de jouets : tuba, pizzicatos, claps, boîte à musique.
        for t, iv2 in ((0, 0), (1, 7), (2, 0), (3, 7 if i % 2 == 0 else iv[1])):
            g.pose(g.t(b, t), g.son("basse", root - 12 + iv2, round(beat * 0.55, 4), "tuba"), 0.6, 0.45, 0.1)
            g.pose(g.t(b, t + 0.5), g.son("guitare", tuple(root + 12 + k for k in iv[:3]), round(beat * 0.25, 4), True), 0.4 * hum(), 0.7, 0.25)
            g.pose(g.t(b, t), g.son("charley", False), 0.17, 0.35, 0.05)
            g.pose(g.t(b, t + 0.5), g.son("charley", False), 0.3 * hum(), 0.35, 0.05)
        for t in (0, 2):
            g.pose(g.t(b, t), caisse, 0.6, 0.5, 0)
        for t in (1, 3):
            g.pose(g.t(b, t), g.son("clap") if plein else claire, 0.5 if plein else 0.34, 0.5, 0.25)
        if plein:
            for k in range(8):
                g.pose(g.t(b, k * 0.5), g.son("boite", root + 36 + (0, iv[1], iv[2], 12, iv[2], 12, iv[1], iv[2])[k], 0.3), 0.13 * hum(), 0.2 + 0.6 * (k % 2), 0.5)
    elif nom == "kart_volcan":
        # Rock de forge : guitares saturées au galop, enclume, batterie lourde.
        for t in (0, 0.75, 1.5, 2, 2.75, 3.5) if plein else (0, 1.5, 2, 3.5):
            g.pose(g.t(b, t), caisse, 0.72, 0.5, 0)
        for t in (1, 3):
            g.pose(g.t(b, t), claire, 0.62, 0.5, 0.2)
            g.pose(g.t(b, t), g.son("enclume"), 0.2, 0.7, 0.4)
        for k in range(8):
            g.pose(g.t(b, k * 0.5), g.son("charley", k == 7), 0.28 * hum(), 0.36, 0.03)
        for t, d in ((0, .7), (0.75, .22), (1, .45), (1.5, .45), (2, .7), (2.75, .22), (3, .45), (3.5, .45)):
            for p, o in ((0.12, 0), (0.88, 12)):
                g.pose(g.t(b, t), g.son("saturee", (root - 12 + (o if plein else 0), root - 5 + (o if plein else 0)), round(d * beat, 4)), 0.24, p, 0.08)
        for k in range(8):
            g.pose(g.t(b, k * 0.5), g.son("basse", root - 12 + (0, 0, 12, 0, 7, 0, 12, 7)[k], round(beat * 0.45, 4), "medi"), 0.55, 0.5, 0)
    else:
        # Fête de nuit : grands tambours, koto en arpèges, nappe douce et basse électronique.
        for t in (0, 1, 2, 3):
            g.pose(g.t(b, t), caisse, 0.6 if t % 2 == 0 or plein else 0.0, 0.5, 0)
            g.pose(g.t(b, t + 0.5), g.son("charley", t == 1), 0.26 * hum(), 0.64, 0.05)
        for t in (1, 3):
            g.pose(g.t(b, t), g.son("clap"), 0.4, 0.5, 0.3)
        for n, t, v in ((40, 0, .6), (40, 0.75, .32), (45, 1.5, .4), (40, 2, .55), (45, 2.75, .3), (47, 3.25, .3), (47, 3.5, .4)):
            g.pose(g.t(b, t), g.son("peau", n, 0.5, 0.3), v * hum(), 0.4 if n == 40 else 0.62, 0.4)
        for k in range(8):
            g.pose(g.t(b, k * 0.5), g.son("basse", root - 12 + (0, 12)[k % 2], round(beat * 0.38, 4), "synthe"), 0.5, 0.5, 0)
        g.pose(g.t(b), g.son("nappe", tuple(root + 12 + k for k in iv), round(beat * 3.7, 4), 1500), 1.0, 0.5, 0.5)
        for k in range(16 if plein else 8):
            pas = 0.25 if plein else 0.5
            g.pose(g.t(b, k * pas), g.son("koto", root + 24 + (0, iv[2], 12, iv[1], iv[2], 12, 12 + iv[1], 12)[k % 8], 0.5), (0.16 if k % 4 else 0.24) * hum(), 0.25 + 0.05 * (k % 8), 0.35)


def _melodie(g, nom, off, notes, acc, theme, bloc):
    seconde = _tierce(notes, acc)
    plein = bloc >= 2
    if nom == "kart":
        if theme == "B":
            _joue(g, off, notes, "cuivre", 0.75, 0.55)
            _joue(g, off, seconde, "cuivre", 0.42, 0.35)
        else:
            _joue(g, off, notes, "acier", 0.62, 0.45, salle=0.35)
            if plein:
                _joue(g, off, seconde, "acier", 0.34, 0.7)
                _joue(g, off, notes, "flute", 0.32, 0.6, 0)
    elif nom == "kart_bonbon":
        _joue(g, off, notes, "clarinette" if theme != "C" else "flute", 0.62, 0.42)
        _joue(g, off, notes, "boite", 0.36, 0.62, 12, salle=0.5)
        if plein:
            _joue(g, off, seconde, "clarinette", 0.34, 0.7)
        if theme == "B" and plein:
            _joue(g, off, notes, "cuivre", 0.4, 0.3, -12)
    elif nom == "kart_volcan":
        _joue(g, off, notes, "solo", 0.62, 0.5, 0 if theme != "B" else -12, salle=0.4)
        if theme != "A" or plein:
            _joue(g, off, notes, "cuivre", 0.5, 0.32, -12 if theme != "B" else 0)
            _joue(g, off, seconde, "cuivre", 0.34, 0.7, -12 if theme != "B" else 0)
    else:
        if theme == "A":
            _joue(g, off, notes, "koto", 0.7, 0.45, 12, salle=0.4)
            _joue(g, off, notes, "flute", 0.34 if not plein else 0.5, 0.58, 12, salle=0.5)
        else:
            _joue(g, off, notes, "flute", 0.6, 0.5, 0, salle=0.55)
            _joue(g, off, seconde, "koto", 0.4, 0.7, 0, salle=0.4)
            if theme == "B":
                _joue(g, off, notes, "cuivre", 0.34, 0.35, -12)


def musiques(choix=()):
    os.makedirs(MUS, exist_ok=True)
    for nom in MORCEAUX:
        if choix and nom not in choix:
            continue
        g, d = composer(nom)
        save_wav(os.path.join(MUS, nom + ".wav"), g, d, 0.88)
        print("musique", nom, "%.1f s" % (len(g) / RATE))


# ================================================================== bruitages
def boucle(n, forme):
    """Bruit qui se répète sans couture : on dessine son spectre puis on revient au son."""
    f = np.fft.rfftfreq(n, 1 / RATE)
    s = np.fft.irfft(forme(f) * np.exp(2j * np.pi * rng.random(len(f))), n)
    return s / np.max(np.abs(s))


def _bosse(f, c, l):
    return np.exp(-((f - c) / l) ** 2)


def moteur():
    """Petit moteur de kart : explosions régulières, échappement métallique, léger râle. Boucle de 1 s."""
    n = RATE
    t = temps(n)
    s = np.zeros(n)
    for h in range(1, 60):
        f = 46 * h
        a = 1.0 / h ** 0.75 * (1 + 2.2 * _bosse(f, 190, 90) + 1.4 * _bosse(f, 620, 200) + 0.9 * _bosse(f, 1500, 420)) * np.exp(-f / 2600)
        s += a * np.sin(2 * np.pi * f * t + h * h * 0.7)
        s += 0.35 * a * np.sin(2 * np.pi * (f - 23) * t + h * 1.9)
    tir = np.maximum(0, np.sin(2 * np.pi * 46 * t)) ** 6
    s = s / np.max(np.abs(s)) + boucle(n, lambda f: _bosse(f, 1300, 900)) * tir * 0.35
    return np.tanh(s * (1 + 0.1 * np.sin(2 * np.pi * 7 * t)) * 1.7)


def derapage():
    """Gomme qui crie : deux résonances qui tremblent, plus le frottement. Boucle de 2 s."""
    n = 2 * RATE
    t = temps(n)
    v = 0.035 * np.sin(2 * np.pi * 5 * t) + 0.02 * np.sin(2 * np.pi * 11.5 * t)
    s = np.zeros(n)
    for f, a in ((880, 1.0), (1325, 0.6), (1760, 0.35), (2650, 0.2)):
        s += a * np.sin(2 * np.pi * f * t + f * v / 12 * (1 + 0.2 * np.sin(2 * np.pi * 2 * t)))
    rape = boucle(n, lambda f: _bosse(f, 950, 260) + 0.5 * _bosse(f, 2200, 700) + 0.2 * _bosse(f, 4200, 1500))
    return s * (0.55 + 0.45 * boucle(n, lambda f: (f < 40) * 1.0)) * 0.35 + rape * 0.8


def foule():
    """Public : beaucoup de voix lointaines. Boucle de 4 s."""
    n = 4 * RATE
    s = boucle(n, lambda f: (_bosse(f, 520, 260) + 0.7 * _bosse(f, 1150, 380) + 0.35 * _bosse(f, 2500, 700)) * (f > 120))
    ond = 0.65 + 0.35 * boucle(n, lambda f: (f < 3) * (f > 0) * 1.0)
    cris = np.zeros(n)
    for _ in range(46):
        d = rng.uniform(0.25, 0.7)
        c = voix(rng.uniform(210, 520), d, rng.choice(["ouais", "he"]), rng.uniform(0.9, 1.25))
        i = (int(rng.uniform(0, 4) * RATE) + np.arange(len(c))) % n
        cris[i] += c * rng.uniform(0.05, 0.2)
    return s * ond * 0.7 + cris


VOYELLES = {"a": (780, 1250, 2600), "e": (480, 1900, 2600), "i": (300, 2300, 3000), "o": (450, 850, 2500), "ou": (320, 750, 2300)}
MOTS = {
    "ouais": ([("ou", 0), ("e", .35), ("i", 1)], [0, 7, 12, 9]), "he": ([("e", 0), ("e", 1)], [0, 3, 1]),
    "youpi": ([("i", 0), ("ou", .3), ("i", .6), ("i", 1)], [0, 4, 12, 14]), "aie": ([("a", 0), ("a", .5), ("i", 1)], [9, 5, -4]),
    "oh": ([("o", 0), ("ou", 1)], [5, 4, -5]),
}


def voix(f0, dur, mot, taille=1.0, rauque=0.0, robot=False):
    """Voix de dessin animé : source vibrante passée dans trois résonances de bouche qui bougent."""
    n = int(dur * RATE)
    t = temps(n)
    u = t / dur
    voy, mel = MOTS[mot]
    f = f0 * 2 ** (np.interp(u, np.linspace(0, 1, len(mel)), mel) / 12) * (1 + 0.012 * np.sin(2 * np.pi * 6.5 * t))
    if robot:
        f = f0 * 2 ** (np.round(np.interp(u, np.linspace(0, 1, len(mel)), mel) / 4) * 4 / 12)
    if rauque:
        f = f * (1 + rauque * 0.06 * filt(bruit(n), "lp", 60) * 8)
    ph = np.cumsum(f) / RATE
    s = np.zeros(n)
    forms = [np.interp(u, [p for _, p in voy], [VOYELLES[v][k] for v, _ in voy]) * taille for k in range(3)]
    for h in range(1, 28):
        fh = f * h
        a = sum(g * np.exp(-((fh - fo) / la) ** 2) for fo, g, la in zip(forms, (1.0, 0.7, 0.35), (170, 230, 330)))
        s += (a + 0.04 / h) * np.sin(2 * np.pi * h * ph) * (fh < 9000)
    if robot:
        s *= np.sign(np.sin(2 * np.pi * 70 * t)) * 0.4 + 0.6
    s += filt(bruit(n), "bp", 2600, 0.8) * 0.05
    s *= env_adsr(n, 0.02, 0.05, 0.9, dur * 0.35)
    return s / (np.max(np.abs(s)) + 1e-9)


# Renard, lapin, robot, grenouille, ours, hibou, dragon, chat : hauteur, taille de bouche, râpe, robot, mots.
VOIX = [(330, 1.15, 0, False, "ouais", "aie"), (520, 1.35, 0, False, "youpi", "aie"), (220, 1.0, 0, True, "youpi", "oh"), (190, 0.9, 1.0, False, "ouais", "oh"),
        (120, 0.8, 0.7, False, "ouais", "oh"), (390, 0.95, 0, False, "youpi", "oh"), (155, 1.05, 1.2, False, "ouais", "aie"), (440, 1.2, 0.2, False, "youpi", "aie")]


def _souffle(dur, f1, f2, q=1.2, montee=0.15):
    n = int(dur * RATE)
    u = np.linspace(0, 1, n)
    return filt(bruit(n), "bp", f1 * (f2 / f1) ** u, q) * np.minimum(u / montee, 1) * (1 - u) ** 1.5


def _glisse(dur, f1, f2, forme="sine", chute=4.0):
    n = int(dur * RATE)
    u = np.linspace(0, 1, n)
    return osc(forme, f1 * (f2 / f1) ** u, n) * np.exp(-temps(n) * chute) * np.minimum(temps(n) * 200, 1)


def _mix(dur, *couches):
    s = np.zeros(int(dur * RATE))
    for quand, son in couches:
        add_at(s, quand, son)
    return s


def turbo():
    n = int(0.9 * RATE)
    t = temps(n)
    feu = filt(bruit(n), "bp", 500 + 2600 * np.exp(-t * 5), 0.7) * np.clip(t * 60, 0, 1) * np.exp(-t * 4)
    return feu * 1.2 + _mix(0.9, (0, _glisse(0.5, 160, 620, "saw", 5) * 0.3), (0, _glisse(0.25, 120, 45, "sine", 10) * 1.0))


def boum(dur=1.4, grave=48):
    n = int(dur * RATE)
    t = temps(n)
    s = osc("sine", grave + 110 * np.exp(-t * 14), n) * np.exp(-t * 4.5) * 1.3
    s += filt(bruit(n), "lp", 300 + 5200 * np.exp(-t * 6)) * np.exp(-t * 4) * 1.2
    deb = sum((np.roll(filt(bruit(n), "bp", rng.uniform(900, 3200), 3.0), 0) * np.where(t > q, np.exp(-(t - q) * 40), 0) for q in rng.uniform(0.1, 0.7, 12)), np.zeros(n))
    return reverb(np.tanh((s + deb * 0.35) * 1.6), 0.2, 1.2, 4200)


def cloche(f, dur, chute=3.0):
    n = int(dur * RATE)
    t = temps(n)
    return sum(osc("sine", f * k, n) * np.exp(-t * chute * d) * a for k, d, a in ((0.5, .7, .4), (1, 1, 1), (1.19, 1.4, .45), (2.0, 1.8, .5), (2.74, 2.6, .35), (4.1, 4, .2)))


def _bulles(dur, nb, f1, f2):
    return _mix(dur, *[(rng.uniform(0, dur * 0.75), _glisse(0.07, a := rng.uniform(f1, f2), a * 1.9, "sine", 30)) for _ in range(nb)])


def fanfare(notes, pas, fin, chute):
    g = Groupe(120, 1)
    s = np.zeros(int((len(notes) * pas + fin + 0.6) * RATE))
    for i, n in enumerate(notes):
        d = fin if i == len(notes) - 1 else pas * 0.9
        for tr, v in ((0, 1), (-5 if not chute else -3, 0.55), (-12, 0.5)):
            add_at(s, i * pas, g.son("cuivre", n + tr, d) * v)
        add_at(s, i * pas, g.son("claire") * (0.25 if not chute else 0.0))
    if not chute:
        add_at(s, (len(notes) - 1) * pas, g.son("cymbale") * 0.25)
        add_at(s, (len(notes) - 1) * pas, g.son("caisse") * 0.5)
    return reverb(s, 0.22, 1.3, 5000)


def klaxon():
    n = int(1.0 * RATE)
    t = temps(n)
    s = np.zeros(n)
    for a, b in ((0.0, 0.16), (0.2, 0.95)):
        m = int((b - a) * RATE)
        c = sum(osc("saw", f, m) for f in (233, 294, 349, 466)) * 0.25
        add_at(s, a, np.tanh(filt(c, "bp", 900, 0.4) * 3.0) * env_adsr(m, 0.01, 0.05, 0.9, 0.08))
    return reverb(s + filt(bruit(n), "lp", 180) * np.exp(-t * 5) * 1.5, 0.22, 1.4, 5000)


def bruitages():
    os.makedirs(SFX, exist_ok=True)

    def ecrire(nom, s, peak=0.85, boucle_=False):
        s = np.asarray(s, dtype=float) - (0 if boucle_ else 0.0)
        if not boucle_:
            m = min(len(s), int(0.03 * RATE))
            s = s.copy()
            s[-m:] *= np.linspace(1, 0, m)
        save_wav(os.path.join(SFX, "k_" + nom + ".wav"), s, peak=peak)

    ecrire("moteur", moteur(), 0.7, True)
    ecrire("derape", derapage(), 0.7, True)
    ecrire("foule", foule(), 0.7, True)
    ecrire("turbo", turbo())
    ecrire("palier", _mix(0.35, (0, _glisse(0.3, 900, 1500, "tri", 9) * 0.6), (0, _souffle(0.3, 3000, 7000) * 0.6)), 0.6)
    ecrire("saut", _mix(0.45, (0, _glisse(0.4, 240, 760, "sine", 5)), (0, _souffle(0.4, 600, 2600) * 0.8)), 0.7)
    n = int(0.3 * RATE)
    ecrire("pose", osc("sine", 60 + 90 * np.exp(-temps(n) * 30), n) * env_exp(n, 13) + filt(bruit(n), "lp", 1500) * env_exp(n, 24) * 0.6 + corde(210, 0.3, 0.4, 0.97) * 0.4)
    ecrire("piece", _mix(0.5, (0, cloche(1568, 0.12, 9) * 0.6), (0.06, cloche(2093, 0.44, 7) * 0.8)), 0.6)
    ecrire("roulette", _mix(0.06, (0, _glisse(0.05, 1500, 1100, "tri", 50)), (0, filt(bruit(int(0.03 * RATE)), "bp", 3500, 1.5) * env_exp(int(0.03 * RATE), 120) * 0.7)), 0.5)
    ecrire("cadeau", _mix(0.6, (0, filt(bruit(int(0.2 * RATE)), "hp", 2500) * env_exp(int(0.2 * RATE), 22) * 0.7), (0, _glisse(0.3, 500, 1400, "tri", 6) * 0.6), (0.05, _bulles(0.5, 8, 1200, 3000) * 0.4)), 0.7)
    ecrire("objet", reverb(_mix(0.8, *[(i * 0.055, cloche(float(midi(q)), 0.5, 6) * 0.5) for i, q in enumerate((79, 83, 86, 91))]), 0.15), 0.7)
    ecrire("fusee", _mix(1.1, (0, turbo()), (0.02, _souffle(1.0, 700, 3800, 0.8, 0.05))))
    ecrire("gelee", _mix(0.7, (0, _glisse(0.18, 420, 130, "sine", 6)), (0.12, _glisse(0.25, 110, 300, "sine", 9)), (0.05, _bulles(0.6, 9, 250, 700) * 0.6), (0, filt(bruit(int(0.25 * RATE)), "bp", 800, 1.5) * env_exp(int(0.25 * RATE), 16) * 0.6)))
    n = int(0.55 * RATE)
    t = temps(n)
    ecrire("ballon", osc("sine", 170 * (1 + 0.9 * np.exp(-t * 18)) * (1 + 0.12 * np.sin(2 * np.pi * 21 * t) * np.exp(-t * 6)), n) * np.exp(-t * 8) + filt(bruit(n), "bp", 1200, 1.0) * np.exp(-t * 60) * 0.5)
    n = int(1.1 * RATE)
    t = temps(n)
    f = 235 * (1 + 0.12 * np.sin(2 * np.pi * 3.1 * t) + 0.03 * np.sin(2 * np.pi * 23 * t))
    ecrire("abeille", filt(osc("saw", f, n) + osc("saw", f * 1.02, n) * 0.7, "bp", 1100, 0.6) * (0.75 + 0.25 * np.sin(2 * np.pi * 31 * t)) * env_adsr(n, 0.05, 0.1, 0.9, 0.4), 0.7)
    ecrire("bulle", reverb(_mix(0.7, (0, _glisse(0.5, 260, 900, "sine", 3.5)), (0.03, _glisse(0.5, 520, 1810, "sine", 5) * 0.4), (0.2, _bulles(0.45, 7, 700, 1800) * 0.4)), 0.2))
    ecrire("pop", _mix(0.3, (0, _glisse(0.09, 420, 1500, "sine", 22)), (0, filt(bruit(int(0.08 * RATE)), "hp", 1500) * env_exp(int(0.08 * RATE), 70) * 0.8), (0.03, _bulles(0.25, 5, 900, 2400) * 0.4)))
    n = int(2.2 * RATE)
    t = temps(n)
    roule = filt(bruit(n), "lp", 170, 0.9) * (0.5 + 0.5 * np.abs(filt(bruit(n), "lp", 9) * 20).clip(0, 1)) * np.exp(-t * 1.5) * 4
    ecrire("nuage", reverb(np.tanh(_mix(2.2, (0, filt(bruit(int(0.3 * RATE)), "hp", 900) * env_exp(int(0.3 * RATE), 20) * 1.4), (0.03, roule)) * 1.5), 0.25, 1.4))
    ecrire("comete", reverb(_mix(1.5, *[(i * 0.06, cloche(float(midi(q)), 0.7, 5) * 0.4) for i, q in enumerate((72, 76, 79, 84, 88, 91, 96, 100))], (0, _souffle(1.2, 1500, 7000, 1.0) * 0.6)), 0.25, 1.2))
    n = int(0.9 * RATE)
    t = temps(n)
    ecrire("boomerang", filt(bruit(n), "bp", 900 + 500 * np.sin(2 * np.pi * 11 * t), 2.0) * (0.5 + 0.5 * np.sin(2 * np.pi * 11 * t)) ** 2 * np.exp(-t * 2.2) * 2 + _mix(0.9, (0, _glisse(0.3, 500, 900, "tri", 8) * 0.3)))
    ecrire("aimant", reverb(sum(osc("sine", f * (1 + 0.05 * np.sin(2 * np.pi * 9 * t)), n) for f in (180, 361, 725)) * (0.6 + 0.4 * np.sin(2 * np.pi * 18 * t)) * env_adsr(n, 0.05, 0.1, 0.8, 0.4) * 0.4 + _mix(0.9, (0, cloche(2350, 0.8, 6) * 0.25)), 0.15), 0.7)
    ecrire("tarte", _mix(0.8, (0, _souffle(0.22, 700, 2400)), (0.2, filt(bruit(int(0.5 * RATE)), "bp", np.linspace(1500, 350, int(0.5 * RATE)), 1.2) * env_exp(int(0.5 * RATE), 9) * 2.2), (0.2, _glisse(0.25, 260, 80, "sine", 10) * 1.1), (0.28, _bulles(0.45, 9, 300, 900) * 0.5)))
    ecrire("retrecir", reverb(_mix(1.0, *[(i * 0.075, _glisse(0.11, 1500 * 0.82 ** i, 1100 * 0.82 ** i, "tri", 7)) for i in range(9)], (0, _glisse(0.8, 2400, 180, "saw", 3) * 0.2)), 0.2))
    ecrire("grandir", reverb(_mix(0.8, *[(i * 0.06, _glisse(0.1, 300 * 1.22 ** i, 420 * 1.22 ** i, "tri", 7)) for i in range(8)]), 0.2), 0.7)
    ecrire("klaxon", klaxon())
    n = int(2.6 * RATE)
    t = temps(n)
    ecrire("meteore", (osc("sine", 1500 * np.exp(-t * 0.65), n) * 0.5 + filt(bruit(n), "bp", 2200 * np.exp(-t * 0.6), 1.2) * 0.9) * np.clip(t / 2.2, 0, 1) ** 1.6 + _mix(2.6, *[(q, _glisse(0.18, 990, 990, "square", 3) * 0.16) for q in (0, 0.35, 0.7, 1.05, 1.4)]))
    ecrire("boum", boum(), 0.95)
    ecrire("touche", _mix(0.95, (0, boum(0.5, 70) * 0.8), (0.05, sum((_mix(0.9, (i * 0.13, _glisse(0.16, 1050 * 0.9 ** i, 560 * 0.9 ** i, "tri", 6))) for i in range(6)), np.zeros(int(0.9 * RATE))) * 0.55)), 0.9)
    ecrire("choc", _mix(0.35, (0, boum(0.3, 75) * 0.7), (0, corde(330, 0.3, 0.9, 0.95) * 0.5), (0, corde(507, 0.3, 0.9, 0.94) * 0.4)))
    ecrire("bip", cloche(660, 0.4, 7) + _glisse(0.4, 660, 660, "square", 9) * 0.25, 0.75)
    ecrire("partez", reverb(cloche(1320, 0.9, 4) + _glisse(0.9, 1320, 1320, "square", 4) * 0.25, 0.15), 0.8)
    ecrire("tour", reverb(_mix(1.6, *[(i * 0.16, cloche(1175, 1.2, 4)) for i in range(3)]), 0.2, 1.3), 0.8)
    acclam = foule()[:int(3.2 * RATE)] * env_adsr(int(3.2 * RATE), 0.25, 0.4, 0.8, 1.6)
    ecrire("acclame", acclam + _mix(3.2, *[(rng.uniform(0, 1.4), voix(rng.uniform(260, 600), rng.uniform(0.5, 0.9), "youpi", 1.2) * 0.22) for _ in range(16)]) + _mix(3.2, *[(rng.uniform(0, 2.6), filt(bruit(int(0.05 * RATE)), "bp", rng.uniform(1000, 2200), 1.0) * env_exp(int(0.05 * RATE), 70) * 0.5) for _ in range(150)]))
    ecrire("gagne", fanfare((67, 67, 67, 72, 76, 74, 76, 79), 0.17, 1.5, False), 0.88)
    ecrire("perdu", fanfare((67, 65, 64, 60), 0.3, 1.0, True), 0.8)
    for i, (f, ta, ra, ro, joie, mal) in enumerate(VOIX):
        ecrire("joie_%d" % i, voix(f, 0.62, joie, ta, ra, ro), 0.8)
        ecrire("aie_%d" % i, voix(f * 1.1, 0.5, mal, ta, ra, ro), 0.8)
    print("bruitages de kart : ok")


if __name__ == "__main__":
    choix = sys.argv[1:]
    if not choix or "sons" in choix:
        bruitages()
    if not choix or [c for c in choix if c != "sons"]:
        musiques([c for c in choix if c != "sons"])
