#!/usr/bin/env python3
"""Corps du surfeur et planche, sculptés par calcul (docs/ETAPE11.md) → data/surfeur3d.bin

Pose de repos : debout, face à +z, main gauche (côté « av ») vers +x, bras écartés à 45°. Les articulations REPOS
sont recopiées dans data/surfeur3d.json : CorpsSurfeur y accroche le squelette.
Fichier : pour chaque maillage (corps, planche), int32 nb sommets, nb indices, puis float32 [position 3, normale 3,
os 4, poids 4] par sommet, puis int32 indices.
"""
import json
import numpy as np
from skimage.measure import marching_cubes
import fast_simplification as fs

A = np.array
D = 2 ** -0.5
REPOS = {
    "hanche": A([0, .95, 0]), "taille": A([0, 1.11, 0]), "cou": A([0, 1.49, -.005]), "tete": A([0, 1.69, .015]),
}
for c, s in (("av", 1), ("ar", -1)):
    REPOS["epaule_" + c] = A([s * .185, 1.435, -.01])
    REPOS["coude_" + c] = REPOS["epaule_" + c] + A([s * D, -D, 0]) * .28
    REPOS["main_" + c] = REPOS["coude_" + c] + A([s * D, -D, 0]) * .27
    REPOS["doigts_" + c] = REPOS["main_" + c] + A([s * D, -D, 0]) * .16
    REPOS["cuisse_" + c] = A([s * .095, .93, 0])
    REPOS["genou_" + c] = A([s * .105, .50, .01])
    REPOS["pied_" + c] = A([s * .105, .08, -.02])
    REPOS["orteils_" + c] = A([s * .125, .03, .17])
OS = [("bassin", "hanche", "taille"), ("torse", "taille", "cou"), ("tete", "cou", "tete")]
for c in ("av", "ar"):
    OS += [("cuisse_" + c, "cuisse_" + c, "genou_" + c), ("tibia_" + c, "genou_" + c, "pied_" + c), ("pied_" + c, "pied_" + c, "orteils_" + c),
           ("bras_" + c, "epaule_" + c, "coude_" + c), ("avant_" + c, "coude_" + c, "main_" + c), ("main_" + c, "main_" + c, "doigts_" + c)]
NOMS = [o[0] for o in OS]
VOISINS = {"bassin": ["torse", "cuisse_av", "cuisse_ar"], "torse": ["bassin", "tete", "bras_av", "bras_ar"], "tete": ["torse"]}
for c in ("av", "ar"):
    VOISINS |= {"cuisse_" + c: ["bassin", "tibia_" + c], "tibia_" + c: ["cuisse_" + c, "pied_" + c], "pied_" + c: ["tibia_" + c],
                "bras_" + c: ["torse", "avant_" + c], "avant_" + c: ["bras_" + c, "main_" + c], "main_" + c: ["avant_" + c]}


def cone(p, a, b, ra, rb, ecrase=1.0):
    """Os rond, plus gros d'un bout que de l'autre ; ecrase aplatit l'avant-arrière."""
    q = (p - a) * A([1, 1, 1 / ecrase]); d = (b - a) * A([1, 1, 1 / ecrase])
    h = np.clip(q @ d / (d @ d), 0, 1)
    return np.linalg.norm(q - h[..., None] * d, axis=-1) - (ra + (rb - ra) * h)


def boule(p, c, r):
    r = A(r, dtype=float) if np.ndim(r) else np.full(3, float(r))
    q = (p - A(c)) / r
    n = np.linalg.norm(q, axis=-1)
    return (n - 1) * r.min() * np.clip(n, .6, 1.4) ** 0


def fond(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def corps(p):
    J = REPOS
    # Tronc : cage, taille, bassin, épaules, pectoraux, dorsaux, fessiers.
    d = boule(p, [0, 1.32, -.005], [.158, .185, .105])
    d = fond(d, boule(p, [0, 1.13, 0], [.128, .15, .088]), .08)
    d = fond(d, boule(p, [0, .97, -.005], [.150, .12, .102]), .07)
    d = fond(d, cone(p, A([-.13, 1.435, -.015]), A([.13, 1.435, -.015]), .062, .062), .06)
    for s in (1, -1):
        d = fond(d, boule(p, [s * .068, 1.355, .068], [.075, .058, .042]), .03)
        d = fond(d, boule(p, [s * .115, 1.27, -.04], [.055, .13, .055]), .05)
        d = fond(d, boule(p, [s * .068, .925, -.062], [.078, .085, .066]), .04)
    d = fond(d, cone(p, A([0, 1.45, -.012]), A([0, 1.585, .008]), .062, .052), .05)
    for c, s in (("av", 1), ("ar", -1)):
        # Jambe : cuisse, genou, mollet, cheville, pied.
        g = cone(p, J["cuisse_" + c], J["genou_" + c], .088, .056)
        g = fond(g, boule(p, J["cuisse_" + c] + A([s * .012, -.17, .022]), [.070, .15, .066]), .04)
        g = fond(g, cone(p, J["genou_" + c], J["pied_" + c], .050, .036), .03)
        g = fond(g, boule(p, J["genou_" + c] + A([s * .006, -.125, -.030]), [.049, .11, .047]), .03)
        g = fond(g, cone(p, J["pied_" + c] + A([0, -.035, -.035]), J["orteils_" + c] + A([0, .0, -.03]), .037, .034), .03)
        g = fond(g, boule(p, J["orteils_" + c] + A([0, -.004, -.025]), [.050, .024, .058]), .02)
        d = fond(d, g, .045)
        # Bras : deltoïde, biceps, avant-bras, main et pouce.
        e, co, m = J["epaule_" + c], J["coude_" + c], J["main_" + c]
        axe = A([s * D, -D, 0])
        b = boule(p, e + axe * .035, [.072, .072, .066])
        b = fond(b, cone(p, e, co, .050, .040), .03)
        b = fond(b, boule(p, e + axe * .15 + A([0, 0, .012]), [.052, .052, .046]), .03)
        b = fond(b, cone(p, co, m, .043, .029), .02)
        b = fond(b, boule(p, co + axe * .07, [.047, .047, .044]), .03)
        b = fond(b, cone(p, m + axe * .02, m + axe * .125, .036, .026, .6), .02)
        b = fond(b, cone(p, m + axe * .03 + A([0, 0, .02]), m + axe * .075 + A([0, 0, .055]), .016, .013), .012)
        d = fond(d, b, .035)
    # Tête : crâne, mâchoire, nez, oreilles.
    t = boule(p, [0, 1.700, -.004], [.083, .100, .100])
    t = fond(t, boule(p, [0, 1.638, .036], [.058, .058, .062]), .030)
    t = fond(t, boule(p, [0, 1.606, .068], [.030, .022, .026]), .020)
    t = fond(t, boule(p, [0, 1.672, .098], [.016, .024, .022]), .014)
    for s in (1, -1):
        t = fond(t, boule(p, [s * .084, 1.680, -.004], [.014, .028, .020]), .010)
    d = fond(d, t, .022)
    return d


def cheveux(p):
    """Coupe en bataille : une calotte et quelques mèches vers l'arrière."""
    d = boule(p, [0, 1.722, -.018], [.098, .098, .108])
    for x, y, z, r in ((.045, 1.79, .035, .040), (-.03, 1.80, .02, .042), (.0, 1.785, -.07, .050), (.055, 1.735, -.075, .046), (-.055, 1.73, -.08, .048), (.0, 1.66, -.095, .045), (-.055, 1.775, .045, .030)):
        d = fond(d, boule(p, [x, y, z], r), .018)
    # Dégager le visage et les oreilles.
    visage = boule(p, [0, 1.655, .100], [.092, .092, .088])
    return np.maximum(d, -visage)


def surface(f, bas, haut, pas, cible):
    axes = [np.arange(bas[i], haut[i] + pas, pas) for i in range(3)]
    g = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    v, tri, _, _ = marching_cubes(f(g), 0.0, spacing=(pas,) * 3)
    v = v + A([a[0] for a in axes])
    v, tri = fs.simplify(v.astype(np.float32), tri.astype(np.int32), target_count=cible)
    e = .003
    n = np.stack([f(v + A(d) * e) - f(v - A(d) * e) for d in np.eye(3)], -1)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    face = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    faux = (face * n[tri].mean(1)).sum(1) > 0                  # Godot : faces avant dans le sens horaire
    tri[faux] = tri[faux][:, [0, 2, 1]]
    return v, n, tri


def poids(v):
    dist = np.stack([np.linalg.norm(v - (a + np.clip((v - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)[:, None] * (b - a)), axis=1)
                     for a, b in ((REPOS[o[1]], REPOS[o[2]]) for o in OS)], 1)
    epais = A([.10, .13, .09] + [.075, .045, .035, .050, .040, .030] * 2)
    r = dist / epais
    pres = r.argmin(1)
    # Au-dessus de la clavicule, on suit la tête ; sous l'aisselle, le torse.
    pres[(v[:, 1] > 1.56) & (abs(v[:, 0]) < .14)] = 2
    os, po = np.zeros((len(v), 4)), np.zeros((len(v), 4))
    for i, k in enumerate(pres):
        l = [k] + [NOMS.index(x) for x in VOISINS[NOMS[k]]]
        w = np.exp(-(dist[i, l] - dist[i, k]) / .022)
        ordre = np.argsort(-w)[:4]
        os[i, :len(ordre)] = A(l)[ordre]
        po[i, :len(ordre)] = w[ordre] / w[ordre].sum()
    return os, po


def planche():
    """Shortboard de 1,85 m : nez pointu et relevé (vers -z), rails arrondis, arrière carré, trois dérives."""
    n, m = 30, 16
    v, tri = [], []
    for i in range(n + 1):
        q = i / n
        l = max(.248 * np.sin(np.pi * (q * .855) ** .74) ** .78, .004)
        y = .15 * (max(.45 - q, 0) / .45) ** 2.3 + .035 * (max(q - .7, 0) / .3) ** 2
        e = .034 * min(1, .25 + q * 3.2) * (1 - .45 * max(q - .75, 0) / .25)
        for k in range(m):
            t = 2 * np.pi * k / m
            v.append([l * np.sign(np.cos(t)) * abs(np.cos(t)) ** .55, y + e * np.sign(np.sin(t)) * abs(np.sin(t)) ** .9, -1.02 + 1.85 * q])
    for i in range(n):
        for k in range(m):
            a, b, c, d = i * m + k, i * m + (k + 1) % m, (i + 1) * m + (k + 1) % m, (i + 1) * m + k
            tri += [[a, b, c], [a, c, d]]
    for bout in (0, n):
        tri += [[bout * m, bout * m + k, bout * m + k + 1] for k in range(1, m - 1)]
    v, tri = A(v), A(tri)
    centre = v.mean(0)
    face = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    milieu = v[tri].mean(1)
    axe = np.stack([0 * milieu[:, 0], np.interp(milieu[:, 2], v[:, 2][::m], v[:, 1].reshape(-1, m).mean(1)), milieu[:, 2]], 1)
    axe[-2 * (m - 2):] = centre
    faux = (face * (milieu - axe)).sum(1) > 0
    tri[faux] = tri[faux][:, [0, 2, 1]]
    nv = np.zeros_like(v)
    face = -np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    for k in range(3):
        np.add.at(nv, tri[:, k], face)
    nv /= np.linalg.norm(nv, axis=1, keepdims=True) + 1e-12
    for x, z, pli in ((0, .72, 0), (.13, .52, .02), (-.13, .52, -.02)):
        b = len(v)
        v = np.vstack([v, [[x, -.005, z - .07], [x, -.005, z + .06], [x + pli, -.13, z + .075]]])
        nv = np.vstack([nv, np.tile([1.0 if x >= 0 else -1.0, 0, 0], (3, 1))])
        tri = np.vstack([tri, [[b, b + 1, b + 2], [b, b + 2, b + 1]]])
    return v, nv, tri


if __name__ == "__main__":
    v, n, tri = surface(corps, [-.72, -.02, -.20], [.72, 1.86, .28], .011, 4200)
    vc, nc, tc = surface(cheveux, [-.16, 1.52, -.20], [.16, 1.88, .16], .010, 700)
    os, po = poids(v)
    osc = np.tile([2, 0, 0, 0], (len(vc), 1)); poc = np.tile([1, 0, 0, 0], (len(vc), 1))
    vc = vc + A([0, 10, 0])                                      # les cheveux se reconnaissent à leur hauteur de repos (shader)
    lots = [(np.vstack([v, vc]), np.vstack([n, nc]), np.vstack([os, osc]), np.vstack([po, poc]), np.vstack([tri, tc + len(v)]))]
    p, np_, tp = planche()
    lots.append((p, np_, np.zeros((len(p), 4)), np.tile([1, 0, 0, 0], (len(p), 1)), tp))
    with open("data/surfeur3d.bin", "wb") as f:
        for v, n, o, w, t in lots:
            f.write(np.int32([len(v), t.size]).tobytes())
            f.write(np.hstack([v, n, o, w]).astype(np.float32).tobytes())
            f.write(t.astype(np.int32).tobytes())
            print(len(v), "sommets,", len(t), "triangles")
    json.dump({"os": OS, "repos": {k: [round(float(x), 4) for x in q] for k, q in REPOS.items()}}, open("data/surfeur3d.json", "w"))
