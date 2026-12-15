## Cycle de déferlement enregistré (tools/enregistrer_profils.gd), résumé en quelques traits par image
## pour le dessin 2D de la vague : hauteur de crête, tube, lèvre, écume. Aucun nœud.
class_name ProfilsVague
extends RefCounted

var donnees: Dictionary
var images := 0
var periode := 10.0
var hauteur := 2.0          # hauteur de vague au déferlement (m)
var traits: Image           # images × 2 pixels RGBAF (voir resumer())

static func charger(chemin: String) -> ProfilsVague:
	var fa := FileAccess.open_compressed(chemin, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var pv := ProfilsVague.new()
	pv.donnees = fa.get_var()
	pv.images = pv.donnees.images
	pv.periode = pv.donnees.T
	pv.hauteur = pv.donnees.H
	pv._resumer()
	return pv

## Ligne 0 : crête (m au-dessus de la mer), hauteur du tube (m), épaisseur de lèvre (m), mousse au pied (0..1).
## Ligne 1 : écume sur la crête (0..1), raideur de la face (0..1), creux devant la vague (m, négatif).
func _resumer() -> void:
	var d := donnees
	var nx: int = d.nx
	var cel: float = d.cellule
	var y_mer: float = d.y_mer
	var tout: PackedFloat32Array = d.profils
	traits = Image.create(images, 2, false, Image.FORMAT_RGBAF)
	var mouille := PackedByteArray()
	mouille.resize(nx)
	for x in nx:
		var fond := maxf(y_mer - minf(d.hl, minf(d.pente * (d.xp - x), d.pente_abs * (d.xq - x))), 2.0)
		mouille[x] = 1 if fond < y_mer - 2.0 and x > d.x_debut + 10.0 else 0
	for i in images:
		var o := i * nx * 4
		var crete := -1.0e9
		var x_crete := 0
		var tube := 0.0
		var levre := 0.0
		var x_bout := -1
		for x in nx:
			if mouille[x] == 0:
				continue
			var c1 := tout[o + x * 4]
			var c2 := tout[o + x * 4 + 1]
			var c3 := tout[o + x * 4 + 2]
			if c3 > crete:
				crete = c3
				x_crete = x
			if c3 - c1 > 1.0:
				x_bout = x
				if c2 - c1 > tube:
					tube = c2 - c1
					levre = c3 - c2
		# Tube seulement tant qu'il est ouvert vers l'avant (la lèvre n'a pas encore touché l'eau devant).
		if x_bout >= 0 and x_bout + 3 < nx and tout[o + (x_bout + 3) * 4 + 2] > tout[o + x_bout * 4 + 1]:
			tube = 0.0
		var mousse := 0.0
		var n_mousse := 0
		var raideur := 0.0
		var creux := 1.0e9
		for x in range(x_crete + 1, nx):
			if mouille[x] == 0:
				continue
			mousse += tout[o + x * 4 + 3]
			n_mousse += 1
			raideur = maxf(raideur, tout[o + (x - 1) * 4 + 2] - tout[o + x * 4 + 2])
			creux = minf(creux, tout[o + x * 4 + 2])
		if creux > 1.0e8:
			creux = y_mer
		traits.set_pixel(i, 0, Color((crete - y_mer) * cel, tube * cel, levre * cel, mousse / maxf(n_mousse, 1.0)))
		traits.set_pixel(i, 1, Color(tout[o + x_crete * 4 + 3], clampf(raideur / 3.0, 0.0, 1.0), (creux - y_mer) * cel, 0.0))
	_lisser(5)

## Moyenne glissante circulaire (le cycle boucle) : les traits ne sautent plus d'une image à l'autre.
func _lisser(largeur: int) -> void:
	var lisse := Image.create(images, 2, false, Image.FORMAT_RGBAF)
	for ligne in 2:
		for i in images:
			var somme := Color(0, 0, 0, 0)
			for k in range(-largeur, largeur + 1):
				somme += traits.get_pixel((i + k + images) % images, ligne)
			lisse.set_pixel(i, ligne, somme / float(2 * largeur + 1))
	traits = lisse
