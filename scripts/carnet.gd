## Le carnet du joueur : records, meilleure vague de chaque spot, objectifs du circuit. Aucun nœud.
## Il s'écrit sur le téléphone à chaque fin de vague. Objectifs : data/circuit.json.
class_name Carnet
extends RefCounted

const VERSION := 2
const RECORDS := {
	"score": ["Meilleure vague", "%d points"],
	"tube": ["Plus long tube", "%.1f s"],
	"duree": ["Plus longue vague", "%.1f s"],
	"vitesse": ["Vitesse maximale", "%d km/h"],
	"hauteur": ["Plus grosse vague finie", "%.1f m"],
	"note": ["Meilleure note", "%.1f sur 10"],
	"tournoi": ["Meilleur total en tournoi", "%.1f sur 20"],
}

var circuit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/circuit.json"))
var d := {}
var _fichier: String

func _init(fichier := "user://carnet.json") -> void:
	_fichier = fichier
	d = {"version": VERSION, "records": {}, "spots": {}, "objectifs": {}, "ouvertes": [], "tournois": {}}
	for f in [_fichier, _fichier + ".ancien"]:        # abîmé ou à moitié écrit : on reprend la copie d'avant
		var lu := _lire(f)
		if not lu.is_empty():
			d.merge(lu, true)
			_mettre_a_jour()
			return

## Version 1 : deux objectifs sur trois ouvraient la région suivante. Ce qui était ouvert le reste.
func _mettre_a_jour() -> void:
	if d.version >= VERSION:
		return
	for i in range(1, ordre().size()):
		if objectifs(ordre()[i - 1]).count(true) < 2:
			break
		d.ouvertes.append(ordre()[i])
	d.version = VERSION

## Le circuit repart du Finistère. Records et meilleures vagues restent.
func recommencer() -> void:
	d.objectifs = {}
	d.ouvertes = []
	d.tournois = {}
	d.region = ordre()[0]
	sauver()

static func _lire(f: String) -> Dictionary:
	if not FileAccess.file_exists(f):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(f)) != OK or not j.data is Dictionary:
		return {}
	for cle in ["records", "spots", "objectifs"]:
		if not j.data.get(cle) is Dictionary:
			return {}
	return j.data

## Écrit à côté puis remplace : une coupure laisse toujours un carnet entier, le nouveau ou l'ancien.
func sauver() -> bool:
	var f := FileAccess.open(_fichier + ".neuf", FileAccess.WRITE)
	if f == null:
		push_warning("Carnet non enregistré : %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(d, "\t"))
	f.close()
	if f.get_error() != OK or _lire(_fichier + ".neuf").is_empty():
		push_warning("Carnet non enregistré : écriture incomplète")
		return false
	if not _lire(_fichier).is_empty():                # jamais une copie abîmée par-dessus la bonne
		DirAccess.rename_absolute(_fichier, _fichier + ".ancien")
	return DirAccess.rename_absolute(_fichier + ".neuf", _fichier) == OK

## Une vague vient de finir. ou : region, spot, nom, niveau, conditions, note (sur 10), circuit (faux : pas d'objectif). Rend ce qu'il faut annoncer.
func vague(s: Surfeur, score: int, ou: Dictionary) -> PackedStringArray:
	var annonces: PackedStringArray = []
	if s.t_ride <= 0.0:
		return annonces
	var faits: Array = objectifs(ou.region)
	var liste: Array = circuit.regions[ou.region].objectifs
	for i in liste.size():
		if ou.circuit and not faits[i] and reussi(liste[i], s, ou):
			faits[i] = true
			annonces.append("Objectif réussi : " + liste[i].texte)
			if faits.count(true) == int(circuit.pour_passer):
				annonces.append("Tu peux t'inscrire au tournoi de %s !" % circuit.regions[ou.region].tournoi)
			break                                     # un seul par vague
	d.objectifs[ou.region] = faits
	var valeurs := {"score": score, "tube": snappedf(s.t_tube, 0.1), "duree": snappedf(s.t_ride, 0.1), "vitesse": roundi(s.v_max * 3.6), "hauteur": snappedf(s.vague.H, 0.1) if _finie(s) else 0.0, "note": ou.note}
	for cle: String in valeurs:
		var avant: float = d.records.get(cle, {}).get("valeur", 0.0)
		if _record(cle, valeurs[cle], ou.nom) and avant > 0.0:      # la toute première vague bat tout : pas la peine de le crier
			annonces.append("Record ! %s : %s" % [RECORDS[cle][0], ecrire(cle)])
	if score > d.spots.get(ou.spot, {}).get("score", 0):
		d.spots[ou.spot] = {"score": score, "conditions": ou.conditions}
	sauver()
	return annonces

func _record(cle: String, valeur: float, ou: String) -> bool:
	if valeur <= d.records.get(cle, {}).get("valeur", 0.0):
		return false
	d.records[cle] = {"valeur": valeur, "spot": ou}
	return true

func inscrit(region: String) -> bool:
	return objectifs(region).count(true) >= circuit.pour_passer

func coupe(region: String) -> bool:
	return d.tournois.get(region, {}).get("rang", 9) == 1

## Fin d'une manche. Rend la région qui vient de s'ouvrir, s'il y en a une.
func tournoi(t: Tournoi) -> String:
	var fini := t.manche == 1
	var avant := ordre().filter(ouverte)
	if fini:
		d.tournois[t.region] = {"rang": mini(t.rang(), int(d.tournois.get(t.region, {}).get("rang", 9)))}
	_record("tournoi", snappedf(Tournoi.total(t.surfeurs[0]), 0.1), circuit.regions[t.region].tournoi)
	sauver()
	var neuves := ordre().filter(func(r: String) -> bool: return ouverte(r) and not r in avant)
	return neuves[0] if neuves.size() > 0 else ""

func ecrire(cle: String) -> String:
	return (RECORDS[cle][1] % d.records[cle].valeur).replace(".", ",") if d.records.has(cle) else "–"

## Les régions, dans l'ordre du circuit.
func ordre() -> Array:
	return circuit.regions.keys()

## Une région s'ouvre quand on finit dans les deux premiers du tournoi de la précédente. Jamais refermée.
func ouverte(region: String) -> bool:
	var i := ordre().find(region)
	return i == 0 or region in d.ouvertes or d.tournois.get(ordre()[i - 1], {}).get("rang", 9) <= 2

func objectifs(region: String) -> Array:
	var faits: Array = d.objectifs.get(region, []).duplicate()
	faits.resize(circuit.regions[region].objectifs.size())
	return faits.map(func(x: Variant) -> bool: return x == true)

func _finie(s: Surfeur) -> bool:
	return s.etat == Surfeur.FINI and s.t_ride >= circuit.finie_s

func reussi(o: Dictionary, s: Surfeur, ou: Dictionary) -> bool:
	var genres := s.figures.faites.map(func(x: Dictionary) -> String: return x.genre)
	if o.has("spot") and o.spot != ou.spot or s.vague.H < o.get("hauteur", 0.0) or ou.niveau < o.get("niveau", 0):
		return false
	match o.type:
		"duree":
			return s.t_ride >= o.valeur
		"finie":
			return _finie(s)
		"figure":
			return o.genres.any(func(g: String) -> bool: return g in genres) or ou.note >= o.get("ou_note", INF)
		"toutes":
			return o.genres.all(func(g: String) -> bool: return g in genres)
		"nombre":
			return genres.size() >= o.valeur
		"differentes":
			var vues := {}
			for g in genres:
				vues[g] = true
			return vues.size() >= o.valeur
		"tube":
			return s.t_tube >= o.valeur and genres.size() >= o.get("figures", 0)
		"pompe":
			return s.pompes >= o.valeur
		"vitesse":
			return s.v_max * 3.6 >= o.valeur
		"note":
			return ou.note >= o.valeur
	return false
