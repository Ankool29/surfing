## Les mêmes instants dans les six ambiances : /tmp/amb_<nom>_<vue>.png (écran) et /tmp/brut_<nom>_<vue>.png (avant palette).
## xvfb-run … --resolution 1170x540 -s res://tools/planche_ambiances.gd ; AMB="midi;gris" pour n'en faire que certaines.
extends SceneTree

const Pilote := preload("res://tools/pilote.gd")
const Figurant := preload("res://tools/pilote_figures.gd")

func _initialize() -> void:
	seed(3)
	var sc = load("res://scenes/main.tscn").instantiate()
	root.add_child(sc)
	await process_frame
	var noms: Array = Ambiance.toutes.keys()
	if OS.get_environment("AMB") != "":
		noms = OS.get_environment("AMB").split(";")
	sc.journee._attendre()
	sc.journee._passer(EcranJournee.PLAGE)
	sc.set_process(false)
	sc.bouton_son.visible = false
	var j = sc.journee
	var spot := SpotSim.new(HouleSim.new(HouleSim.charger_constantes(), 8))
	spot.sim.H0 = 1.75
	spot.sim.T = 12.5
	spot.vent.force = 5.0
	spot.vent.direction = 180.0
	spot.nouveau(0, 1)
	var champs := VuePlage.champs(spot, j.vue.fp)
	for nom: String in noms:
		Ambiance.appliquer(nom)
		j.vue.regler(spot, champs)
		j.vue.temps = 40.0
		j.vue.avancer(0.0)
		await _photo(nom, "plage", j.vue)
		j.vue.pos.x = 52.0      # la dune : sans elle, la palette n'aurait pas de sable
		j.vue.avancer(0.0)
		await _photo(nom, "dune", j.vue)
		j.vue.pos.x = 18.0
		j.vue.cap = -0.5
		j.vue.avancer(0.0)
		await _photo(nom, "terre", j.vue)
	j._accueil.choisi.emit("vague")
	sc.spot.sim.H0 = 1.68
	sc.spot.sim.T = 11.0
	sc.spot.vent.force = 0.0
	sc.spot.nouveau(1, 9)
	sc.i_ride = 0
	var vv = sc.vue_vague
	for b in [sc.carte, sc.info, sc.boite] + sc.libres:
		b.visible = false
	for vue in ["vague", "tube"]:
		sc._maj_face()
		var p = Figurant.new() if vue == "vague" else Pilote.new(0.7)
		var fin := 10.35 if vue == "vague" else 10.6
		for i in int(fin * 60.0):
			p.piloter(vv.surfeur)
			vv.avancer(1.0 / 60.0)
		for nom: String in noms:
			Ambiance.appliquer(nom)
			Ambiance.decor = noms.find(nom) % 4
			vv.eclairer()
			await _photo(nom, vue, vv)
	quit()

func _photo(nom: String, quoi: String, vue: SubViewport) -> void:
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png("/tmp/amb_%s_%s.png" % [nom, quoi])
	vue.get_texture().get_image().save_png("/tmp/brut_%s_%s.png" % [nom, quoi])
