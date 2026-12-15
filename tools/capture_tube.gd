## Captures de la vue rapprochée (Vulkan : xvfb-run … --rendering-driver vulkan --resolution 585x270).
## Images /tmp/proche_XX.png de T0 à T1 secondes simulées (variables d'environnement), toutes les 0,5 s.
extends SceneTree

func _initialize() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.sim.pente = float(OS.get_environment("PENTE"))
	scene.sim.recalculer()
	for _v in int(OS.get_environment("VUE")) if OS.get_environment("VUE") != "" else 1:
		scene._basculer_vue()
	var t0 := float(OS.get_environment("T0"))
	var t1 := float(OS.get_environment("T1"))
	var n := 0
	while scene.tube.t < t1:
		await process_frame
		if scene.tube.t >= t0 + n * 0.5:
			root.get_texture().get_image().save_png("/tmp/proche_%02d.png" % n)
			n += 1
	quit()
