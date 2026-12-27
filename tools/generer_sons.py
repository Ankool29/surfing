#!/usr/bin/env python3
"""Sons du jeu, fabriqués par calcul (docs/ETAPE9.md). Boucles sans raccord : tout est calculé en rond.

python3 tools/generer_sons.py [dossier]      écrit les sons (art/sons par défaut) ; à écouter avec tools/film_son.gd
"""
import os, sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import resample

FE = 44100
DUREE = 8.0


def bruit(points, r, duree=DUREE):
    """Bruit dont le spectre passe par les points (Hz, dB), périodique sur la durée."""
    n = int(FE * duree)
    f = np.fft.rfftfreq(n, 1 / FE)
    hz, db = zip(*points)
    gain = 10 ** (np.interp(np.log(np.maximum(f, 1.0)), np.log(hz), db) / 20)
    s = np.fft.irfft(gain * np.exp(2j * np.pi * r.random(len(f))), n)
    return s / np.std(s)


def ondule(r, hz, force, duree=DUREE):
    """Variations lentes et périodiques autour de 1 : l'eau n'est jamais régulière."""
    n = int(FE * duree)
    s = np.zeros(n)
    t = np.arange(n) / n
    for k in range(1, int(hz * duree) + 1):
        s += np.cos(2 * np.pi * (k * t + r.random())) / np.sqrt(k)
    return np.exp(force * s / np.std(s))


def eau(points, r, hz, force, duree=DUREE):
    """Bruit d'eau : chaque bande de fréquences enfle et retombe pour son compte, plus vite dans l'aigu.
    C'est ce qui sépare l'eau du souffle (McDermott et Simoncelli, 2011 : l'eau est faite d'événements indépendants par bande)."""
    n = int(FE * duree)
    f = np.maximum(np.fft.rfftfreq(n, 1 / FE), 1.0)
    F = np.fft.rfft(bruit(points, r, duree))
    pas = 0.5                                                  # demi-octaves, fondues entre elles
    s = np.zeros(n)
    for k in range(int(np.log2(FE / 2 / 30) / pas) + 1):
        fc = 30 * 2 ** (k * pas)
        w = np.cos(np.clip(np.log2(f / fc) / pas, -1, 1) * np.pi / 2) ** 2
        s += np.fft.irfft(F * w, n) * ondule(r, max(hz * (fc / 1000) ** 0.6, 0.5), force, duree)
    return s / np.std(s)


def bulles(r, par_s, r_min, r_max, pente, duree=DUREE):
    """Pluie de bulles : chacune sonne à la fréquence de Minnaert (3,26 / rayon) et s'amortit."""
    n = int(FE * duree)
    s = np.zeros(n)
    u = r.random(int(par_s * duree))
    e = 1.0 - pente
    rayons = (r_min ** e + u * (r_max ** e - r_min ** e)) ** (1 / e)
    for a in rayons:
        f = 3.26 / a
        amorti = 0.13 * f + 0.0072 * f ** 1.5 * 0.35           # rayonnement et chaleur
        t = np.arange(min(int(FE * 5.0 / amorti), n)) / FE
        monte = 1.0 + r.random() * 0.12 * t * amorti           # près de la surface, le son monte un peu
        g = (a / r_max) ** 0.8 * r.exponential() * r.choice([-1, 1])
        i = r.integers(n)
        s[(i + np.arange(len(t))) % n] += g * np.exp(-amorti * t) * np.sin(2 * np.pi * f * t * monte)
    return s / np.std(s)


def sons(r):
    """Chaque son est normalisé ; le dosage se fait à la lecture."""
    n = int(FE * DUREE)
    d = {}
    # Grondement : bosse 250-400 Hz des vagues de plus d'un mètre, du grave pour un casque, de gros bouillons.
    d["grondement"] = (eau([(20, -30), (45, 0), (120, -2), (300, -3), (450, -8), (1000, -17), (4000, -38), (20000, -70)], r, 9, 0.5) * ondule(r, 2.5, 0.22)
                       + 0.35 * bulles(r, 90, 0.008, 0.035, 1.5))
    # Chuintement d'une vague douce : bosse vers 1 kHz, puis -5 dB par octave.
    d["chuintement"] = (eau([(20, -50), (200, -22), (600, -4), (1000, 0), (2000, -5), (4000, -10), (8000, -16), (20000, -30)], r, 14, 0.45)
                        + 0.35 * bulles(r, 500, 0.0015, 0.008, 1.8))
    # Mousse : pétillement fin, gargouillis plus gros, souffle d'écume.
    d["mousse"] = (0.5 * bulles(r, 1500, 0.0004, 0.004, 2.2) + 0.45 * bulles(r, 160, 0.004, 0.016, 1.6)
                   + 0.45 * eau([(20, -60), (400, -26), (1500, -6), (4000, 0), (9000, -5), (20000, -20)], r, 16, 0.6))
    d["vent"] = bruit([(20, -30), (120, -4), (350, 0), (700, -7), (1500, -18), (5000, -36), (20000, -60)], r) * ondule(r, 1.5, 0.35)
    d["planche"] = (0.75 * eau([(20, -50), (250, -14), (700, -3), (1600, 0), (4000, -7), (9000, -15), (20000, -34)], r, 22, 0.5)
                    + 0.5 * bulles(r, 260, 0.0012, 0.008, 1.6))
    d["gerbe"] = eau([(20, -60), (600, -18), (2500, -2), (6000, 0), (12000, -6), (20000, -14)], r, 22, 0.7)
    # Tube : cavité ronde de 1,3 m (vague de 2 m) où le bruit de la lèvre rebondit. Résonances d'un conduit rond :
    # f = z c / (pi D), z = 1,84 3,05 3,83 4,20 5,33 (zéros de J'm). La taille se règle en jeu par la hauteur du son.
    f = np.maximum(np.fft.rfftfreq(n, 1 / FE), 1.0)
    source = [(20, -20), (60, -3), (150, 0), (600, -4), (1500, -9), (4000, -16), (9000, -26), (20000, -45)]
    cavite = np.zeros(n)
    for z, g in [(1.84, 1.0), (3.05, 0.85), (3.83, 0.6), (4.20, 0.55), (5.33, 0.45), (6.71, 0.3), (8.54, 0.22)]:
        f0 = z * 343.0 / (np.pi * 1.3)
        reponse = 1.0 / np.sqrt(1.0 + (5.0 * (f / f0 - f0 / f)) ** 2)
        m = np.fft.irfft(np.fft.rfft(eau(source, r, 10, 0.4)) * reponse, n)
        cavite += g * m / np.std(m) * ondule(r, 3.0, 0.3)
    gouttes = np.fft.rfft(bulles(r, 45, 0.0012, 0.007, 1.3))   # gouttes qui tombent du plafond, avec leur écho
    gouttes = np.fft.irfft(gouttes * (1 + sum(0.6 ** k * np.exp(-2j * np.pi * f * 0.0076 * k * k ** 0.2) for k in range(1, 9))), n)
    d["tube"] = cavite / np.std(cavite) + 0.45 * eau(source, r, 12, 0.5) + 0.3 * gouttes / np.std(gouttes)
    # Souffle du tube : l'air et l'eau pris dans la cavité sont chassés vers la sortie.
    duree = 1.8
    t = np.arange(int(FE * duree)) / FE
    jet = eau([(20, -40), (120, -8), (500, -2), (1500, 0), (5000, -4), (12000, -12), (20000, -25)], r, 18, 0.5, duree)
    grave = eau([(20, -20), (70, 0), (220, 0), (600, -14), (20000, -70)], r, 9, 0.4, duree)
    d["souffle"] = (jet * (1 - np.exp(-t * 14)) * np.exp(-t * 3.2) + 0.7 * grave * (1 - np.exp(-t * 25)) * np.exp(-t * 6)) * np.minimum(1, (duree - t) / 0.5)
    # Impact de la lèvre : masse d'eau qui tombe, faite de bruit et non d'une note (sinon on entend une grosse caisse).
    # Trois versions, pour ne pas répéter deux fois le même coup.
    for k in range(3):
        duree = 2.6
        t = np.arange(int(FE * duree)) / FE
        coup = np.zeros(len(t))
        for _ in range(5 + 2 * k):                             # la lèvre ne touche pas partout au même instant
            t0 = r.random() * 0.45
            q = np.maximum(t - t0, 0.0)
            f0 = 2 ** r.uniform(-0.4, 0.4)
            b = bruit([(20, -24), (60 * f0, 0), (170 * f0, 1), (380 * f0, -4), (900, -15), (3000, -32), (20000, -60)], r, duree)
            coup += b * (1 - np.exp(-q * 45)) * np.exp(-q * r.uniform(2.6, 5.0)) * r.uniform(0.4, 1.0)
        eclat = bruit([(20, -60), (500, -12), (1500, 0), (6000, -5), (20000, -20)], r, duree) * np.exp(-t * 2.0) * (1 - np.exp(-t * 7))
        d[f"impact{k + 1}"] = (coup + 0.35 * eclat) * np.minimum(1, (duree - t) / 0.6)
    # Ressac : la lame monte sur le sable, puis se retire en pétillant (périodique, 8 s).
    x = np.arange(n) / n
    monte = np.exp(-((x - 0.28) / 0.13) ** 2)
    retire = np.exp(-((x - 0.58) / 0.15) ** 2)
    d["ressac"] = (monte * eau([(20, -50), (300, -10), (900, 0), (3000, -6), (9000, -18), (20000, -36)], r, 16, 0.45)
                   + 0.5 * retire * bulles(r, 2200, 0.0003, 0.0025, 1.8))
    # Pas sur le sable mouillé : talon sourd, puis grains et eau chassés sous le pied.
    for k in range(3):
        duree = 0.26
        t = np.arange(int(FE * duree)) / FE
        talon = bruit([(20, -30), (70, 0), (160, -3), (400, -16), (2000, -45), (20000, -70)], r, duree) * np.exp(-t * 38)
        q = np.maximum(t - 0.035, 0.0)
        sable = bruit([(20, -60), (500, -14), (1400, 0), (3500, -5), (9000, -20), (20000, -40)], r, duree) * (1 - np.exp(-q * 160)) * np.exp(-q * r.uniform(24, 32))
        d[f"pas{k + 1}"] = (talon / np.max(np.abs(talon)) + 0.55 * sable / np.max(np.abs(sable))) * (1 - np.exp(-t * 900)) * np.minimum(1, (duree - t) / 0.05)
    niveaux = {"grondement": 0.16, "chuintement": 0.145, "mousse": 0.115, "vent": 0.13, "planche": 0.10, "gerbe": 0.10, "tube": 0.16, "ressac": 0.10}
    for k in d:
        if k in niveaux:                                       # même force moyenne pour tous ; les pointes sont arrondies
            s = d[k] - np.mean(d[k])
            d[k] = np.tanh(s * niveaux[k] / np.std(s) / 0.9) * 0.9
        else:
            d[k] = d[k] * 0.89 / np.max(np.abs(d[k]))
    return d


if __name__ == "__main__":
    r = np.random.default_rng(9)
    d = sons(r)
    ou = sys.argv[1] if len(sys.argv) > 1 else "art/sons"
    os.makedirs(ou, exist_ok=True)
    for k, s in d.items():
        if k not in ("planche", "gerbe", "souffle") and not k.startswith(("impact", "pas")):
            s = np.stack([s, np.roll(s, int(2.7 * FE))], 1)            # boucle décalée à droite : le son devient large
        fe = FE
        if k in ("grondement", "vent"):                                # rien d'utile au-dessus de 10 kHz
            s, fe = resample(s, len(s) // 2), FE // 2
        if not k.startswith(("impact", "pas")) and k != "souffle":
            s = np.concatenate([s, s[:64]])                            # Godot lit un peu après la fin de la boucle (Son.QUEUE)
        wavfile.write(f"{ou}/{k}.wav", fe, (np.clip(s, -1, 1) * 32767).astype(np.int16))
