## Le carnet du joueur : records, meilleure vague de chaque spot, objectifs du circuit. Aucun nœud.
## Il s'écrit sur le téléphone à chaque fin de vague. Objectifs : data/circuit.json.
class_name Carnet
extends RefCounted

const VERSION := 1
const RECORDS := {
	"score": ["Meilleure vague", "%d points"],
	"tube": ["Plus long tube", "%.1f s"],
	"duree": ["Plus longue vague", "%.1f s"],
	"vitesse": ["Vitesse maximale", "%d km/h"],
	"hauteur": ["Plus grosse vague finie", "%.1f m"],
}

var circuit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/circuit.json"))
var d := {}
var _fichier: String

func _init(fichier := "user://carnet.json") -> void:
	_fichier = fichier
	d = {"version": VERSION, "records": {}, "spots": {}, "objectifs": {}}
	for f in [_fichier, _fichier + ".ancien"]:        # abîmé ou à moitié écrit : on reprend la copie d'avant
		var lu := _lire(f)
		if not lu.is_empty():
			d.merge(lu, true)
			return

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

## Une vague vient de finir. ou : region, spot, nom, niveau, conditions. Rend ce qu'il faut annoncer.
func vague(s: Surfeur, score: int, ou: Dictionary) -> PackedStringArray:
	var annonces: PackedStringArray = []
	if s.t_ride <= 0.0:
		return annonces
	var faits: Array = objectifs(ou.region)
	var liste: Array = circuit.regions[ou.region].objectifs
	for i in liste.size():
		if not faits[i] and reussi(liste[i], s, ou):
			faits[i] = true
			annonces.append("Objectif réussi : " + liste[i].texte)
	d.objectifs[ou.region] = faits
	var valeurs := {"score": score, "tube": snappedf(s.t_tube, 0.1), "duree": snappedf(s.t_ride, 0.1), "vitesse": roundi(s.v_max * 3.6), "hauteur": snappedf(s.vague.H, 0.1) if _finie(s) else 0.0}
	for cle: String in valeurs:
		var avant: float = d.records.get(cle, {}).get("valeur", 0.0)
		if valeurs[cle] > avant:
			d.records[cle] = {"valeur": valeurs[cle], "spot": ou.nom}
			if avant > 0.0:                           # la toute première vague bat tout : pas la peine de le crier
				annonces.append("Record ! %s : %s" % [RECORDS[cle][0], ecrire(cle)])
	if score > d.spots.get(ou.spot, {}).get("score", 0):
		d.spots[ou.spot] = {"score": score, "conditions": ou.conditions}
	sauver()
	return annonces

func ecrire(cle: String) -> String:
	return (RECORDS[cle][1] % d.records[cle].valeur).replace(".", ",") if d.records.has(cle) else "–"

## Les régions, dans l'ordre du circuit.
func ordre() -> Array:
	return circuit.regions.keys()

## Une région s'ouvre quand la précédente est réussie. En attendant les tournois : deux objectifs sur trois.
func ouverte(region: String) -> bool:
	var i := ordre().find(region)
	return i == 0 or objectifs(ordre()[i - 1]).count(true) >= circuit.pour_passer and ouverte(ordre()[i - 1])

func objectifs(region: String) -> Array:
	var faits: Array = d.objectifs.get(region, []).duplicate()
	faits.resize(circuit.regions[region].objectifs.size())
	return faits.map(func(x: Variant) -> bool: return x == true)

func _finie(s: Surfeur) -> bool:
	return s.etat == Surfeur.FINI and s.t_ride >= circuit.finie_s

func reussi(o: Dictionary, s: Surfeur, ou: Dictionary) -> bool:
	var genres := s.figures.faites.map(func(x: Dictionary) -> String: return x.genre)
	if o.has("spot") and o.spot != ou.spot:
		return false
	match o.type:
		"duree":
			return s.t_ride >= o.valeur
		"finie":
			return _finie(s) and s.vague.H >= o.get("hauteur", 0.0) and ou.niveau >= o.get("niveau", 0)
		"figure":
			return o.genres.any(func(g: String) -> bool: return g in genres)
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
	return false                                      # « note » : viendra avec les tournois
