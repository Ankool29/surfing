## Banc d'essai des vrais spots : godot --headless --path . -s res://tools/banc_cote.gd
## Fond relu, marée, bord de l'eau, promenade possible, même spot d'un lancement à l'autre.
extends SceneTree

func _initialize() -> void:
	var echecs := 0
	var vue := VuePlage.new(Vector2(585, 270))
	root.add_child(vue)
	await process_frame
	for region: String in (OS.get_environment("REGION").split(" ") if OS.has_environment("REGION") else ["oahu", "maui", "californie", "aquitaine", "portorico", "reunion", "tahiti", "finistere"]):
		for cle: String in Cote.new(region).fc.spots:
			var essais := {}
			var durees := PackedFloat32Array()
			var niveaux := []
			var arrivee := true
			var marche := true
			var bord := true
			for g in 12:
				var j := Journee.new(region)
				j.tirer(g * 31 + 5)
				var i := j.cles.find(cle)
				j.preparer(i)
				var s := j.spots[i]
				niveaux.append(j.notes[i].niveau)
				durees.append(s.rides[0].duree if s.rides.size() > 0 else 0.0)
				var f: Dictionary = s.reel.releve
				j.cote.poser(s, f, 0.0)                  # avant mise en pointe
				var pire := 0.0                       # profondeur du jeu contre relevé, aux points de la grille
				for k in 60:
					var a := (k * 37) % s.nx
					var b := (k * 53) % s.nz
					var vrai: float = maxf(f.niveau - Cote.valeur(f.altitude, f, s.reel.u0 + a * s.dx / f.pas, s.reel.v0 + b * s.dz / f.pas), 0.15)
					pire = maxf(pire, absf(vrai - s.h[a * s.nz + b]))
				essais["fond fidèle au relevé"] = essais.get("fond fidèle au relevé", true) and pire < 0.02
				var large := 0.0
				for b in s.nz:
					large += s.h[b] / s.nz
				bord = bord and large > maxf(2.0, 1.5 * s.sim.H0)      # la houle entre sans avoir déjà cassé
				Ambiance.pays = Ambiance.PAYS.find(f.get("decor", j.cote.fc.get("decor", "bretagne")))
				vue.regler(s, VuePlage.champs(s, j.fp), j.orientations[i])
				arrivee = arrivee and vue.permis(vue.pos)
				for a in 24:                          # tours au hasard : jamais dans la roche
					vue.cap = a * 1.7
					vue.marche = Vector2(0.0, 1.0)
					for _k in 40:
						vue.avancer(1.0 / 20.0)
					marche = marche and vue.permis(vue.pos)
			var haute := Cote.new(region)
			haute.maree = 1.0
			haute.coefficient = 95.0
			var basse := Cote.new(region)
			basse.maree = -1.0
			basse.coefficient = 95.0
			var marnage := haute.niveau(cle) - basse.niveau(cle)
			essais["marée : 3 à 9 m en France atlantique, moins de 2,5 m ailleurs"] = marnage > 3.0 and marnage < 9.0 if region in ["finistere", "aquitaine"] else marnage > 0.15 and marnage < 2.5
			essais["de l'eau au large"] = bord
			var abris: Array = haute.fc.spots[cle].abri
			essais["abri : 25 directions entre 0 et 1, et la houle entre quelque part"] = abris.size() == 25 and abris.min() >= 0.0 and abris.max() <= 1.0 and abris.max() > 0.3
			essais["une fiche pour chaque fond"] = FileAccess.file_exists("res://data/cote/%s.bin" % cle)
			essais["on arrive sur le sable"] = arrivee
			essais["on ne traverse pas la roche"] = marche
			durees.sort()
			niveaux.sort()
			essais["difficulté du jour proche de l'habituelle un jour sur deux"] = absi(niveaux[6] - int(haute.caracteres[cle].niveau)) <= 1
			essais["la vague tient la durée du spot un jour sur deux"] = durees[6] >= 0.6 * haute.caracteres[cle].duree[0]
			print("%s : difficulté %d, 12 jours %s, durées %s" % [cle, haute.caracteres[cle].niveau, niveaux, Array(durees).map(func(x: float) -> float: return snappedf(x, 0.1))])
			for nom in essais:
				if not essais[nom]:
					echecs += 1
					print("  ÉCHEC : ", nom)
	print("Échecs : ", echecs)
	quit(1 if echecs else 0)
