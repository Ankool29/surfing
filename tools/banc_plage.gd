## Banc d'essai de la balade : godot --headless --path . -s res://tools/banc_plage.gd
## Vitesse, limites (bouts de plage, pied des rochers), pas, arrêt au lever du pouce.
extends SceneTree

func _initialize() -> void:
	var vue := VuePlage.new(Vector2(585, 270))
	root.add_child(vue)
	var son := Son.new()
	root.add_child(son)
	await process_frame
	vue.pas_fait.connect(son.pas)
	var echecs := 0
	var m: float = vue.fp.marche_m / vue.fp.serre_z     # mètres réels pour regard = 1
	for famille in 3:
		for graine in 6:
			var spot := SpotSim.new(HouleSim.new(HouleSim.charger_constantes(), 8))
			spot.sim.H0 = 1.6
			spot.sim.T = 12.0
			spot.nouveau(famille, graine)
			var champs := VuePlage.champs(spot, vue.fp)
			vue.regler(spot, champs)
			var f: PackedFloat32Array = (champs[1] as PackedByteArray).to_float32_array()
			var depart := vue.regard
			var b := vue._bornes
			var essais := {"la place de départ est permise": depart >= b.x and depart <= b.y}
			# Course d'un bout à l'autre, sans jamais entrer dans la roche.
			var roche := 0.0
			var bouts := []
			var duree := 0.0
			son.pas_faits = 0
			for sens in [-1.0, 1.0]:
				vue.cote = sens
				duree = 0.0
				while duree < 120.0:
					vue.avancer(1.0 / 30.0)
					duree += 1.0 / 30.0
					var j := clampi(roundi(0.5 * (spot.nz - 1) + vue.camera.position.z / vue.fp.serre_z / spot.dz), 0, spot.nz - 1)
					if vue.zoom >= 0.0:
						roche = maxf(roche, f[f.size() - spot.nz * 4 + j * 4 + 1])
					if vue.regard == (b.x if sens < 0.0 else b.y):
						break
				bouts.append(vue.regard)
			var long: float = (b.y - b.x) * m
			essais["on atteint les deux bouts"] = bouts == [b.x, b.y]
			essais["jamais dans la roche"] = roche <= vue.fp.pas.roche_m
			essais["vitesse de course"] = absf(long / duree - vue.fp.pas.course) < 1.0
			essais["on entend les pas"] = son.pas_faits > duree * 2.0
			vue.cote = 0.0
			for i in 60:
				vue.avancer(1.0 / 30.0)
			essais["arrêt au lever du pouce"] = vue.allure == 0.0
			vue.zoom = -1.0
			vue.cote = -0.5
			for i in 60:
				vue.avancer(1.0 / 30.0)
			essais["marcher fait descendre de la dune"] = vue.zoom == 0.0
			print("famille %d graine %d : plage de %d m en %.0f s, bornes %.2f à %.2f, départ %.2f" % [famille, graine, long, duree, b.x, b.y, depart])
			for nom in essais:
				if not essais[nom]:
					echecs += 1
					print("  ÉCHEC : ", nom)
	print("Échecs : ", echecs)
	quit(1 if echecs else 0)
