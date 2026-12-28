#!/usr/bin/env python3
"""Vrais fonds hors de France : relevés de la NOAA lus à distance → data/cote/<spot>.bin et data/cote_<region>.json

python3 tools/generer_monde.py <region> [dossier d'images]
Même format que tools/generer_spots.py, qui fournit les mesures communes. Altitudes ramenées au niveau moyen de la mer.
Convention du jeu : degrés au nord de l'ouest (0 regarde l'ouest, 90 le nord, −90 le sud)."""
import json, math, os, re, sys
import numpy as np
import rasterio
from rasterio.windows import from_bounds
from rasterio.enums import Resampling
from pyproj import Transformer
from scipy.ndimage import distance_transform_edt, map_coordinates
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generer_spots as commun

os.environ.setdefault("GDAL_DISABLE_READDIR_ON_OPEN", "EMPTY_DIR")
NOAA = "/vsicurl/https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/dem/"
PAS, NX, NZ, LARGE = commun.PAS, commun.NX, commun.NZ, commun.LARGE
REGIONS = {
    "oahu": {
        "nom": "Oahu, Hawaii", "utm": 32604, "source": "Fonds : NOAA, USACE (2013)",
        # Marée de Honolulu, station NOAA 1612340 : moitié de l'écart entre pleine et basse mer moyennes de vive-eau (GT).
        "demi_marnage": 0.29,
        "releve": "USACE_Oahu_HI_LMSL_DEM_2013_9365", "large": "NCEI_ninth_Topobathy_Hawaii_9428", "carte": [-158.62, 21.19, -157.33],
        "spots": {
            "waikiki": {"nom": "Waikiki", "ou": (-157.8275, 21.2752), "places": [-500, 500], "etiquette": [304, 224]},
            "pipeline": {"nom": "Pipeline", "ou": (-158.0530, 21.6645), "places": [-300, 300], "etiquette": [212, 22]},
        }},
}

def ouvrir(dossier):
    import urllib.request
    x = urllib.request.urlopen("https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/?list-type=2&max-keys=1000&prefix=dem/" + dossier + "/").read().decode()
    return rasterio.open(NOAA + [k for k in re.findall("<Key>(.*?)</Key>", x) if k.endswith(".vrt")][0][4:])

def carre(r, lo, la, t, demi=2000.0):
    """Relevé moyenné à 5 m sur un carré autour du point, en mètres UTM, nord en haut des rangs croissants."""
    x, y = t.transform(lo, la)
    n = int(2 * demi / PAS) + 1
    dl, dp = demi * 1.05 / (111320 * math.cos(math.radians(la))), demi * 1.05 / 110600
    w = from_bounds(lo - dl, la - dp, lo + dl, la + dp, r.transform)
    m = int(2.1 * demi / PAS)
    z = r.read(1, window=w, out_shape=(m, m), resampling=Resampling.average, boundless=True, masked=True).astype(np.float32).filled(np.nan)
    z[(z < -500) | (z > 5000)] = np.nan
    g = (np.arange(n) - n // 2) * PAS
    X, Y = np.meshgrid(x + g, y + g)
    LO, LA = t.transform(X, Y, direction="INVERSE")
    return map_coordinates(z, [(la + dp - LA) / (2 * dp) * m - .5, (LO - lo + dl) / (2 * dl) * m - .5], order=1, cval=np.nan), x + g[0], y + g[0]

if __name__ == "__main__":
    cle_r = sys.argv[1]
    R = REGIONS[cle_r]
    t = Transformer.from_crs(4326, R["utm"], always_xy=True)
    commun.L93 = t
    fin, gros = ouvrir(R["releve"]), ouvrir(R["large"])
    # Terres de la région, en Mercator, pour l'abri et la carte du jeu.
    lo0, la0, lo1 = R["carte"]
    merc = lambda lo, la: (6378137 * math.radians(lo), 6378137 * math.log(math.tan(math.pi / 4 + math.radians(la) / 2)))
    x0, y0 = merc(lo0, la0); x1, _ = merc(lo1, la0); y1 = y0 + (x1 - x0) * 240 / 520
    dossier = sys.argv[2]
    if not os.path.exists(f"{dossier}/{cle_r}.bil"):
        from rasterio.vrt import WarpedVRT
        from rasterio.transform import from_bounds as tf
        with WarpedVRT(ouvrir(R["large"]), crs="EPSG:3857", transform=tf(x0, y0, x1, y1, 1560, 720), width=1560, height=720, resampling=Resampling.nearest, src_nodata=ouvrir(R["large"]).nodata, nodata=-9999) as v:
            e = v.read(1).astype("<f4")
        e[(e < -9000) | (e > 9000) | np.isnan(e)] = -100
        e.tofile(f"{dossier}/{cle_r}.bil")
        json.dump([x0, y0, x1, y1], open(f"{dossier}/{cle_r}.json", "w"))
    e = np.fromfile(f"{dossier}/{cle_r}.bil", "<f4").reshape(720, 1560)
    cote = e > 0.6, [x0, y0, x1, y1]
    chemin = f"data/cote_{cle_r}.json"
    fiches = json.load(open(chemin)) if os.path.exists(chemin) else {}
    fiches.update({"nom": R["nom"], "source": R["source"], "spots": {}})
    for cle, s in R["spots"].items():
        z, bx, by = carre(fin, *s["ou"], t)
        z2, _, _ = carre(gros, *s["ou"], t)
        manque = np.isnan(z)
        z = np.where(manque, z2, z)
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
        fiches["spots"][cle] = {"nom": s["nom"], "orientation": s["orientation"], "niveau_moyen": 0.0, "demi_marnage": R["demi_marnage"], "abri": commun.abri(s, cote),
            "places": [*map(float, s["places"]), 40.0], "fond": "Récif de corail", "carte": commun.place(s, cote), "etiquette": s.get("etiquette", commun.place(s, cote)), "nx": NX, "nz": NZ, "pas": PAS}
        print(s["nom"], "regarde", s["orientation"], "| complété %.0f %%, hors relevé %.0f %%" % (100 * manque.mean(), 100 * trous.mean()), "| abri", fiches["spots"][cle]["abri"], fiches["spots"][cle]["carte"])
        print("   profil au milieu, tous les 50 m vers la terre :", [round(float(x), 1) for x in np.median(b[:, 280:320], 1)[::10]])
        from PIL import Image
        c = np.clip((b + 12) / 24, 0, 1)
        Image.fromarray((np.stack([np.where(m, .8, c), c, np.where(b < 0.2, 1 - .5 * c, c * .5)], -1) * 255).astype(np.uint8)).save(f"{dossier}/{cle}.png")
    tx = json.dumps(fiches, ensure_ascii=False, indent="\t")
    open(chemin, "w").write(re.sub(r"\[\s+([-\d., \s]+?)\s+\]", lambda x: "[" + re.sub(r"\s+", " ", x.group(1)) + "]", tx) + "\n")
