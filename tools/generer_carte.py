#!/usr/bin/env python3
"""Carte du Finistère → art/carte/finistere.png (rouge : distance à la côte, vert : lumière sur le relief, bleu : altitude)
et art/carte/bruit.png (trois grains). Les couleurs viennent de shaders/carte.gdshader et de l'ambiance du jour.

1. python3 tools/generer_carte.py telecharger <dossier>   relief de l'IGN (Géoplateforme, licence ouverte 2.0) : e.bil et b.json
2. python3 tools/generer_carte.py <dossier>               les deux images
tools/generer_spots.py se sert du même dossier (abri de la houle, place des spots sur la carte)."""
import json, os, sys, urllib.request
import numpy as np

EMPRISE = [-763624.9102659196, 6050476.197754692, -336184.8621956862, 6247756.219940954]     # EPSG:3857
L, H, SUR = 520, 240, 3
URL = ("https://data.geopf.fr/wms-r/wms?SERVICE=WMS&VERSION=1.3.0&REQUEST=GetMap&LAYERS=ELEVATION.ELEVATIONGRIDCOVERAGE&STYLES="
       "&CRS=EPSG:3857&BBOX=%s&WIDTH=%d&HEIGHT=%d&FORMAT=image/x-bil;bits=32")

if sys.argv[1] == "telecharger":
    urllib.request.urlretrieve(URL % (",".join(map(str, EMPRISE)), L * SUR, H * SUR), sys.argv[2] + "/e.bil")
    json.dump(EMPRISE, open(sys.argv[2] + "/b.json", "w"))
    sys.exit()

from PIL import Image
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter, label
E = np.fromfile(sys.argv[1] + "/e.bil", "<f4").reshape(H * SUR, L * SUR)
T = E > 0.6
n, _ = label(T)
T &= np.bincount(n.ravel())[n] > 25                       # pas d'îlot de moins d'un pixel
bloc = lambda a: a.reshape(H, SUR, L, SUR).mean((1, 3))
terre = bloc(T.astype(float)) > .5
alt = np.maximum(bloc(np.where(T, E, 0)), 0) * terre
gy, gx = np.gradient(gaussian_filter(alt, .6))
lumiere = np.clip(.56 + (gx * .62 + gy * .55) * .040, 0, 1)
octet = lambda a: np.clip(np.round(a * 255), 0, 255).astype(np.uint8)
os.makedirs("art/carte", exist_ok=True)
Image.fromarray(octet(np.stack([.5 + (edt(~terre) - edt(terre)) / 64, lumiere, alt / 400], -1))).save("art/carte/finistere.png")
r = np.random.default_rng(4)
def grain(s):
    g = gaussian_filter(r.standard_normal((H, L)), s, mode="wrap")
    return (g - g.mean()) / g.std()
Image.fromarray(octet(np.stack([.5 + grain(s) / 8 for s in (2, 6, 14)], -1))).save("art/carte/bruit.png")
