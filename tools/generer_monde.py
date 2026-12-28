#!/usr/bin/env python3
"""Vrais fonds hors de France : relevés de la NOAA lus à distance → data/cote/<spot>.bin et data/cote_<region>.json

python3 tools/generer_monde.py <region> <dossier>     fonds et fiche de la région, relief de sa carte (<region>.bil), images de contrôle
python3 tools/generer_monde.py monde <dossier>        planisphère (monde.bil) et data/regions.json
Puis tools/generer_carte.py <dossier> <region ou monde> dessine la carte.
Même format que tools/generer_spots.py, qui fournit les mesures communes. Altitudes ramenées au niveau moyen de la mer.
Convention du jeu : degrés au nord de l'ouest (0 regarde l'ouest, 90 le nord, −90 le sud)."""
import io, json, math, os, re, sys, urllib.request
import numpy as np
import rasterio
from rasterio.transform import from_origin
from rasterio.vrt import WarpedVRT
from rasterio.enums import Resampling
from pyproj import Transformer
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generer_spots as commun

os.environ.setdefault("GDAL_DISABLE_READDIR_ON_OPEN", "EMPTY_DIR")
NOAA = "/vsicurl/https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/dem/"
TUILES = "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/%d/%d/%d.png"       # relief mondial (Terrain Tiles), pour les cartes
PAS, NX, NZ, LARGE = commun.PAS, commun.NX, commun.NZ, commun.LARGE
OAHU, MAUI = "USACE_Oahu_HI_LMSL_DEM_2013_9365", "USACE_Maui_HI_LMSL_DEM_2013_9337"
HAWAII = "NCEI_ninth_Topobathy_Hawaii_9428"
CAL, CAL14 = "California_Topobathy_DEM_Interp_8684", "USACE_California_Topobathy_DEM_2014_5189"
# demi_marnage : moitié de l'écart moyen entre la plus haute et la plus basse mer du jour (GT), station NOAA la plus proche.
# abri_min : part de la houle qui contourne la pointe jusqu'au spot (choix de jeu).
# zero : niveau moyen de la mer dans l'altitude du relevé (MSL − NAVD88 de la même station ; 0 si le relevé part déjà du niveau moyen).
# Les houles et le vent de chaque région se règlent dans data/cote_<region>.json, que cet outil ne touche pas.
REGIONS = {
    "oahu": {"nom": "Oahu, Hawaii", "utm": 32604, "source": "Fonds : NOAA, USACE    Relief : Terrain Tiles", "carte": [-158.62, 21.19, -157.33], "monde": [-157.9, 21.4], "etiquette_monde": [62, 132], "spots": {
        # places : là où chercher le pic, en mètres le long du rivage (> 0 vers la gauche en regardant la mer)
        "waikiki": {"nom": "Waikiki", "ou": (-157.8275, 21.2752), "places": [-500, 500], "etiquette": [304, 224]},
        "pipeline": {"nom": "Pipeline", "ou": (-158.0530, 21.6645), "places": [-300, 300], "etiquette": [206, 28]},
        "sunset": {"nom": "Sunset Beach", "ou": (-158.0420, 21.6785), "orientation": 40, "places": [-300, 300], "etiquette": [210, 14]},
        "waimea": {"nom": "Waimea Bay", "ou": (-158.0640, 21.6410), "places": [-200, 200], "etiquette": [202, 43]},
    }, "releves": [OAHU, HAWAII], "demi_marnage": 0.29, "zero": 0.0, "fond": "Récif de corail"},          # Honolulu, 1612340
    "maui": {"nom": "Maui, Hawaii", "utm": 32604, "source": "Fonds : NOAA, USACE    Relief : Terrain Tiles", "carte": [-157.45, 20.47, -155.85], "monde": [-156.3, 20.8], "etiquette_monde": [62, 150], "spots": {
        "honolua": {"nom": "Honolua Bay", "ou": (-156.6385, 21.0150), "places": [-300, 300], "etiquette": [240, 32]},
        "hookipa": {"nom": "Ho'okipa", "ou": (-156.3580, 20.9345), "orientation": 72, "places": [-300, 300], "etiquette": [340, 40]},
    }, "releves": [MAUI, HAWAII], "demi_marnage": 0.34, "zero": 0.0, "fond": "Récif de corail"},          # Kahului, 1615680
    "californie": {"nom": "Californie", "utm": 32610, "source": "Fonds : NOAA, USACE    Relief : Terrain Tiles", "carte": [-128.5, 33.25, -115.4], "monde": [-121.0, 36.0], "etiquette_monde": [70, 82], "spots": {
        "oceanbeach": {"nom": "Ocean Beach", "ou": (-122.5110, 37.7600), "places": [-500, 500], "fond": "Bancs de sable", "etiquette": [222, 30]},
        "mavericks": {"nom": "Mavericks", "ou": (-122.5000, 37.4965), "orientation": -20, "places": [-300, 300], "fond": "Récif profond", "etiquette": [222, 48]},
        "steamer": {"nom": "Steamer Lane", "ou": (-122.0275, 36.9515), "places": [-200, 300], "fond": "Dalle rocheuse", "etiquette": [232, 72]},
        "cowells": {"nom": "Cowell's", "ou": (-122.0235, 36.9610), "orientation": -115, "abri_min": 0.35, "places": [-300, 200], "fond": "Sable et rochers", "etiquette": [232, 90]},
        "malibu": {"nom": "Malibu", "ou": (-118.6800, 34.0350), "orientation": -88, "places": [-300, 300], "fond": "Galets et sable", "releves": [CAL14, CAL], "demi_marnage": 0.83, "zero": 0.79, "etiquette": [350, 218]},      # Santa Monica, 9410840
    }, "releves": [CAL, CAL14], "demi_marnage": 0.89, "zero": 0.97},                                         # San Francisco, 9414290
}

def ouvrir(dossier):
    x = urllib.request.urlopen("https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/?list-type=2&max-keys=1000&prefix=dem/" + dossier + "/").read().decode()
    return rasterio.open(NOAA + [k for k in re.findall("<Key>(.*?)</Key>", x) if k.endswith(".vrt")][0][4:])

def carre(dossier, lo, la, t, utm, demi=2000.0):
    """Relevé moyenné à 5 m sur un carré autour du point, en mètres UTM, nord en haut des rangs croissants."""
    x, y = t.transform(lo, la)
    n = int(2 * demi / PAS) + 1
    x0, y1 = x - demi - PAS / 2, y + demi + PAS / 2
    r = ouvrir(dossier)
    with WarpedVRT(r, crs=f"EPSG:{utm}", transform=from_origin(x0, y1, PAS, PAS), width=n, height=n, resampling=Resampling.average, src_nodata=r.nodata, nodata=-99999) as v:
        z = v.read(1).astype(np.float32)
    z[(z < -500) | (z > 5000)] = np.nan
    return z[::-1], x - demi, y - demi

def emprise(lo0, la0, lo1):
    merc = lambda lo, la: (6378137 * math.radians(lo), 6378137 * math.log(math.tan(math.pi / 4 + math.radians(la) / 2)))
    x0, y0 = merc(lo0, la0)
    x1, _ = merc(lo1, la0)
    return [x0, y0, x1, y0 + (x1 - x0) * 240 / 520]

def relief(b, zoom):
    """Altitudes de l'emprise en 1560 × 720 points, d'après les tuiles mondiales."""
    M = 6378137 * math.pi
    c = lambda x: (x + M) / (2 * M) * 2 ** zoom
    x = c(b[0] + (np.arange(1560) + .5) / 1560 * (b[2] - b[0]))
    y = 2 ** zoom - c(b[3] - (np.arange(720) + .5) / 720 * (b[3] - b[1]))
    X, Y = np.meshgrid(x, y)
    e = np.zeros(X.shape, "<f4")
    for tx in range(int(x.min()), int(x.max()) + 1):
        for ty in range(int(y.min()), int(y.max()) + 1):
            i = np.array(Image.open(io.BytesIO(urllib.request.urlopen(TUILES % (zoom, tx % 2 ** zoom, ty)).read())).convert("RGB")).astype(np.float64)
            z = i[..., 0] * 256 + i[..., 1] + i[..., 2] / 256 - 32768
            m = (X.astype(int) == tx) & (Y.astype(int) == ty)
            e[m] = z[((Y[m] - ty) * 256).astype(int), ((X[m] - tx) * 256).astype(int)]
    return e

def ecrire(chemin, d):
    tx = json.dumps(d, ensure_ascii=False, indent="\t")
    open(chemin, "w").write(re.sub(r"\[\s+([-\d., \s]+?)\s+\]", lambda x: "[" + re.sub(r"\s+", " ", x.group(1)) + "]", tx) + "\n")

if __name__ == "__main__":
    cle_r, dossier = sys.argv[1:3]
    if cle_r == "monde":                     # le planisphère : une image et la place de chaque région
        b = emprise(-180, -52, 180)
        relief(b, 3).tofile(f"{dossier}/monde.bil")
        niveaux = json.load(open("data/caracteres.json"))
        tout = {"finistere": {"nom": "Finistère", "monde": [-4.6, 48.3], "etiquette_monde": [214, 72], "spots": json.load(open("data/cote.json"))["spots"]}, **REGIONS}
        ecrire("data/regions.json", {k: {"nom": r["nom"], "carte": commun.place({"ou": r["monde"]}, (None, b)), "etiquette": r["etiquette_monde"],
            "spots": len(r["spots"]), "niveaux": [min(niveaux[c]["niveau"] for c in r["spots"]), max(niveaux[c]["niveau"] for c in r["spots"])]} for k, r in tout.items()})
        sys.exit()
    R = REGIONS[cle_r]
    t = Transformer.from_crs(4326, R["utm"], always_xy=True)
    commun.L93 = t
    b = emprise(*R["carte"])
    x0, y0, x1, y1 = b
    if not os.path.exists(f"{dossier}/{cle_r}.bil"):
        relief(b, 11 if x1 - x0 < 300000 else 8).tofile(f"{dossier}/{cle_r}.bil")
    e = np.fromfile(f"{dossier}/{cle_r}.bil", "<f4").reshape(720, 1560)
    cote = e > 0.6, [x0, y0, x1, y1]
    chemin = f"data/cote_{cle_r}.json"
    fiches = json.load(open(chemin)) if os.path.exists(chemin) else {}
    fiches.update({"nom": R["nom"], "source": R["source"], "spots": {}})
    for cle, s in R["spots"].items():
        s = {**{k: R[k] for k in ("releves", "demi_marnage", "zero", "fond") if k in R}, **s}
        z, bx, by = carre(s["releves"][0], *s["ou"], t, R["utm"])
        z2, _, _ = carre(s["releves"][1], *s["ou"], t, R["utm"])
        manque = np.isnan(z)
        z = np.where(manque, z2, z) - s["zero"]
        d = {(bx, by): z}
        g = commun.gaussian_filter(np.where(np.isnan(z), -30, z), 6)
        gy, gx = np.gradient(g)
        n = z.shape[0]
        yy, xx = np.mgrid[:n, :n]
        m = (g > -1.5) & (g < 3) & (np.hypot(yy - n // 2, xx - n // 2) * PAS < 350)
        s.setdefault("orientation", round(math.degrees(math.atan2(-gy[m].sum(), gx[m].sum()))))
        b, trous = commun.bande(d, s)
        m = commun.solide(b)
        np.stack([b, np.where(m, b, -100.0)]).astype("<f2").tofile(f"data/cote/{cle}.bin")
        fiches["spots"][cle] = {"nom": s["nom"], "orientation": s["orientation"], "niveau_moyen": 0.0, "demi_marnage": s["demi_marnage"], "abri": [max(a, s.get("abri_min", 0.0)) for a in commun.abri(s, cote)],
            "places": [*map(float, s["places"]), 40.0], "fond": s["fond"], "carte": commun.place(s, cote), "etiquette": s["etiquette"], "nx": NX, "nz": NZ, "pas": PAS}
        print(s["nom"], "regarde", s["orientation"], "| complété %.0f %%, hors relevé %.0f %%" % (100 * manque.mean(), 100 * trous.mean()), "| abri", fiches["spots"][cle]["abri"], fiches["spots"][cle]["carte"])
        print("   profil au milieu, tous les 50 m vers la terre :", [round(float(x), 1) for x in np.median(b[:, 280:320], 1)[::10]])
        c = np.clip((b + 12) / 24, 0, 1)
        Image.fromarray((np.stack([np.where(m, .8, c), c, np.where(b < 0.2, 1 - .5 * c, c * .5)], -1) * 255).astype(np.uint8)).save(f"{dossier}/{cle}.png")
    ecrire(chemin, fiches)
