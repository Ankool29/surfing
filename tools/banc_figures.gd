## Banc d'essai des figures, sans écran : godot --headless --path . -s res://tools/banc_figures.gd   (VAGUES=20, DETAIL=1)
extends SceneTree

const Pilote := preload("res://tools/pilote.gd")
const Figurant := preload("res://tools/pilote_figures.gd")
var echecs := 0

func _vrai(quoi: String, ok: bool) -> void:
	echecs += int(not ok)
	print("oui : " if ok else "NON : ", quoi)

func _init() -> void:
	var forme := VagueForme.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json")), FileAccess.get_file_as_bytes("res://data/vague3d.bin").to_float32_array(), (load("res://art/vague3d/eau.png") as Texture2D).get_image())
	var fs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/surfeur.json"))
	var j := Journee.new()
	var n := int(OS.get_environment("VAGUES")) if OS.get_environment("VAGUES") != "" else 20
	var total := {"droit": 0.0, "figures": 0.0, "tube": 0.0}
	var vues := {"bas": 0, "haut": 0, "retour": 0}
	var faites := {"bas": 0, "haut": 0, "retour": 0}
	var fausses := 0
	var tubes := []
	for g in n:
		var spot := SpotSim.new(HouleSim.new(HouleSim.charger_constantes(), 8))
		spot.sim.H0 = 1.1 + 1.3 * g / n
		spot.sim.T = 11.0
		spot.nouveau(g % 2, g)
		forme.regler(spot.rides[0])
		for nom: String in total:
			var s := Surfeur.new(fs, forme)
			s.recommencer(-3.4)
			var p = Pilote.new(0.7) if nom == "tube" else Figurant.new(nom == "droit")
			while s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT:
				p.piloter(s)
				s.avancer(1.0 / 60.0)
			total[nom] += j.score(s) / float(n)
			if nom == "droit":
				fausses += s.figures.faites.size()
			elif nom == "figures":
				for x in s.figures.faites:
					vues[x.genre] += 1
				for k in faites:
					faites[k] += p.reussies[k]
			if OS.get_environment("DETAIL") != "":
				print("  H %.1f, %2.0f s, %s : %d points, %.1f s, tube %.1f s, %s | %s" % [forme.H, spot.rides[0].duree, nom, j.score(s), s.t_ride, s.t_tube, s.message,
					", ".join(s.figures.faites.map(func(x: Dictionary) -> String: return "%s %.2f %d" % [x.genre, x.qualite, x.points]))])
	print("scores moyens : ", total)
	print("figures faites par le pilote %s, reconnues %s ; chez celui qui file tout droit : %d" % [faites, vues, fausses])
	for k in faites:
		_vrai("%s : reconnu une fois et une seule (%d pour %d)" % [k, vues[k], faites[k]], faites[k] > 5 and absf(vues[k] - faites[k]) <= maxf(faites[k] * 0.25, 2.0))
	_vrai("filer tout droit ne déclenche presque rien", fausses <= n / 10)
	_vrai("tout droit < figures < beau tube", total.droit * 1.4 < total.figures and total.figures < total.tube)
	print("Échecs : %d" % echecs)
	quit(1 if echecs > 0 else 0)
