## Captures de la vue de face : /tmp/vague_X.png. Cas : PENTE,H0,T,ANGLE,instant ; séparés par des « ; » (variable CAS).
## CAS="0.08,1.5,10,50,6" xvfb-run -a godot --rendering-driver vulkan --resolution 585x270 --path . -s res://tools/capture_vague.gd
extends SceneTree

func _initialize() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	while scene.vue != 2:
		scene._basculer_vue()
	scene.set_process(false)
	var k := 0
	for cas in OS.get_environment("CAS").split(";"):
		var v := cas.split_floats(",")
		scene.sim.pente = v[0]
		scene.sim.H0 = v[1]
		scene.sim.T = v[2]
		scene.angle = v[3]
		scene.sim.recalculer()
		scene._maj_face()
		scene.vue_vague.corps.visible = false
		scene.vue_vague.forme.t = v[4]
		scene.vue_vague.forme.temps = 20.0 + v[4]
		scene.vue_vague.forme.avancer(0.0)
		scene.vue_vague._z_cam = scene.vue_vague.forme.z_cassure()
		scene.vue_vague.avancer(0.0)
		for _i in 3:
			await process_frame
		root.get_texture().get_image().save_png("/tmp/vague_%d.png" % k)
		scene.vue_vague.get_texture().get_image().save_png("/tmp/brut_%d.png" % k)
		k += 1
	quit()
