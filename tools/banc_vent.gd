## Banc d'essai du vent, sans écran : houle des tempêtes, déplacement de la cassure, creux.
## godot --headless --path . -s res://tools/banc_vent.gd
extends SceneTree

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
