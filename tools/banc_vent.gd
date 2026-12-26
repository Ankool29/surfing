## Banc d'essai du vent, sans écran : houle des tempêtes, déplacement de la cassure, creux.
## godot --headless --path . -s res://tools/banc_vent.gd
extends SceneTree

const Pilote := preload("res://tools/pilote.gd")
var echecs := 0

func _init() -> void:
	var vent := VentSim.new()
	# 1) Houle : valeurs calculées à la main avec les formules du Coastal Engineering Manual, au bord de la tempête.
	for cas in [[8.0, 50.0, 24.0, 0.9, 3.5], [18.0, 500.0, 36.0, 7.0, 10.2], [20.0, 500.0, 12.0, 4.7, 7.6]]:
		var v := vent.houle(cas[0], cas[1], cas[2], 0.0)
		_verifier("houle de %.0f m/s sur %.0f km, %.0f h : H" % [cas[0], cas[1], cas[2]], v.x, cas[3], 0.04)
		_verifier("   T", v.y, cas[4], 0.04)
	var pres := vent.houle(12.0, 200.0, 24.0, 50.0)
	var loin := vent.houle(20.0, 700.0, 48.0, 3000.0)
	_vrai("tempête lointaine plus longue : %.1f s contre %.1f s" % [loin.y, pres.y], loin.y > pres.y * 1.8)
	# 2) Cassure et creux sur les trois familles.
	var sim := HouleSim.new(HouleSim.charger_constantes(), 8)
	sim.H0 = 1.5
	sim.T = 11.0
	var spot := SpotSim.new(sim)
	for fam in 3:
		spot.vent.force = 0.0
		spot.nouveau(fam, 1)
		var ligne := "%s :" % spot.fs.familles[fam]
		var profs: Array[float] = []
		var creux: Array[float] = []
		for v in [[12.0, 180.0], [5.0, 180.0], [0.0, 0.0], [5.0, 0.0], [12.0, 0.0]]:
			spot.vent.force = v[0]
			spot.vent.direction = v[1]
			spot.propager()
			var hm := 0.0
			var cm := 0.0
			var n := 0
			for j in spot.nz:
				if spot.x_casse[j] >= 0.0:
					hm += spot.h_casse[j]
					cm += spot._creux(j)
					n += 1
			profs.append(hm / n)
			creux.append(cm / n)
			ligne += "  %s%d m/s : fond %.2f m, creux %.2f, %s" % ["terre " if v[1] > 90.0 else "mer ", v[0], hm / n, cm / n, "ride %d s" % spot.rides[0].duree if spot.rides.size() > 0 else "rien"]
		print(ligne)
		_vrai("   vent de terre : casse dans moins d'eau et plus creux que par vent de mer", profs[0] < profs[2] and profs[2] < profs[4] and creux[0] > creux[2] and creux[2] > creux[4])
	# 3) La glisse : pilote sur un récif, par chaque vent.
	var forme := VagueForme.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json")), FileAccess.get_file_as_bytes("res://data/vague3d.bin").to_float32_array(), (load("res://art/vague3d/eau.png") as Texture2D).get_image())
	var parts: Array[float] = []
	for v in [[10.0, 180.0], [0.0, 0.0], [5.0, 0.0], [8.0, 0.0], [8.0, 90.0]]:
		spot.vent.force = 0.0
		var part := 0.0
		var vmax := 0.0
		var n := 0
		for g in 4:
			spot.vent.force = 0.0
			spot.nouveau(1, g * 1000 + 7)
			spot.vent.force = v[0]
			spot.vent.direction = v[1]
			spot.propager()
			if spot.rides.is_empty():
				n += 2
				continue
			forme.regler(spot.rides[0])
			var s := Surfeur.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/surfeur.json")), forme)
			s.vent = Vector2.from_angle(deg_to_rad(v[1])) * v[0] * Vector2(1.0, spot.rides[0].sens)
			forme.clapot = VueVague.clapot_de(s.vent)
			for but in [-0.8, 0.5]:
				s.recommencer(-3.4)
				var pilote := Pilote.new(but)
				while s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT:
					pilote.piloter(s)
					s.avancer(1.0 / 60.0)
				part += minf(s.t_ride / forme.duree(), 1.0)
				vmax = maxf(vmax, s.v_max)
				n += 1
		parts.append(part / n)
		print("pilote, vent %d m/s vers %d° : %d %% du ride tenu, %d km/h max, clapot %.2f" % [v[0], v[1], roundi(100.0 * part / n), roundi(vmax * 3.6), forme.clapot])
	_vrai("   tenu par vent de terre et sans vent, moins bien par fort vent de mer", parts[0] > 0.75 and parts[1] > 0.75 and parts[3] < parts[1])
	# 4) Météo au hasard : souvent surfable, pas toujours.
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var bons := [0, 0]
	var bilan := {}
	for i in 60:
		spot.vent.force = 0.0
		sim.H0 = 1.75
		sim.T = 12.5
		spot.direction = 0.0
		spot.nouveau(i % 3, i * 50)
		var t := spot.vent.tirer(r)
		var h := spot.vent.houle(t.force, t.taille, t.duree, t.distance)
		sim.H0 = h.x
		sim.T = h.y
		spot.direction = t.direction
		spot.propager()
		bons[0] += int(spot.rides.size() > 0 and spot.rides[0].duree > 5.0)
		spot.nouveau(i % 3, i * 50)
		bons[1] += int(spot.surfable())
		if i < 6:
			print("   ex. : %.1f m, %.0f s, %s" % [h.x, h.y, VentSim.nom(spot.vent.force, spot.vent.direction)])
	print("météo au hasard : %d sur 60 surfables sur le même spot, %d en cherchant un nouveau spot" % bons)
	_vrai("   souvent, pas toujours", bons[0] > 20 and bons[0] < 55)
	print("Échecs : %d" % echecs)
	quit(1 if echecs > 0 else 0)

func _vrai(nom: String, ok: bool) -> void:
	print("%s : %s" % [nom, "oui" if ok else "NON"])
	if not ok:
		echecs += 1

func _verifier(nom: String, obtenu: float, attendu: float, tol: float) -> void:
	print("%s %.2f (attendu %.2f)" % [nom, obtenu, attendu])
	if absf(obtenu - attendu) / attendu > tol:
		echecs += 1
