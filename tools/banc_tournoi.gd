## Banc des tournois : règles d'une manche, notes par pilote, et part des tournois réussis selon la région et le pilote.
## godot --headless --path . -s res://tools/banc_tournoi.gd   (JOURS=2 REGIONS=finistere,tahiti)
extends SceneTree

const PILOTES := {"débutant": ["droit"], "moyen": ["droit", "figures", "haut", "tube"], "bon": ["figures", "tube", "floater", "aerien360", "haut"]}
const TIRAGES := 400
var echecs := 0
var c := Carnet.new("user://banc_tournoi.json")

func _vrai(quoi: String, ok: bool) -> void:
	echecs += int(not ok)
	print("%s : %s" % ["oui" if ok else "NON", quoi])

func _regles() -> void:
	var t := Tournoi.new(c.circuit, "finistere", 3)
	_vrai("quatre surfeurs, prénoms différents", t.surfeurs.size() == 4 and t.surfeurs.map(func(s: Dictionary) -> String: return s.nom).filter(func(n: String) -> bool: return n == t.surfeurs[1].nom).size() == 1)
	for k in 4:
		t.passer(9.9, 1.0)
	_vrai("quatre vagues surfées : la manche est finie", t.finie())
	t.conclure()
	_vrai("les adversaires ont surfé leurs vagues, jamais plus de quatre", t.surfeurs.slice(1).all(func(s: Dictionary) -> bool: return s.notes.size() == 4))
	_vrai("deux meilleures notes, premier", is_equal_approx(Tournoi.total(t.surfeurs[0]), 19.8) and t.rang() == 1)
	_vrai("demi-finale : rien n'est gagné", c.tournoi(t) == "" and not c.ouverte("aquitaine"))
	t.suivante()
	_vrai("finale : quatre surfeurs, notes remises à zéro", t.surfeurs.size() == 4 and t.surfeurs.all(func(s: Dictionary) -> bool: return s.notes.is_empty()))
	for k in 10:
		t.passer(-1.0, 1.0)
	_vrai("dix vagues laissées : finie, dernier, aucune région ouverte", t.finie() and t.rang() == 4 and c.tournoi(t) == "")
	for s in t.surfeurs:
		s.notes = []
	t.passage = 1
	t.surfeurs[0].notes = [5.0, 2.0]
	t.surfeurs[1].notes = [6.0, 5.0]
	t.surfeurs[2].notes = [6.0, 3.0]
	_vrai("il te faut la bonne note", t.situation() == "Tu es 3e, il te faut un 4,1")
	t.surfeurs[2].notes = [2.0]
	_vrai("deuxième de la finale : la région suivante s'ouvre", c.tournoi(t) == "aquitaine" and c.ouverte("aquitaine") and not c.coupe("finistere"))

func _initialize() -> void:
	c.d = {"version": 2, "records": {}, "spots": {}, "objectifs": {}, "ouvertes": [], "tournois": {}}
	_regles()
	var fv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json"))
	var eau: Image = (load("res://art/vague3d/eau.png") as Texture2D).get_image()
	eau.decompress()
	var forme := VagueForme.new(fv, FileAccess.get_file_as_bytes("res://data/vague3d.bin").to_float32_array(), eau)
	var fs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/surfeur.json"))
	var regions: Array = c.ordre()
	if OS.has_environment("REGIONS"):
		regions = Array(OS.get_environment("REGIONS").split(","))
	for region: String in regions:
		var jours: Array = []                         # par jour : creux, tailles, notes de chaque pilote par vague
		var long := 0.0
		for g in (int(OS.get_environment("JOURS")) if OS.has_environment("JOURS") else 3):
			var j := Journee.de_tournoi(region, c.circuit.regions[region].spot, g * 7 + 1)
			if j == null:
				_vrai("%s : une vague en six jours" % region, false)
				continue
			var i := j.seul
			var r: Dictionary = j.spots[i].rides[0]
			var jour := {"creux": r.creux, "tailles": [], "notes": {}}
			for k in 12:
				var f: float = j.serie[k]
				jour.tailles.append(f)
				forme.temps = 0.0
				forme.z_monde = 0.0
				forme.regler(j.vague(i, r.sens, f))
				for quoi: String in ["droit", "figures", "haut", "tube", "floater", "aerien360"]:
					var s := Surfeur.new(fs, forme)
					s.recommencer(-3.4)
					var p: RefCounted = load("res://tools/pilote_figures.gd").new(quoi == "droit") if quoi in ["droit", "figures"] else (load("res://tools/pilote.gd").new(0.6) if quoi == "tube" else Moniteur.new(quoi))
					var t := 0.0
					while s.etat <= Surfeur.DEBOUT:
						p.piloter(s)
						s.avancer(1.0 / 60.0)
						t += 1.0 / 60.0
					long = maxf(long, t)
					jour.notes.get_or_add(quoi, []).append(j.note(s, i, r.sens, c.circuit.note))
			jours.append(jour)
		var ligne := "%s (%.1f)" % [region, c.circuit.regions[region].adversaires]
		for nom: String in PILOTES:
			var toutes: Array = []
			var finales := 0
			var passes := 0
			var coupes := 0
			for n in TIRAGES:
				var jour: Dictionary = jours[n % jours.size()]
				seed(n)
				var t := Tournoi.new(c.circuit, region, n, jour.creux)
				for manche in 2:
					while not t.finie():
						var k := randi() % 12
						var reste: int = t.ft.vagues - t.surfeurs[0].notes.size()
						var note := -1.0
						if jour.tailles[k] >= 1.0 or t.ft.passages - t.passage <= reste:
							note = jour.notes[PILOTES[nom].pick_random()][k]
							toutes.append(note)
						t.passer(note, jour.tailles[k])
					t.conclure()
					if t.rang() > 2:
						break
					if manche == 0:
						finales += 1
						t.suivante()
					else:
						passes += 1
						coupes += int(t.rang() == 1)
			toutes.sort()
			ligne += " | %s : note %.1f (9 sur 10 sous %.1f), finale %d %%, ouvre %d %%, coupe %d %%" % [nom, toutes[toutes.size() / 2], toutes[toutes.size() * 9 / 10], finales * 100 / TIRAGES, passes * 100 / TIRAGES, coupes * 100 / TIRAGES]
		print("> " + ligne)
		_vrai("%s : une manche de quatre vagues tient en cinq minutes (vague la plus longue %d s)" % [region, long], long * 4.0 < 240.0)
	for f in ["", ".ancien", ".neuf"]:
		if FileAccess.file_exists("user://banc_tournoi.json" + f):
			DirAccess.remove_absolute("user://banc_tournoi.json" + f)
	print("Échecs : %d" % echecs)
	quit(int(echecs > 0))
