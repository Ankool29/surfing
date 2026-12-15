"""Prépare les images de la vue de face à partir des sorties PixelLab brutes (art/vague/brut/).
python3 tools/preparer_vague.py  → art/vague/fond.png (320×144), plongeant.png, glissant.png (8 images en bande), mousse.png (8 images raccordables)."""
from PIL import Image
import glob

BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

def bande(dossier):
    ims = [Image.open(f).convert("RGBA") for f in sorted(glob.glob(dossier + "/*.png"))[:8]]
    w, h = ims[0].size
    b = Image.new("RGBA", (w * 8, h))
    for i, im in enumerate(ims):
        b.paste(im, (i * w, 0))
    return b, ims

# Fond : 256 de large étendu à 320 en reflétant 32 colonnes de chaque côté (le soleil n'y est pas).
f = Image.open("art/vague/brut/fond.png").convert("RGBA")
g = Image.new("RGBA", (320, 144))
g.paste(f, (32, 0))
g.paste(f.crop((0, 0, 32, 144)).transpose(Image.FLIP_LEFT_RIGHT), (0, 0))
g.paste(f.crop((224, 0, 256, 144)).transpose(Image.FLIP_LEFT_RIGHT), (288, 0))
g.save("art/vague/fond.png")

def fondu_bords(dossier, gauche=16, droite=32):
    """Bords du sprite effacés progressivement (tramage) : plus de coupure verticale nette sur le décor."""
    b, ims = bande(dossier)
    w, h = ims[0].size
    px = b.load()
    for i in range(8):
        for y in range(h):
            for x in range(w):
                if x < gauche:
                    a = (x + 0.5) / gauche
                elif x >= w - droite:
                    a = (w - x - 0.5) / droite
                else:
                    continue
                if (BAYER[y % 4][x % 4] + 0.5) / 16 > a:
                    px[i * w + x, y] = (0, 0, 0, 0)
    return b

fondu_bords("art/vague/brut/ap").save("art/vague/plongeant.png")
fondu_bords("art/vague/brut/ag").save("art/vague/glissant.png")

# Mousse raccordable : les 24 dernières colonnes passent progressivement (tramage, sans nouvelle couleur)
# sur les 24 premières, puis on coupe à 168 de large.
_, ims = bande("art/vague/brut/am")
R = 24
sortie = Image.new("RGBA", (168 * 8, 64))
for i, im in enumerate(ims):
    t = im.crop((0, 0, 168, 64))
    px, src = t.load(), im.load()
    for x in range(R):
        a = (x + 0.5) / R   # 0 : côté fin de bande, 1 : début intact
        for y in range(64):
            if (BAYER[y % 4][x % 4] + 0.5) / 16 > a:
                px[x, y] = src[168 + x, y]
    sortie.paste(t, (i * 168, 0))
sortie.save("art/vague/mousse.png")
print("ok", g.size, sortie.size)
