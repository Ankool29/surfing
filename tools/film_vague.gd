## Filme la vue de face : /tmp/film/XXXX.jpg à 15 images/s, de T0 à T1 secondes (0 = début de la cassure).
extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/film")
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	while scene.vue != 2:
		scene._basculer_vue()
	scene.set_process(false)
	scene.info.text = ""
	var v = scene.vue_vague
	v.t = float(OS.get_environment("T0"))
	v.temps = 20.0
	var n := int((float(OS.get_environment("T1")) - v.t) * 15.0)
	for i in n:
		v.avancer(1.0 / 15.0)
		await process_frame
		await process_frame
		root.get_texture().get_image().save_jpg("/tmp/film/%04d.jpg" % i, 0.93)
	quit()
