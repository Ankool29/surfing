#!/usr/bin/env python3
"""Une palette de 40 à 48 couleurs par ambiance, tirée des images avant palette (/tmp/brut_*.png, tools/planche_ambiances.gd).

python3 tools/generer_palettes.py [nom…]   → data/palettes/<nom>.txt (un nom donné : palette refaite de zéro)
Regroupement en espace OKLab (écarts proches de ceux que voit l'œil). Les couleurs du surfeur sont toujours présentes.
"""
import glob, json, sys
import numpy as np
from PIL import Image
from scipy.cluster.vq import kmeans2

M1 = np.array([[.4122214708, .5363325363, .0514459929], [.2119034982, .6806995451, .1073969566], [.0883024619, .2817188376, .6299787005]])
M2 = np.array([[.2104542553, .7936177850, -.0040720468], [1.9779984951, -2.4285922050, .4505937099], [.0259040371, .7827717662, -.8086757660]])
lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
srgb = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 0) ** (1 / 2.4) - .055)
oklab = lambda c: np.cbrt(lin(c) @ M1.T) @ M2.T
retour = lambda l: np.clip(srgb((l @ np.linalg.inv(M2).T) ** 3 @ np.linalg.inv(M1).T), 0, 1)

amb = json.load(open("data/ambiances.json"))
SURFEUR = [((.80, .52, .37), "jps"), ((.80, .27, .25), "js"), ((.95, .52, .22), "j"), ((.17, .20, .31), "jo"), ((.20, .42, .48), "j")]
for nom in sys.argv[1:] or amb:
    a = amb[nom]
    fixes = []
    for c, tons in SURFEUR:
        c, j, o = np.array(c), np.array(a["corps_jour"]), np.array(a["corps_ombre"])
        t = {"j": c * j * 1.18, "p": c * (.7 * j + .3 * o), "s": c * o, "o": c * o}
        fixes += [np.clip(t[k], 0, 1) for k in tons]
    fixes = oklab(np.array(fixes))
    garde = nom not in sys.argv[1:]                              # palette validée : gardée entière, complétée de 8 nuances
    if garde:
        base = open(f"art/reference/palettes/{nom}.txt").read().split()
        fixes = oklab(np.array([[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in base]))
    px = np.concatenate([np.asarray(Image.open(f).convert("RGB")).reshape(-1, 3)[::2] for f in sorted(glob.glob(f"/tmp/brut_{nom}_*.png"))]) / 255.0
    lab = oklab(px) * [1, 1.6, 1.6]
    # Les teintes rares (lumière dans la crête, tube) comptent autant que les grands aplats du ciel : un seul point par case.
    cle = np.unique(np.round(lab / .018).astype(int), axis=0, return_index=True, return_counts=True)
    pts, poids = lab[cle[1]], np.minimum(cle[2], 60) ** .5
    r = np.random.default_rng(4)
    k = 8 if garde else 40 - len(fixes)
    tir = pts[r.choice(len(pts), 24000, p=poids / poids.sum())]
    if garde:
        ecart = np.min(((tir[:, None] - (fixes * [1, 1.6, 1.6])[None]) ** 2).sum(-1), 1)
        tir = tir[ecart > np.quantile(ecart, .80)]
    centres, _ = kmeans2(tir, k, minit="++", seed=4, iter=40)
    tout = np.vstack([centres / [1, 1.6, 1.6], fixes])
    tout = tout[np.argsort(tout[:, 0])]
    open(f"data/palettes/{nom}.txt", "w").write("".join("%02x%02x%02x\n" % tuple(int(round(v * 255)) for v in c) for c in retour(tout)))
    print(nom, len(tout), "couleurs")
