## Banc d'essai du son : godot --headless --path . -s res://tools/banc_son.gd
## Une vague creuse gronde et frappe, une douce chuinte ; le tube assourdit ; couper se retient.
extends SceneTree

func _initialize() -> void:
	var son := Son.new()
	root.add_child(son)
	await process_frame
	var res := []
	for creux in [0.0, 1.0]:
		var spot := SpotSim.new(HouleSim.new(HouleSim.charger_constantes(), 8))
		var vv := VueVague.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json")), Vector2(480, 270))
		spot.nouveau(1, 1)
		var r: Dictionary = spot.rides[0]
		for i in SpotSim.N_TABLE:
			r.table[i * 4 + 2] = creux
		vv.regler(r)
		son.impacts = 0
		var gr := 0.0
		var ch := 0.0
		var pire := 0.0
		for i in 600:
			vv.forme.avancer(1.0 / 60.0)
			son.surf(vv.surfeur, 1.0, 1.0 / 60.0)
			gr = maxf(gr, son.gains.grondement)
			ch = maxf(ch, son.gains.chuintement)
			for nom in son.gains:
				pire = maxf(pire, son.gains[nom])
		res.append([gr, ch, son.impacts, pire])
		vv.free()
	var echecs := 0
	var essais := {"une vague creuse gronde plus": res[1][0] > 1.3 * res[0][0], "une vague douce chuinte": res[0][1] > 0.1 and res[1][1] < 0.02,
		"coups de lèvre seulement si creuse": res[0][2] == 0 and res[1][2] > 1, "volumes raisonnables": maxf(res[0][3], res[1][3]) < 1.2}
	for i in 60:
		son._appliquer(1.0 / 60.0, true)
	essais["le tube assourdit"] = son._sourd.cutoff_hz < 2000.0 and AudioServer.is_bus_effect_enabled(son._bus_tube, 0)
	for i in 60:
		son._appliquer(1.0 / 60.0, false)
	essais["la sortie rouvre"] = son._sourd.cutoff_hz > 15000.0 and not AudioServer.is_bus_effect_enabled(son._bus_tube, 0)
	# Souffle : une vraie sortie en fait partir un, un aller-retour ou une chute aucun.
	var vv := VueVague.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json")), Vector2(480, 270))
	var spot := SpotSim.new(HouleSim.new(HouleSim.charger_constantes(), 8))
	spot.nouveau(1, 1)
	vv.regler(spot.rides[0])
	var suite := func(dedans: bool, etat: int, images: int) -> void:
		vv.surfeur.dans_tube = dedans
		vv.surfeur.etat = etat
		for i in images:
			son.surf(vv.surfeur, 1.0, 1.0 / 60.0)
	var comptes := []
	for cas in [[Surfeur.DEBOUT, 60], [Surfeur.DEBOUT, 10], [Surfeur.CHUTE, 60]]:
		suite.call(false, Surfeur.DEBOUT, 60)
		son._souffle.stop()
		son.souffles = 0
		suite.call(true, Surfeur.DEBOUT, 90)
		suite.call(false, cas[0], cas[1])
		if cas[1] == 10:
			suite.call(true, Surfeur.DEBOUT, 10)
		comptes.append(son.souffles)
	essais["souffle à la vraie sortie seulement %s" % [comptes]] = comptes == [1, 0, 0]
	vv.free()
	var avant := son.est_coupe()
	son.basculer()
	var c := ConfigFile.new()
	c.load(Son.FICHIER)
	essais["couper se retient"] = son.est_coupe() != avant and c.get_value("son", "coupe") == son.est_coupe()
	son.basculer()
	print("douce, creuse : ", res)
	for nom in essais:
		if not essais[nom]:
			echecs += 1
		print("oui : " if essais[nom] else "NON : ", nom)
	print("Échecs : %d" % echecs)
	quit(1 if echecs > 0 else 0)
