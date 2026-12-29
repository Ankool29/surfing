## Banc du carnet : écriture coupée, fichiers abîmés, records, et part des journées où un pilote réussit chaque objectif.
## godot --headless --path . -s res://tools/banc_carnet.gd   (JOURS=3 REGIONS=finistere,oahu)
extends SceneTree

const F := "user://banc_carnet.json"
var echecs := 0

func _vrai(quoi: String, ok: bool) -> void:
	echecs += int(not ok)
	print("%s : %s" % ["oui" if ok else "NON", quoi])

func _ecrire(f: String, t: String) -> void:
	FileAccess.open(f, FileAccess.WRITE).store_string(t)

func _effacer() -> void:
	for s in ["", ".ancien", ".neuf"]:
		if FileAccess.file_exists(F + s):
			DirAccess.remove_absolute(F + s)

func _initialize() -> void:
	_effacer()
	var c := Carnet.new(F)
	_vrai("premier lancement : carnet vide", c.d.records.is_empty() and c.objectifs("finistere") == [false, false, false, false, false])
	c.d.records.score = {"valeur": 100.0, "spot": "Ici"}
	_vrai("il s'écrit", c.sauver())
	c.d.records.score.valeur = 200.0
	c.d.objectifs.finistere = [true, false, true]
	c.sauver()
	var r := Carnet.new(F)
	_vrai("il se relit", r.d.records.score.valeur == 200.0 and r.objectifs("finistere") == [true, false, true, false, false])
	_ecrire(F, "{\"version\": 1, \"rec")
	_vrai("fichier coupé : la copie d'avant", Carnet.new(F).d.records.score.valeur == 100.0)
	_ecrire(F, "")
	r = Carnet.new(F)
	_vrai("fichier vide : la copie d'avant", r.d.records.score.valeur == 100.0)
	r.sauver()
	_ecrire(F, "[1, 2]")
	_vrai("une sauvegarde abîmée n'écrase pas la bonne copie", Carnet.new(F).d.records.score.valeur == 100.0)
	_ecrire(F + ".ancien", "n'importe quoi")
	_vrai("les deux abîmés : carnet neuf, sans plantage", Carnet.new(F).d.records.is_empty())
	_effacer()
	_ecrire(F + ".neuf", "{")
	_vrai("coupure pendant l'écriture : carnet neuf", Carnet.new(F).d.records.is_empty())
	_ecrire(F, JSON.stringify({"version": 9, "records": {"score": {"valeur": 5, "spot": "x"}}, "spots": {}, "objectifs": {}, "coupes": ["a"]}))
	r = Carnet.new(F)
	r.sauver()
	_vrai("version plus récente : rien n'est perdu", Carnet.new(F).d.get("coupes") == ["a"])
	_regles()
	_objectifs()
	_effacer()
	print("Échecs : %d" % echecs)
	quit(int(echecs > 0))

func _forme() -> VagueForme:
	var fv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json"))
	var eau: Image = (load("res://art/vague3d/eau.png") as Texture2D).get_image()
	eau.decompress()
	return VagueForme.new(fv, FileAccess.get_file_as_bytes("res://data/vague3d.bin").to_float32_array(), eau)

## Progression : anciens carnets, un objectif par vague, circuit seulement, recommencer.
func _regles() -> void:
	_effacer()
	_ecrire(F, JSON.stringify({"version": 1, "records": {"score": {"valeur": 5, "spot": "x"}}, "spots": {"torche": {"score": 5, "conditions": ""}}, "objectifs": {"finistere": [true, true, false], "aquitaine": [true, false, true], "californie": [true, false, false]}, "region": "californie"}))
	var c := Carnet.new(F)
	_vrai("ancien carnet : les régions déjà ouvertes le restent, pas une de plus", c.ordre().filter(c.ouverte) == ["finistere", "aquitaine", "californie"])
	c.sauver()
	c = Carnet.new(F)
	_vrai("et encore après une relecture", c.ordre().filter(c.ouverte).size() == 3 and c.d.ouvertes.size() == 2)
	c.recommencer()
	c = Carnet.new(F)
	_vrai("recommencer : retour au Finistère, records gardés", c.ordre().filter(c.ouverte) == ["finistere"] and c.d.region == "finistere" and c.objectifs("finistere").count(true) == 0 and c.d.records.score.valeur == 5 and c.d.spots.has("torche"))
	var s := Surfeur.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/surfeur.json")), _forme())
	s.vague.H = 1.5
	s.t_ride = 12.0
	s.v_max = 12.0
	s.etat = Surfeur.FINI
	var ou := {"region": "finistere", "spot": "torche", "nom": "La Torche", "niveau": 2, "conditions": "", "note": 5.0, "circuit": false}
	c.vague(s, 100, ou)
	_vrai("surf libre : le record compte, pas les objectifs", c.objectifs("finistere").count(true) == 0 and c.d.records.score.valeur == 100)
	ou.circuit = true
	c.vague(s, 100, ou)
	_vrai("une vague qui réussit tout : un seul objectif", c.objectifs("finistere").count(true) == 1)
	c.vague(s, 100, ou)
	c.vague(s, 100, ou)
	_vrai("trois objectifs : pas encore inscrit", c.objectifs("finistere").count(true) == 3 and not c.inscrit("finistere"))
	c.vague(s, 100, ou)
	_vrai("quatre : inscrit, mais la région suivante reste fermée", c.inscrit("finistere") and not c.ouverte("aquitaine"))

## Chaque objectif, essayé par le pilote qui sait le faire, sur les vagues du jour de chaque spot de sa région.
func _objectifs() -> void:
	var forme := _forme()
	var fs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/surfeur.json"))
	var c := Carnet.new(F)
	var jours := int(OS.get_environment("JOURS")) if OS.has_environment("JOURS") else 2
	var regions: Array = c.circuit.regions.keys()
	if OS.has_environment("REGIONS"):
		regions = Array(OS.get_environment("REGIONS").split(","))
	for region: String in regions:
		var liste: Array = c.circuit.regions[region].objectifs
		var faits: Array[int] = []
		faits.resize(liste.size())
		var inscrits := 0
		for g in jours:
			var j := Journee.new(region)
			j.tirer(g * 13 + 5)
			j.calculer()
			var jour: Array[bool] = []
			jour.resize(liste.size())
			for i in j.spots.size():
				for ride in j.spots[i].rides:
					for f: float in [0.8, 1.0, 1.2]:
						forme.regler(j.vague(i, ride.sens, f))
						for quoi: String in ["-0.9", "0.5", "0.7", "bas", "haut", "retour", "rebond", "floater", "derapage", "aerien", "aerien360", "pompe"]:
							var s := Surfeur.new(fs, forme)
							s.recommencer(-3.4)
							var p: RefCounted = load("res://tools/pilote.gd").new(quoi.to_float()) if quoi.is_valid_float() else Moniteur.new(quoi)
							while s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT:
								p.piloter(s)
								s.avancer(1.0 / 60.0)
							for k in liste.size():
								jour[k] = jour[k] or (s.t_ride > 0.0 and c.reussi(liste[k], s, {"region": region, "spot": j.cles[i], "niveau": j.notes[i].niveau, "note": j.note(s, i, ride.sens, c.circuit.note)}))
			for k in liste.size():
				faits[k] += int(jour[k])
			inscrits += int(jour.count(true) >= 4)
		print("%s : %s ; quatre objectifs le même jour : %d jours sur %d" % [region, ", ".join(range(liste.size()).map(func(k: int) -> String: return "%s %d/%d" % [liste[k].texte, faits[k], jours])), inscrits, jours])
		_vrai("%s : quatre objectifs à portée en quelques jours (ils se gardent)" % region, faits.count(0) <= 1)
