"""Génère tous les bruitages de Nova Strike (WAV mono 44,1 kHz) sans fichier externe.

Utilisation : python tools/make_sfx.py
Les sons sont en mono parce que le jeu les place dans l'espace (son 3D, utile en VR).
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from audio_dsp import (RATE, add_at, bitcrush, drive, env_adsr, env_exp, filt, lofi, midi,  # noqa: E402
                       noise, osc, pulse, reverb, save_wav, supersaw, t_axis)

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sfx")


# Grain rétro par son : (fréquence d'échantillonnage simulée, bits).
RETRO = {
    "explosion_small": (11025, 7), "explosion": (11025, 7), "explosion_big": (11025, 8),
    "player_death": (11025, 8), "hit": (11025, 6), "impact": (16000, 6),
    "beam": (22050, 9), "whoosh": (22050, 9), "roll": (22050, 9), "engine": (22050, 10), "boss_alarm": (16000, 8),
}


def out(name, sig, peak=0.9, fade=True):
    rate, bits = RETRO.get(name, (16000, 8))
    sig = lofi(sig / (np.max(np.abs(sig)) + 1e-9) * 0.95, rate, bits)
    if fade:
        # Petit fondu final pour couper la queue de réverbération sans clic.
        m = min(len(sig), int(0.04 * RATE))
        sig = sig.copy()
        sig[-m:] *= np.linspace(1, 0, m)
    save_wav(os.path.join(OUT, name + ".wav"), sig, peak=peak)


# ------------------------------------------------------------------ tirs du joueur
def laser():
    """Laser principal : chute de fréquence rapide, deux oscillateurs, petite queue."""
    n = int(0.22 * RATE)
    t = np.arange(n) / RATE
    f = 2400 * np.exp(-t * 30) + 300
    s = pulse(f, n, 0.25 + 0.2 * t / t[-1]) * 0.8 + osc("tri", f * 0.5, n) * 0.3
    return reverb(s * env_exp(n, 14), 0.08, 0.5)


def laser_heavy():
    """Canons d'ailes : plus grave et plus épais."""
    n = int(0.26 * RATE)
    t = np.arange(n) / RATE
    f = 900 * np.exp(-t * 18) + 140
    s = osc("saw", f, n) + osc("square", f * 0.5, n) * 0.6
    s = drive(filt(s, "lp", 3200, 1.5), 2.5)
    return reverb(s * env_exp(n, 13), 0.12, 0.6)


def laser_spread():
    """Tir en éventail : gazouillis montant."""
    n = int(0.18 * RATE)
    t = np.arange(n) / RATE
    f = 700 + 2200 * (1 - np.exp(-t * 30))
    s = pulse(f, n, 0.125) + osc("square", f * 2.01, n, 0.2) * 0.3
    return reverb(s * env_exp(n, 20), 0.15, 0.5)


def missile():
    """Départ de missile : souffle filtré qui monte + grondement."""
    n = int(0.7 * RATE)
    t = np.arange(n) / RATE
    hiss = filt(noise(n), "bp", 600 + 3500 * (1 - np.exp(-t * 6)), 1.5)
    rumble = osc("saw", 55 + 40 * t, n)
    rumble = filt(rumble, "lp", 400)
    s = hiss * env_adsr(n, 0.01, 0.1, 0.6, 0.35) + rumble * env_exp(n, 5) * 0.6
    return reverb(s, 0.2, 0.8)


# ------------------------------------------------------------------ impacts et explosions
def impact():
    """Tir qui touche un ennemi : tic métallique."""
    n = int(0.09 * RATE)
    s = osc("square", 1800, n, 0.1) * 0.4 + filt(noise(n), "hp", 3000)
    return s * env_exp(n, 55)


def explosion(dur, low, crackle, sub):
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    body = filt(noise(n), "lp", low * np.exp(-t * 3) + 120, 0.9)
    body = drive(body * 3, 2.0) * env_exp(n, 4.5 / dur)
    boom = osc("sine", 38 + 90 * np.exp(-t * 14), n) * env_exp(n, 3.5 / dur) * sub
    pops = np.zeros(n)
    for _ in range(int(crackle * dur)):
        k = int(np.random.uniform(0.02, dur * 0.8) * RATE)
        m = int(0.015 * RATE)
        if k + m < n:
            pops[k:k + m] += filt(noise(m), "hp", 2000) * np.exp(-np.arange(m) / m * 6) * np.random.uniform(0.2, 0.7)
    pops *= env_exp(n, 2.5 / dur)
    s = body + boom + pops * 0.6
    return reverb(s, 0.25, 1.2, 2500)


def shield_hit():
    """Le bouclier encaisse : zap électrique descendant."""
    n = int(0.35 * RATE)
    t = np.arange(n) / RATE
    f = 900 * np.exp(-t * 9) + 90
    zap = osc("square", f, n, 0.5) * osc("square", f * 7.3, n, 0.5)
    s = filt(zap, "bp", 1500, 0.8) * 1.5 + filt(noise(n), "hp", 4000) * 0.3
    return reverb(bitcrush(s * env_exp(n, 9), 5), 0.2, 0.7)


def player_death():
    n = int(2.4 * RATE)
    t = np.arange(n) / RATE
    fall = osc("saw", 400 * np.exp(-t * 1.6) + 30, n) * env_exp(n, 1.3)
    s = explosion(2.4, 2200, 40, 1.4)[:n] + filt(fall, "lp", 1500) * 0.5
    return s


# ------------------------------------------------------------------ ennemis
def enemy_shot():
    """Boule de plasma ennemie : ploc grave et bulle."""
    n = int(0.22 * RATE)
    t = np.arange(n) / RATE
    f = 520 * np.exp(-t * 14) + 120
    s = osc("sine", f, n) + osc("tri", f * 1.5, n) * 0.4
    s = filt(s, "lp", 2500)
    return s * env_exp(n, 14)


def boss_shot():
    n = int(0.4 * RATE)
    t = np.arange(n) / RATE
    f = 220 * np.exp(-t * 6) + 50
    s = drive(osc("saw", f, n) + osc("square", f * 0.5, n), 3)
    s = filt(s, "lp", 1800 * np.exp(-t * 5) + 200, 2.0)
    return reverb(s * env_exp(n, 7), 0.2, 1.0)


def boss_alarm():
    """Alarme à deux tons, trois fois."""
    n = int(2.6 * RATE)
    s = np.zeros(n)
    for k in range(3):
        for j, note in enumerate((76, 71)):
            m = int(0.38 * RATE)
            tone = osc("square", midi(note), m, 0.5) + osc("saw", midi(note) * 1.01, m) * 0.5
            tone = filt(tone, "lp", 3000) * env_adsr(m, 0.01, 0.05, 0.8, 0.05)
            add_at(s, k * 0.86 + j * 0.4, tone)
    return reverb(s, 0.3, 1.3)


# ------------------------------------------------------------------ bonus et interface
def arpeggio(notes, step, wave_kind="square", decay=10.0, tail=0.4):
    n = int((len(notes) * step + tail) * RATE)
    s = np.zeros(n)
    for i, note in enumerate(notes):
        m = int((step + tail) * RATE)
        tone = osc(wave_kind, midi(note), m, 0.35) + osc("sine", midi(note + 12), m) * 0.4
        add_at(s, i * step, tone * env_exp(m, decay))
    return reverb(filt(s, "lp", 7000), 0.25, 0.9)


def beam():
    """Super tir : montée en charge puis rugissement continu, 3,2 s."""
    n = int(3.4 * RATE)
    t = np.arange(n) / RATE
    charge = osc("saw", 120 + 900 * np.minimum(t / 0.35, 1) ** 2, n) * (t < 0.4)
    l = supersaw(55, n, 7, 0.02)
    body = l + osc("sine", 55, n) * 0.8 + osc("saw", 110.4, n) * 0.4
    wob = 0.5 + 0.5 * np.sin(2 * np.pi * 11 * t)
    body = filt(body, "lp", 900 + 2200 * wob, 2.5)
    hiss = filt(noise(n), "bp", 3000 + 1500 * wob, 1.0) * 0.35
    swell = np.clip((t - 0.3) * 5, 0, 1) * np.clip((3.4 - t) * 2.5, 0, 1)
    s = charge * 0.5 + drive((body + hiss) * swell * 1.5, 1.8)
    return reverb(s, 0.2, 1.1)


def super_ready():
    return arpeggio([84, 88, 91, 96], 0.07, "tri", 7.0, 0.6)


def wave_start():
    """Montée filtrée avant chaque vague."""
    n = int(1.6 * RATE)
    t = np.arange(n) / RATE
    s = supersaw(110, n, 5, 0.015) + filt(noise(n), "hp", 2000) * 0.3
    s = filt(s, "lp", 200 + 6000 * (t / 1.6) ** 2, 4.0)
    return reverb(s * np.clip(t * 3, 0, 1) * np.clip((1.6 - t) * 6, 0, 1), 0.3, 1.2)


def game_over():
    notes = [69, 65, 62, 57]
    n = int(3.0 * RATE)
    s = np.zeros(n)
    for i, note in enumerate(notes):
        m = int(1.4 * RATE)
        tone = supersaw(midi(note), m, 5, 0.01) + osc("sine", midi(note - 12), m)
        add_at(s, i * 0.42, filt(tone, "lp", 1800) * env_adsr(m, 0.02, 0.3, 0.5, 0.6))
    return reverb(s, 0.35, 1.4)


def start():
    return arpeggio([72, 79, 84], 0.06, "square", 9.0, 0.4)


def whoosh():
    """Débris qui frôle la tête : souffle filtré qui monte puis s'éloigne."""
    n = int(0.7 * RATE)
    t = np.arange(n) / RATE
    env = np.exp(-((t - 0.28) / 0.12) ** 2)
    s = filt(noise(n), "bp", 400 + 2600 * env, 1.4) * env
    s += filt(noise(n), "lp", 300, 0.7) * env * 0.6
    return s


def roll():
    """Tonneau : souffle tournant (le filtre oscille)."""
    n = int(0.75 * RATE)
    t = np.arange(n) / RATE
    env = np.sin(np.pi * np.clip(t / 0.7, 0, 1)) ** 1.5
    s = filt(noise(n), "bp", 700 + 900 * (0.5 + 0.5 * np.sin(2 * np.pi * 3.0 * t)), 2.0) * env
    s += supersaw(82, n, 3, 0.02) * env * 0.15
    return reverb(s, 0.2, 0.8)


def coin():
    """Cristal ramassé : double bip aigu façon borne d'arcade."""
    n = int(0.16 * RATE)
    s = np.zeros(n)
    for i, note in enumerate([88, 95]):
        m = int(0.1 * RATE)
        add_at(s, i * 0.045, pulse(midi(note), m, 0.25) * env_exp(m, 30.0))
    return s


def note_sonara():
    """Note de cristal accordée sur le la 440 : le jeu change sa vitesse pour suivre la mélodie."""
    n = int(0.55 * RATE)
    s = osc("sine", 440.0, n) + osc("sine", 880.0, n) * 0.4 * env_exp(n, 9) + osc("tri", 1760.0, n) * 0.15 * env_exp(n, 22)
    return s * env_exp(n, 7)


def gong_sonara():
    n = int(1.6 * RATE)
    s = sum(osc("sine", 110.0 * k, n) * env_exp(n, 2.0 + k * 0.7) / (1 + 0.4 * k) for k in (1, 2.0, 2.76, 4.07, 5.4))
    s += filt(noise(n), "bp", 2400, 1.0) * env_exp(n, 18) * 0.5
    return reverb(s, 0.2)


def buy():
    """Achat validé : arpège montant brillant."""
    return arpeggio([67, 71, 74, 79, 83, 86], 0.045, "square", 9.0, 0.5)


def deny():
    """Pas assez de crédits : buzz grave en deux coups."""
    n = int(0.3 * RATE)
    s = np.zeros(n)
    for i in range(2):
        m = int(0.11 * RATE)
        add_at(s, i * 0.14, pulse(midi(40), m, 0.5) * env_adsr(m, 0.005, 0.02, 0.8, 0.03))
    return filt(s, "lp", 2500)


def menu():
    """Déplacement dans un menu : petit tic."""
    m = int(0.05 * RATE)
    return pulse(midi(84), m, 0.5) * env_exp(m, 60.0)


def engine_loop():
    """Ronronnement du réacteur, bouclable sans coupure (2 s exactement)."""
    n = 2 * RATE
    t = np.arange(n) / RATE
    hum = osc("saw", 55, n) * 0.6 + osc("saw", 55.5, n) * 0.6 + osc("sine", 110, n) * 0.4
    hum = filt(hum, "lp", 500)
    air = filt(noise(n), "bp", 900 + 200 * np.sin(2 * np.pi * 0.5 * t), 0.8) * 0.5
    s = hum + air
    fade = int(0.05 * RATE)
    s[:fade] = s[:fade] * np.linspace(0, 1, fade) + s[-fade:] * np.linspace(1, 0, fade)
    return s[:n - fade]


def victoire():
    """Fanfare de victoire, façon tracker 16 bits : arpèges rapides, basse en octaves, accord final."""
    step = 0.11
    mel = [72, 76, 79, 84, 79, 84, 88, 91, 86, 89, 93, 98]
    n = int((len(mel) * step + 2.6) * RATE)
    s = np.zeros(n)
    for i, note in enumerate(mel):
        m = int(0.3 * RATE)
        tone = pulse(midi(note), m, 0.25) * 0.5 + osc("tri", midi(note + 12), m) * 0.25
        add_at(s, i * step, tone * env_exp(m, 9.0))
    for i, note in enumerate([48, 60, 53, 65]):
        m = int(0.33 * RATE)
        add_at(s, i * step * 3, osc("square", midi(note), m, 0.5) * 0.35 * env_exp(m, 6.0))
    end = len(mel) * step
    m = int(2.4 * RATE)
    chord = sum(supersaw(midi(nt), m, 5, 0.012) for nt in (72, 76, 79, 84)) * 0.3 + osc("sine", midi(48), m) * 0.6
    chord = filt(chord, "lp", 3500) * env_adsr(m, 0.02, 0.4, 0.6, 1.2)
    add_at(s, end, chord)
    return reverb(s, 0.3, 1.5)


def boss_phase():
    """Le boss final change de phase : grondement qui monte et rugissement métallique."""
    n = int(1.8 * RATE)
    t = np.arange(n) / RATE
    roar = supersaw(45 + 40 * np.minimum(t / 1.2, 1), n, 7, 0.03) + osc("square", 30 + 25 * t, n) * 0.6
    roar = filt(roar, "lp", 300 + 2500 * np.minimum(t / 1.0, 1) ** 2, 3.0)
    grit = filt(noise(n), "bp", 1200 + 800 * np.sin(2 * np.pi * 7 * t), 2.0) * 0.4
    shape = np.clip(t * 4, 0, 1) * np.clip((1.8 - t) * 2.5, 0, 1)
    return reverb(drive((roar + grit) * shape * 1.6, 2.0), 0.3, 1.4)


if __name__ == "__main__":
    np.random.seed(5)
    os.makedirs(OUT, exist_ok=True)
    out("laser", laser())
    out("laser_heavy", laser_heavy())
    out("laser_spread", laser_spread())
    out("missile", missile())
    out("impact", impact(), 0.6)
    out("explosion_small", explosion(0.6, 3500, 25, 0.5))
    out("explosion", explosion(1.1, 2500, 35, 0.9))
    out("explosion_big", explosion(2.6, 1800, 45, 1.4))
    out("hit", shield_hit())
    out("player_death", player_death())
    out("enemy_shot", enemy_shot())
    out("boss_shot", boss_shot())
    out("boss_alarm", boss_alarm())
    out("powerup_weapon", arpeggio([60, 64, 67, 72, 76, 79], 0.05))
    out("powerup_shield", arpeggio([67, 71, 74, 79], 0.08, "tri", 6.0, 0.7))
    out("powerup_super", arpeggio([72, 76, 79, 84, 88, 91, 96], 0.04, "saw", 8.0, 0.6))
    out("powerup", arpeggio([60, 64, 67, 72, 76, 79], 0.05))
    out("super_ready", super_ready())
    out("beam", beam())
    out("wave_start", wave_start())
    out("game_over", game_over())
    out("start", start())
    out("whoosh", whoosh(), 0.8)
    out("roll", roll(), 0.8)
    out("coin", coin(), 0.7)
    out("note", note_sonara(), 0.7)
    out("gong", gong_sonara(), 0.85)
    out("buy", buy())
    out("deny", deny(), 0.7)
    out("menu", menu(), 0.6)
    out("engine", engine_loop(), 0.7, fade=False)
    out("victoire", victoire(), 0.85)
    out("boss_phase", boss_phase())
    import make_kart  # Coupe des karts : sons en pleine qualité, sans grain rétro
    make_kart.bruitages()
    print("bruitages : ok")
