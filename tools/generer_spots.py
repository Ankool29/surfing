#!/usr/bin/env python3
"""Vrais fonds du Finistère : relevé Litto3D (Shom-IGN, licence ouverte 2.0) → data/cote/<spot>.bin

1. Télécharger les dalles (100 à 420 Mo) : https://services.data.shom.fr/INSPIRE/telechargement/prepackageGroup/
   LITTO3D_FINISTR_2014_PACK_DL/prepackage/<dalle>/file/<dalle>.7z   (dalles de chaque spot : SPOTS ci-dessous)
2. En extraire les dossiers MNT5m dans un même dossier.
3. python3 tools/generer_spots.py <dossier>

Chaque spot est une bande tournée face au large : une ligne par pas de 5 m vers la terre, une colonne par pas de 5 m
le long du rivage (vers la gauche quand on regarde la mer). Fichier : altitude IGN69 en mètres, puis la même pour
ce qui n'est pas du sable (roche, falaise, colline) et −100 ailleurs ; nombres réels de 16 bits. Description : data/cote.json.
"""
import glob, json, math, re, sys
import numpy as np
from pyproj import Transformer
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates, uniform_filter

PAS, NX, NZ, LARGE = 5.0, 340, 600, 1000.0     # LARGE : mètres de mer devant le point de repère
# longitude, latitude d'un point du rivage ; orientation : degrés dont la plage regarde au nord de l'ouest
SPOTS = {
    "lostmarch": {"nom": "Lostmarc'h", "ou": (-4.5570, 48.2100), "orientation": 0.0, "dalles": ["0135_6820", "0135_6815"]},
    "trepasses": {"nom": "Baie des Trépassés", "ou": (-4.7080, 48.0498), "orientation": 10.0, "dalles": ["0125_6805", "0125_6800"]},
}

def dalles(dossier):
    d = {}
    for f in glob.glob(dossier + "/**/*MNT5m*/**/*.asc", recursive=True) or glob.glob(dossier + "/**/*.asc", recursive=True):
        t = open(f).read().split("\n", 6)
        h = {l.split()[0].lower(): float(l.split()[1]) for l in t[:6]}
        if h["cellsize"] == PAS:
            g = np.array(t[6].split(), np.float32).reshape(int(h["nrows"]), int(h["ncols"]))
            g[g < -9000] = np.nan
            d[(h["xllcenter"], h["yllcenter"])] = g[::-1]
    return d

def bande(d, s):
    x, y = Transformer.from_crs(4326, 2154, always_xy=True).transform(*s["ou"])
    a = math.radians(-s["orientation"])
    ex, ez = np.array([math.cos(a), math.sin(a)]), np.array([math.sin(a), -math.cos(a)])
    u, v = (np.arange(NX) * PAS - LARGE)[:, None], ((np.arange(NZ) - (NZ - 1) / 2) * PAS)[None]
    X, Y = x + u * ex[0] + v * ez[0], y + u * ex[1] + v * ez[1]
    z = np.full(X.shape, np.nan, np.float32)
    for (x0, y0), g in d.items():
        c = [(Y - y0) / PAS, (X - x0) / PAS]
        ici = (c[0] >= -.5) & (c[0] <= g.shape[0] - .5) & (c[1] >= -.5) & (c[1] <= g.shape[1] - .5) & np.isnan(z)
        if ici.any():
            z[ici] = map_coordinates(g, [np.clip(c[0][ici], 0, g.shape[0] - 1), np.clip(c[1][ici], 0, g.shape[1] - 1)], order=1, cval=np.nan)
    trous = np.isnan(z)
    i = distance_transform_edt(trous, return_distances=False, return_indices=True)
    return z[tuple(i)], trous

def solide(z):
    """Ce qui n'est pas du sable : relief accidenté ou terrain haut. Le sable est lisse, même en pente."""
    lisse = uniform_filter(z, 7)
    rude = np.sqrt(np.maximum(uniform_filter((z - gaussian_filter(z, 1.5)) ** 2, 5), 0))
    m = (rude > 0.22) & (z > -4.5) | (lisse > 11.0)
    m = uniform_filter(m.astype(np.float32), 5) > 0.45          # ni cailloux isolés, ni trous
    return m

if __name__ == "__main__":
    d = dalles(sys.argv[1])
    fiches = json.load(open("data/cote.json"))
    for cle, s in SPOTS.items():
        z, trous = bande(d, s)
        m = solide(z)
        np.stack([z, np.where(m, z, -100.0)]).astype("<f2").tofile(f"data/cote/{cle}.bin")
        fiches["spots"].setdefault(cle, {}).update({"nom": s["nom"], "orientation": s["orientation"], "nx": NX, "nz": NZ, "pas": PAS})
        print(s["nom"], "hors relevé %.0f %%" % (100 * trous.mean()), "| altitudes %.1f à %.1f m" % (z.min(), z.max()), "| solide %.0f %%" % (100 * m.mean()))
        if len(sys.argv) > 2:
            from PIL import Image
            c = np.clip((z + 12) / 40, 0, 1)
            img = np.stack([np.where(m, .8, c), c, np.where(z < 0.5, 1 - .5 * c, c * .6)], -1)
            Image.fromarray((img * 255).astype(np.uint8)).save(f"{sys.argv[2]}/{cle}.png")
    t = json.dumps(fiches, ensure_ascii=False, indent="\t")
    open("data/cote.json", "w").write(re.sub(r"\[\s+([-\d., \s]+?)\s+\]", lambda x: "[" + re.sub(r"\s+", " ", x.group(1)) + "]", t) + "\n")
