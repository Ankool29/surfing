#!/usr/bin/env python3
"""Sons du jeu, fabriqués par calcul (docs/ETAPE9.md). Boucles sans raccord : tout est calculé en rond.

python3 tools/generer_sons.py [dossier]      écrit les sons (art/sons par défaut)
python3 tools/generer_sons.py demo x.wav     extrait à écouter : plage, vague douce, vague à tube
"""
import os, sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, fftconvolve, resample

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
    # Grondement : bosse 250-400 Hz des vagues de plus d'un mètre, et du grave pour un casque.
    grave = bruit([(20, -30), (45, 0), (120, -2), (300, -3), (450, -9), (1000, -20), (4000, -42), (20000, -70)], r)
    d["grondement"] = grave * ondule(r, 5, 0.28)
    # Chuintement d'une vague douce : bosse vers 1 kHz, puis -5 dB par octave.
    d["chuintement"] = bruit([(20, -50), (200, -22), (600, -4), (1000, 0), (2000, -5), (4000, -10), (8000, -16), (20000, -30)], r) * ondule(r, 7, 0.2)
    m = 0.55 * bulles(r, 1500, 0.0004, 0.006, 2.2) + 0.45 * bruit([(20, -60), (400, -26), (1500, -6), (4000, 0), (9000, -5), (20000, -20)], r) * ondule(r, 12, 0.3)
    d["mousse"] = m
    d["vent"] = bruit([(20, -30), (120, -4), (350, 0), (700, -7), (1500, -18), (5000, -36), (20000, -60)], r) * ondule(r, 1.5, 0.35)
    d["planche"] = (0.75 * bruit([(20, -50), (250, -16), (700, -3), (1600, 0), (4000, -7), (9000, -15), (20000, -34)], r)
                    + 0.4 * bulles(r, 350, 0.0008, 0.005, 1.6)) * ondule(r, 14, 0.28)
    d["gerbe"] = bruit([(20, -60), (600, -20), (2500, -2), (6000, 0), (12000, -6), (20000, -14)], r) * ondule(r, 20, 0.35)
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
    d["ressac"] = (monte * bruit([(20, -50), (300, -10), (900, 0), (3000, -6), (9000, -18), (20000, -36)], r)
                   + 0.5 * retire * bulles(r, 2200, 0.0003, 0.0025, 1.8))
    for k in d:
        d[k] = d[k] - np.mean(d[k]) if not k.startswith("impact") else d[k]
        d[k] *= 0.89 / np.max(np.abs(d[k]))
    return d


def ecrire(nom, s):
    wavfile.write(nom, FE, (np.clip(s, -1, 1) * 32767).astype(np.int16))


def demo(nom, d, r):
    """Trois scènes : plage (0-11 s), vague douce de près (11-19 s), vague à tube surfée (19-37 s)."""
    T = 37.0
    n = int(T * FE)
    t = np.arange(n) / FE
    mix = np.zeros((n, 2))
    env = lambda *p: np.interp(t, *zip(*p))
    lisse = lambda s, hz: sosfilt(butter(2, hz, fs=FE, output="sos"), s)

    def boucle(k, e, g, pan=0.0, large=True, coupe=0):
        s = d[k]
        for c in (0, 1):
            v = np.resize(np.roll(s, int(c * 2.7 * FE) if large else 0), n)
            if coupe:
                v = lisse(v, coupe)
            mix[:, c] += v * e * g * np.sqrt(0.5 * (1 + (pan if c else -pan)))

    def coup(debut, g, pan=0.0, coupe=0, version=1):
        i = int(debut * FE)
        s = d[f"impact{version}"]
        s = lisse(s, coupe) if coupe else s
        m = min(len(s), n - i)
        for c in (0, 1):
            mix[i:i + m, c] += s[:m] * g * np.sqrt(0.5 * (1 + (pan if c else -pan)))

    # 1. Plage : une vague douce au loin à droite, puis une creuse à gauche.
    pl = env((0, 0), (0.8, 1), (10.2, 1), (11.0, 0))
    boucle("ressac", pl, 0.30)
    boucle("vent", pl, 0.10)
    boucle("chuintement", pl * env((0.8, 0), (2.2, 1), (3.4, 0.8), (5.2, 0)), 0.20, 0.5, coupe=2600)
    boucle("grondement", pl * env((5.2, 0), (6.0, 0.35), (6.3, 1), (8, 0.7), (10.6, 0)), 0.42, -0.4, coupe=2200)
    boucle("mousse", pl * env((6.2, 0), (6.8, 1), (10.5, 0)), 0.16, -0.4, coupe=3000)
    coup(6.0, 0.50, -0.4, 1500)
    # 2. Vague douce de près : elle s'écroule en chuintant, sans coup grave.
    v2 = env((11.0, 0), (11.6, 1), (18.2, 1), (19.0, 0))
    boucle("vent", v2, 0.10)
    boucle("grondement", v2 * env((11.6, 0), (13.4, 0.5), (15.5, 0.6), (18.5, 0.2)), 0.28)
    boucle("chuintement", v2 * env((12.6, 0), (13.8, 1), (16, 0.8), (18.8, 0.1)), 0.40)
    boucle("mousse", v2 * env((13.2, 0), (14.6, 1), (18.9, 0.3)), 0.34)
    # 3. Vague à tube : rame, départ, deux virages, tube (27-31 s), sortie, mousse qui s'éteint.
    v3 = env((19.0, 0), (19.5, 1), (35.6, 1), (36.9, 0))
    glisse = env((21.4, 0), (22.2, 0.7), (24.5, 1), (32.5, 0.9), (33.8, 0))
    boucle("vent", v3 * (0.45 + 0.75 * glisse), 0.24)
    boucle("grondement", v3 * env((19.5, 0.15), (22, 0.75), (27, 0.9), (32, 0.8), (36, 0.1)), 0.52, -0.25)
    boucle("mousse", v3 * env((21.9, 0), (22.8, 0.6), (27, 0.7), (32, 0.7), (36.5, 0)), 0.36, -0.35)
    boucle("planche", v3 * glisse, 0.24, large=False)
    boucle("gerbe", v3 * env((23.6, 0), (23.9, 1), (24.5, 0.6), (24.9, 0), (25.5, 0), (25.8, 1), (26.3, 0.5), (26.7, 0)), 0.30, 0.2)
    coup(21.9, 0.80, -0.3)
    for z, g, k in ((23.6, 0.30, 2), (24.5, 0.18, 3), (26.7, 0.34, 1), (28.4, 0.22, 3), (29.0, 0.30, 2), (31.6, 0.36, 3), (33.0, 0.18, 1)):
        coup(z, g, -0.45, 0, k)
    # Dans le tube : aigus étouffés, résonance d'une cavité, puis tout s'ouvre.
    dedans = env((26.8, 0), (27.3, 1), (30.9, 1), (31.15, 0))[:, None]
    q = np.arange(int(FE * 0.55)) / FE
    for c in (0, 1):
        sec = mix[:, c]
        sourd = lisse(sec, 750)
        rep = r.standard_normal(len(q)) * np.exp(-q * 11)
        rep /= np.sqrt(np.sum(rep ** 2))
        creux = sosfilt(butter(1, [110, 420], "band", fs=FE, output="sos"), fftconvolve(sourd, rep)[:n])
        k = dedans[:, 0]
        mix[:, c] = sec * (1 - k) + (0.9 * sourd + 0.95 * creux) * k
    mix *= 0.89 / np.max(np.abs(mix))
    mix = np.tanh(mix * 1.7) / np.tanh(1.7) * 0.95             # retient les pointes, comme le limiteur du jeu
    ecrire(nom, mix)
    return mix


if __name__ == "__main__":
    r = np.random.default_rng(9)
    d = sons(r)
    if sys.argv[1:2] == ["demo"]:
        demo(sys.argv[2], d, r)
    else:
        ou = sys.argv[1] if len(sys.argv) > 1 else "art/sons"
        os.makedirs(ou, exist_ok=True)
        for k, s in d.items():
            if k not in ("planche", "gerbe") and not k.startswith("impact"):
                s = np.stack([s, np.roll(s, int(2.7 * FE))], 1)            # boucle décalée à droite : le son devient large
            fe = FE
            if k in ("grondement", "vent"):                                # rien d'utile au-dessus de 10 kHz
                s, fe = resample(s, len(s) // 2), FE // 2
                s *= 0.89 / np.max(np.abs(s))
            if not k.startswith("impact"):
                s = np.concatenate([s, s[:64]])                            # Godot lit un peu après la fin de la boucle (Son.QUEUE)
            wavfile.write(f"{ou}/{k}.wav", fe, (np.clip(s, -1, 1) * 32767).astype(np.int16))
