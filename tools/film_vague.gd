## Filme un ride du pilote automatique : /tmp/film/XXXX.jpg à 15 images/s.
## AGE : âge de déferlement visé (−0,8 devant, 0,7 dans le tube) ; DUREE en s ; H0, T, FAMILLE (0 à 2), GRAINE, CARTE=1 facultatifs.
## VENT en m/s, VERS en degrés (0 vers la plage, 180 vers le large).
## TENUE (0, 1) et DECOR (0 à 3) : le surfeur.
## FIGURES=1 : le pilote enchaîne les figures (tools/pilote_figures.gd).
## AUTRE=1 : l'autre sens du spot ; HAUT=1 : pouce tenu vers le haut une fois debout (rollers).
extends SceneTree

const Pilote := preload("res://tools/pilote.gd")
const Figurant := preload("res://tools/pilote_figures.gd")

func _env(nom: String, defaut: float) -> float:
	return float(OS.get_environment(nom)) if OS.get_environment(nom) != "" else defaut

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/film")
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	while scene.vue != 2:
		scene._basculer_vue()
	scene.set_process(false)
	scene.journee._accueil.choisi.emit("vague")      # mode libre : la vue de face, sans la journée
	scene.spot.vent.force = _env("VENT", 0.0)
	scene.spot.vent.direction = _env("VERS", 180.0)
	scene.spot.sim.H0 = _env("H0", 1.5)
	scene.spot.sim.T = _env("T", 10.0)
	scene.spot.nouveau(int(_env("FAMILLE", 1)), int(_env("GRAINE", 1)))
	scene.carte.visible = _env("CARTE", 0.0) > 0.0
	scene._maj_face()
	if _env("AUTRE", 0.0) > 0.0:
		scene._changer_sens()
	var pilote = Figurant.new() if _env("FIGURES", 0.0) > 0.0 else Pilote.new(_env("AGE", -0.8))
	var vues := 0
	scene.vue_vague.corps.habiller(int(_env("TENUE", 0.0)), int(_env("DECOR", 0.0)))
	for i in int(_env("DUREE", 12.0) * 15.0):
		for _k in 4:
			pilote.piloter(scene.vue_vague.surfeur)
			if _env("HAUT", 0.0) > 0.0 and scene.vue_vague.surfeur.t_ride > 1.0:
				scene.vue_vague.surfeur.commande = Vector2(0.2, 1.0)
			scene.vue_vague.avancer(1.0 / 60.0)
		scene._afficher_ride()
		scene._afficher_figure(1.0 / 15.0)
		for x in scene.vue_vague.surfeur.figures.faites.slice(vues):
			print("%.1f s : %s" % [i / 15.0, x])
		vues = scene.vue_vague.surfeur.figures.faites.size()
		await process_frame
		await process_frame
		root.get_texture().get_image().save_jpg("/tmp/film/%04d.jpg" % i, 0.93)
	quit()
