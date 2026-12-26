## Filme un ride du pilote automatique : /tmp/film/XXXX.jpg à 15 images/s.
## AGE : âge de déferlement visé (−0,8 devant, 0,7 dans le tube) ; DUREE en s ; PENTE, H0, ANGLE facultatifs.
## GAUCHE=1 : vague gauche ; HAUT=1 : pouce tenu vers le haut une fois debout (rollers).
extends SceneTree

const Pilote := preload("res://tools/pilote.gd")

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
	scene.sim.pente = _env("PENTE", 0.08)
	scene.sim.H0 = _env("H0", 1.5)
	scene.angle = _env("ANGLE", 50.0)
	scene.sim.recalculer()
	if _env("GAUCHE", 0.0) > 0.0:
		scene._changer_sens()
	scene._maj_face()
	var pilote := Pilote.new(_env("AGE", -0.8))
	for i in int(_env("DUREE", 12.0) * 15.0):
		for _k in 4:
			pilote.piloter(scene.vue_vague.surfeur)
			if _env("HAUT", 0.0) > 0.0 and scene.vue_vague.surfeur.t_ride > 1.0:
				scene.vue_vague.surfeur.commande = Vector2(0.2, 1.0)
			scene.vue_vague.avancer(1.0 / 60.0)
		scene._afficher_ride()
		await process_frame
		await process_frame
		root.get_texture().get_image().save_jpg("/tmp/film/%04d.jpg" % i, 0.93)
	quit()
