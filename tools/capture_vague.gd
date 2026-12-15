## Captures de la vue de face : plongeante, glissante, plongeante à gauche → /tmp/vague_X.png
## xvfb-run -a godot --rendering-driver vulkan --resolution 585x270 --path . -s res://tools/capture_vague.gd
extends SceneTree

func _initialize() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene._basculer_vue()
	scene._basculer_vue()
	var cas := [[0.08, 1.0], [0.03, 1.0], [0.08, -1.0]]
	for k in cas.size():
		scene.sim.pente = cas[k][0]
		scene.sim.recalculer()
		if scene.sens != cas[k][1]:
			scene._changer_sens()
		scene._maj_face()
		scene.vue_vague._t = 0.33 * scene.sim.T * 1.5   # en plein déroulement
		for _i in 6:
			await process_frame
		root.get_texture().get_image().save_png("/tmp/vague_%d.png" % k)
	quit()
