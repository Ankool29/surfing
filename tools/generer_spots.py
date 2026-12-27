#!/usr/bin/env python3
"""Vrais fonds du Finistère : relevé Litto3D (Shom-IGN, licence ouverte 2.0) → data/cote/<spot>.bin

1. Télécharger les dalles (100 à 420 Mo) : https://services.data.shom.fr/INSPIRE/telechargement/prepackageGroup/
   LITTO3D_FINISTR_2014_PACK_DL/prepackage/<dalle>/file/<dalle>.7z   (dalles de chaque spot : SPOTS ci-dessous)
2. En extraire les dossiers MNT5m dans un même dossier.
3. Niveaux de marée des ports (Shom, Références altimétriques maritimes) : https://services.data.shom.fr/INSPIRE/wfs
   ?service=WFS&request=GetFeature&version=2.0.0&typeNames=RAM_BDD_WLD_WGS84G_WFS:ram_3857&outputFormat=application/json
4. python3 tools/generer_spots.py <dossier MNT5m> <ram.json> <dossier de la carte, voir generer_carte.py> [dossier d'images]

Chaque spot est une bande tournée face au large : une ligne par pas de 5 m vers la terre, une colonne par pas de 5 m
le long du rivage (vers la gauche quand on regarde la mer). Fichier : altitude IGN69 en mètres, puis la même pour
ce qui n'est pas du sable (roche, falaise, colline) et −100 ailleurs ; nombres réels de 16 bits. Description : data/cote.json.
"""
import glob, json, math, re, sys
import numpy as np
from pyproj import Transformer
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates, uniform_filter

PAS, NX, NZ, LARGE = 5.0, 340, 600, 1000.0     # LARGE : mètres de mer devant le point de repère
# Point du rivage (longitude, latitude ; noms et places : géocodage de l'IGN), port de référence pour la marée,
# dalles, où chercher le pic (mètres le long du rivage, > 0 vers la gauche en regardant la mer), bout du nom sur la carte.
# Essayés et écartés : Tronoën (jamais 6 s de vague sur 40 jours), Penfoul (que de la roche au point donné par l'IGN).
SPOTS = {
    "dossen": {"nom": "Le Dossen", "ou": (-4.0600, 48.6985), "port": "Roscoff", "dalles": ["0180_6870"], "places": [-600, 600], "etiquette": [364, 20]},
    "minou": {"nom": "Le Petit Minou", "ou": (-4.6185, 48.3385), "port": "Le Dellec", "dalles": ["0135_6835"], "places": [-300, 300], "etiquette": [276, 98]},
    "lostmarch": {"nom": "Lostmarc'h", "ou": (-4.5570, 48.2100), "port": "Camaret-sur-Mer", "dalles": ["0135_6820", "0135_6815", "0140_6820", "0140_6815"], "places": [-240, 480], "etiquette": [276, 119]},
    "palue": {"nom": "La Palue", "ou": (-4.5553, 48.1994), "port": "Camaret-sur-Mer", "dalles": ["0135_6820", "0135_6815", "0140_6820", "0140_6815"], "places": [-420, 540], "etiquette": [276, 137]},
    "trepasses": {"nom": "Baie des Trépassés", "ou": (-4.7080, 48.0498), "port": "Port du Vorlen", "dalles": ["0125_6805", "0125_6800"], "places": [60, 540], "etiquette": [264, 157]},
    "tugen": {"nom": "Saint-Tugen", "ou": (-4.5950, 48.0128), "port": "Audierne (Quai Pelletan)", "dalles": ["0130_6800", "0135_6800", "0130_6795", "0135_6795"], "places": [-420, 420], "etiquette": [276, 176]},
    "torche": {"nom": "La Torche", "ou": (-4.3520, 47.8410), "orientation": -6, "port": "Saint-Guénolé", "dalles": ["0145_6775", "0145_6780", "0150_6775", "0150_6780"], "places": [-300, 420], "etiquette": [306, 197]},
    "porscarn": {"nom": "Pors Carn", "ou": (-4.3560, 47.8300), "orientation": 45, "port": "Saint-Guénolé", "dalles": ["0145_6775", "0150_6775"], "places": [-360, 480], "etiquette": [306, 215]},
}
L93 = Transformer.from_crs(4326, 2154, always_xy=True)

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
    x, y = L93.transform(*s["ou"])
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

def orientation(d, s):
    """Vers où regarde la plage, d'après sa pente entre −3 et +4 m, sur 400 m autour du point : degrés au nord de l'ouest."""
    x, y = L93.transform(*s["ou"])
    g = np.arange(-600, 601, PAS)
    X, Y = np.meshgrid(x + g, y + g)
    z = np.full(X.shape, np.nan)
    for (x0, y0), t in d.items():
        i, j = np.round((Y - y0) / PAS).astype(int), np.round((X - x0) / PAS).astype(int)
        ok = (i >= 0) & (i < 200) & (j >= 0) & (j < 200)
        z[ok] = t[i[ok], j[ok]]
    k = distance_transform_edt(np.isnan(z), return_distances=False, return_indices=True)
    z = gaussian_filter(z[tuple(k)], 6)
    gy, gx = np.gradient(z)
    m = (z > -3) & (z < 4) & (np.hypot(X - x, Y - y) < 400)
    return round(math.degrees(math.atan2(-gy[m].sum(), gx[m].sum())))

def abri(s, cote):
    """Part de la houle qui arrive jusqu'au spot pour 25 directions, de −90 à +90° au nord de l'ouest : rayons vers le
    large sur la vraie carte, étalés de 15° de part et d'autre (une houle n'arrive jamais d'une seule direction)."""
    terre, (x0, y0, x1, y1) = cote
    lo, la = s["ou"]
    R = 6378137
    px = lambda X, Y: ((X - x0) / (x1 - x0) * terre.shape[1], (y1 - Y) / (y1 - y0) * terre.shape[0])
    X, Y = math.radians(lo) * R, R * math.log(math.tan(math.pi / 4 + math.radians(la) / 2))
    e = 1 / math.cos(math.radians(la))                          # un mètre vaut plus en Mercator
    a0 = math.radians(s["orientation"])
    X, Y = X - 900 * e * math.cos(a0), Y + 900 * e * math.sin(a0)
    libre = {}
    for a in range(-130, 131, 2):
        r = np.arange(0, 60000, 120) * e
        u, v = px(X - r * math.cos(math.radians(a)), Y + r * math.sin(math.radians(a)))
        dedans = (u >= 0) & (v >= 0) & (u < terre.shape[1]) & (v < terre.shape[0])
        libre[a] = 0.0 if terre[v[dedans].astype(int), u[dedans].astype(int)].any() else 1.0
    t = []
    for c in np.linspace(-90, 90, 25):
        p = {a: math.exp(-((a - c) / 15) ** 2) for a in libre}
        t.append(round(math.sqrt(sum(p[a] * libre[a] for a in p) / sum(p.values())), 2))
    return t

def place(s, cote):
    """Point du spot sur la carte de 520 × 240 pixels (art/carte/finistere.png)."""
    x0, y0, x1, y1 = cote[1]
    X, Y = 6378137 * math.radians(s["ou"][0]), 6378137 * math.log(math.tan(math.pi / 4 + math.radians(s["ou"][1]) / 2))
    return [round((X - x0) / (x1 - x0) * 520, 1), round((y1 - Y) / (y1 - y0) * 240, 1)]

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
    fiches["spots"] = {}
    ports = {f["properties"]["site"]: f["properties"] for f in json.load(open(sys.argv[2]))["features"]}   # RAM du Shom
    relief = np.fromfile(sys.argv[3] + "/e.bil", "<f4").reshape(720, 1560)                                  # tools/generer_carte.py
    cote = relief > 0.6, json.load(open(sys.argv[3] + "/b.json"))
    for cle, s in SPOTS.items():
        s.setdefault("orientation", orientation(d, s))      # imposée là où une pointe fausse la mesure
        z, trous = bande(d, s)
        m = solide(z)
        np.stack([z, np.where(m, z, -100.0)]).astype("<f2").tofile(f"data/cote/{cle}.bin")
        p = ports[s["port"]]
        pas = 40.0 if s["places"][1] - s["places"][0] < 700 else 60.0
        ici = slice(int(NZ / 2 + s["places"][0] / PAS), int(NZ / 2 + s["places"][1] / PAS))
        estran = (z[:, ici] > -5) & (z[:, ici] < 2)
        roche = m[:, ici][estran].mean()
        fiches["spots"][cle] = {"nom": s["nom"], "orientation": s["orientation"], "port": s["port"], "niveau_moyen": round(p["nm"] + p["zh_ref"], 2),
            "demi_marnage": round((p["pmve"] - p["bmve"]) / 2 * 100 / 95, 2), "abri": abri(s, cote), "places": [*map(float, s["places"]), pas],
            "fond": "Plage de sable" if roche < 0.05 else ("Sable et rochers" if roche < 0.35 else "Fond rocheux"), "carte": place(s, cote), "etiquette": s["etiquette"], "nx": NX, "nz": NZ, "pas": PAS}
        print("%-20s regarde %4d° | hors relevé %2.0f %% | roche %2.0f %% | mer %.2f ± %.2f | abri ouest %.2f, nord-ouest %.2f, sud-ouest %.2f" % (s["nom"], s["orientation"], 100 * trous.mean(), 100 * roche, *[fiches["spots"][cle][k] for k in ("niveau_moyen", "demi_marnage")], *[fiches["spots"][cle]["abri"][k] for k in (12, 18, 6)]))
        if len(sys.argv) > 4:
            from PIL import Image
            c = np.clip((z + 12) / 40, 0, 1)
            img = np.stack([np.where(m, .8, c), c, np.where(z < 0.5, 1 - .5 * c, c * .6)], -1)
            Image.fromarray((img * 255).astype(np.uint8)).save(f"{sys.argv[4]}/{cle}.png")
    t = json.dumps(fiches, ensure_ascii=False, indent="\t")
    open("data/cote.json", "w").write(re.sub(r"\[\s+([-\d., \s]+?)\s+\]", lambda x: "[" + re.sub(r"\s+", " ", x.group(1)) + "]", t) + "\n")
