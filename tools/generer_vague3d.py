"""Forme 3D de la vague : une coupe par « âge » du déferlement, pour la vue de face (VueVague3D).
python3 tools/generer_vague3d.py  -> data/vague3d.bin (float32) et art/vague3d/eau.png (texture raccordable).

Unités : longueurs en hauteurs de vague H, âges en temps de chute de la lèvre tf = sqrt(2H/g).
x vers la plage (x = 0 sous la crête), y vers le haut. âge < 0 : pas encore cassé ; 0 : la lèvre part ;
1 : elle touche l'eau ; au-delà : le tube se referme en mousse.
Lèvre : jet lancé à l'horizontale, x = X·s, y = 1 − s² (chute libre), donc une vraie parabole.
Coupe = 5 morceaux : eau devant, face, dessous de lèvre, dessus de lèvre, dos.
Fichier : 3 formes (plongeante, glissante, grand tube par vent de terre) × 2 plans × NA × NU × 4 flottants.
Plan 0 : x, y, écume, translucidité. Plan 1 : ombre, abscisse curviligne, irrégularité, 0."""
import numpy as np, sys
from PIL import Image
from scipy.ndimage import gaussian_filter

SEG = (36, 44, 24, 24, 48)
NU, NA = sum(SEG), 256
A0, A1 = -7.0, 13.0

def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * t
def bez(P, t):
    t = t[:, None]; P = [np.asarray(p, float) for p in P]
    return (1-t)**3*P[0] + 3*(1-t)**2*t*P[1] + 3*(1-t)*t*t*P[2] + t**3*P[3]

def coupe(a, plongeante, grand=False):      # grand : tube par vent de terre
    t = [np.linspace(0, 1, n) for n in SEG]
    raide = ss(-7, 0, a); barrel = ss(-0.3, 1.0, a) if plongeante else 0.0
    # Face : cloche douce au large, mur concave à la cassure, voûte du tube ensuite.
    houle = [(4.5, 0), (2.4, 0), (1.5, 1.0), (0, 1.0)]
    mur = [(1.7, -0.07), (0.55, -0.12), (-0.18, 0.40), (0, 1.0)] if plongeante else [(2.0, -0.05), (0.9, -0.05), (0.35, 0.55), (0, 1.0)]
    tube = [(0.80, -0.08), (-0.35, -0.12), (-1.20, 1.02), (0, 1.0)] if grand else [(0.75, -0.07), (-0.15, -0.10), (-0.85, 0.98), (0, 1.0)]
    P = [mix(mix(np.array(h, float), np.array(m, float), raide), np.array(b, float), barrel) for h, m, b in zip(houle, mur, tube)]
    face = bez(P, t[1])
    # Lèvre : jet balistique, épais à la racine, fin au bout.
    X = (1.30 if grand else 1.12) if plongeante else 0.22
    fin = np.clip(a, 0, 1.0) if plongeante else 0.35 * ss(0, 1, a)
    s = fin * t[2]; c = np.stack([X * s, 1 - s * s], 1)
    n = np.stack([2 * s, np.full_like(s, X)], 1); n /= np.linalg.norm(n, axis=1)[:, None]
    e0 = 0.13 * ss(-1.5, 0.6, a) if plongeante else 0.05 * ss(-1, 0.5, a)
    ep = e0 * (0.25 + 0.75 * (1 - t[2])) * np.sqrt(np.clip(1.0001 - t[2] ** 6, 0, 1))
    dessous, dessus = c, (c + n * ep[:, None])[::-1]
    # Dos : longue pente, puis la houle suivante au loin.
    xb = -60 * t[4] ** 2.6; larg = mix(3.6, 2.3, raide)
    yb = (1 + e0) / np.cosh(xb / larg) ** 2 + 0.55 / np.cosh((xb + 19) / 3.2) ** 2
    dos = np.stack([xb, yb], 1)
    # Eau devant, avec la gerbe qui remonte là où la lèvre s'abat.
    xt = P[0][0]; xf = xt + 34 * (1 - t[0]) ** 2.4
    yf = P[0][1] * np.exp(-((xf - xt) / 2.5) ** 2)
    if plongeante:
        g = 0.50 * ss(0.95, 2.2, a)
        yf = yf + g * np.exp(-((xf - ((1.53 if grand else 1.35) + 0.12 * max(a - 1, 0))) / 0.34) ** 2)
    devant = np.stack([xf, yf], 1)
    pts = np.concatenate([devant, face, dessous, dessus, dos])
    # Effondrement en rouleau de mousse, qui s'use ensuite.
    k = ss(2.3 if grand else 1.9, 5.0 if grand else 4.6, a) if plongeante else ss(0.2, 5.5, a)
    hb = mix(0.68, 0.36, ss(4, 13, a))
    B = [np.stack([1.75 + 34 * (1 - t[0]) ** 2.4, 0 * t[0]], 1),
         bez([(1.75, 0), (1.65, 0.45 * hb), (1.45, 0.95 * hb), (0.95, hb)], t[1]),
         np.stack([mix(0.95, 0.6, t[2]), np.full(SEG[2], hb) + 0.02 * t[2]], 1),
         np.stack([mix(0.6, 0.0, t[3]), np.full(SEG[3], hb + 0.02)], 1),
         np.stack([xb, (hb + 0.02) / np.cosh(xb / 3.4) ** 2 + 0.55 / np.cosh((xb + 19) / 3.2) ** 2], 1)]
    pts = mix(pts, np.concatenate(B), k)

    u = np.concatenate([np.full(n, i) for i, n in enumerate(SEG)]); tt = np.concatenate(t)
    ec = np.zeros(NU); tr = np.zeros(NU); om = np.zeros(NU); ir = np.zeros(NU)
    m0, m1, m2, m3, m4 = (u == i for i in range(5))
    y = pts[:, 1]; x = pts[:, 0]
    tr[m1] = ss(0.25, 1.0, y[m1]) * raide
    tr[m2] = tr[m3] = raide; tr[m4] = 0.5 * np.exp(x[m4] / 0.7) * raide
    if plongeante:
        ec[m2] = 0.75 * ss(0.55, 1.0, tt[m2]) * ss(0.1, 0.7, a)
        ec[m3] = (0.25 + 0.75 * ss(0.75, 0.0, tt[m3])) * ss(0.0, 0.5, a)
        ec[m4] = 0.55 * np.exp(x[m4] / 0.35) * ss(-0.4, 0.4, a)
        ec[m0] = np.maximum(ss(0.05, 0.22, y[m0]) * ss(0.9, 1.3, a), 0.75 * np.exp(-((x[m0] - 1.5) / 0.7) ** 2) * ss(0.95, 1.6, a))
        prof = ss(0.2, 1.4, a)      # l'intérieur s'assombrit quand la lèvre se referme
        om[m1] = prof * (0.35 + 0.5 * ss(0.0, 0.5, tt[m1])); om[m2] = 0.55 * prof
        om[m0] = 0.5 * prof * np.exp(-((x[m0] - 0.75) / 0.35) ** 2)
        k2 = ss(1.5, 3.0, a)
    else:
        av = a / 3.5                # la mousse descend de la crête vers le pied
        ec[m1] = ss(1 - av - 0.12, 1 - av + 0.12, tt[m1]) * ss(0, 0.4, a)
        ec[m2] = ec[m3] = ss(-0.1, 0.4, a); ec[m4] = np.exp(x[m4] / 0.5) * ss(-0.1, 0.5, a)
        k2 = ss(3.2, 5.0, a)
    ec[m1 | m2 | m3] = np.maximum(ec[m1 | m2 | m3], k2)
    ec[m0] = np.maximum(ec[m0], k2 * np.exp(-np.clip(x[m0] - 1.75, 0, 9) / 0.45))
    ec[m4] = np.maximum(ec[m4], k2 * (0.30 + 0.70 * np.exp(x[m4] / 2.2)) * np.exp(x[m4] / 14))   # traînée laissée derrière
    ec *= mix(1.0, 0.72, ss(6, 13, a)); om *= 1 - k2
    ir = ec * np.where(m4, np.exp(x / 1.5), 1.0)
    d = np.linalg.norm(np.diff(pts, axis=0), axis=1); arc = np.concatenate([[0], np.cumsum(d)])
    arc -= arc[SEG[0]]              # zéro au pied de la face
    return np.stack([x, y, ec, tr], 1), np.stack([om, arc, ir, 0 * x], 1)

ages = np.linspace(A0, A1, NA)
sortie = np.zeros((3, 2, NA, NU, 4), np.float32)
for f, (pl, gr) in enumerate(((True, False), (False, False), (True, True))):
    for i, a in enumerate(ages):
        sortie[f, 0, i], sortie[f, 1, i] = coupe(a, pl, gr)
sortie.tofile("data/vague3d.bin")

# Texture d'eau raccordable : R, G = pentes des risées ; B = écume (réseau de bulles) ; A = bruit doux.
N = 256; g = np.random.default_rng(4)
def bruit(sig):
    b = gaussian_filter(g.standard_normal((N, N)), sig, mode="wrap"); return b / b.std()
h = bruit(14) * 6 + bruit(6) * 2.6 + bruit(2.6) * 1.0
gx = np.roll(h, -1, 1) - np.roll(h, 1, 1); gy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
pts = g.random((150, 2)) * N; yy, xx = np.mgrid[0:N, 0:N]
wx = xx + 5 * bruit(9); wy = yy + 5 * bruit(9)
d = np.sort(np.stack([np.hypot((wx - p[0] + N/2) % N - N/2, (wy - p[1] + N/2) % N - N/2) for p in pts]), 0)
bords = 1 - np.clip((d[1] - d[0]) / 9, 0, 1)
ecume = np.clip(0.55 * bords + 0.25 + 0.16 * bruit(4) + 0.06 * bruit(1.2), 0, 1)
oct8 = lambda v: np.clip(v * 255, 0, 255).astype(np.uint8)
import os; os.makedirs("art/vague3d", exist_ok=True)
Image.fromarray(np.dstack([oct8(0.5 + gx / gx.std() * 0.16), oct8(0.5 + gy / gy.std() * 0.16), oct8(ecume), oct8(0.5 + 0.2 * bruit(10) + 0.06 * bruit(4))])).save("art/vague3d/eau.png")
print("ok", sortie.shape, sortie.nbytes)

if len(sys.argv) > 1:   # planche de contrôle
    import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
    fig, ax = plt.subplots(4, 4, figsize=(15, 9))
    for f in range(2):
        for j, a in enumerate([-4, -1.5, 0, 0.5, 1.0, 1.8, 3.0, 6.0]):
            i = int(round((a - A0) / (A1 - A0) * (NA - 1))); q = ax[f * 2 + j // 4][j % 4]; p = sortie[f, 0, i]
            q.plot(p[:, 0], p[:, 1], lw=.6, c="k"); q.scatter(p[:, 0], p[:, 1], c=p[:, 2], s=9, cmap="cool", vmin=0, vmax=1)
            q.set_xlim(-3.5, 3.5); q.set_ylim(-.3, 1.4); q.set_aspect("equal"); q.set_title(("plong " if f == 0 else "gliss ") + str(a), fontsize=8)
    plt.tight_layout(); plt.savefig(sys.argv[1], dpi=70)
