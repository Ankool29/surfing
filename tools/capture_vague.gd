## Captures de la vue de face, sans surfeur : /tmp/vague_X.png. Cas : FAMILLE,GRAINE,H0,T,instant ; séparés par des « ; » (variable CAS).
## CAS="1,1,1.5,10,6" CARTE=1 xvfb-run -a godot --rendering-driver vulkan --resolution 1170x540 --path . -s res://tools/capture_vague.gd
extends SceneTree

func _initialize() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	while scene.vue != 2:
		scene._basculer_vue()
	scene.set_process(false)
	scene.carte.visible = OS.get_environment("CARTE") != ""
	var k := 0
	for cas in OS.get_environment("CAS").split(";"):
		var v := cas.split_floats(",")
		scene.spot.sim.H0 = v[2]
		scene.spot.sim.T = v[3]
		scene.spot.nouveau(int(v[0]), int(v[1]))
		scene.i_ride = 0
		scene._maj_face()
		var vv = scene.vue_vague
		vv.corps.visible = false
		vv.forme.t = v[4]
		vv.forme.temps = 20.0 + v[4]
		vv.forme.avancer(0.0)
		vv._z_cam = vv.forme.z_cassure()
		vv.avancer(0.0)
		for _i in 3:
			await process_frame
		root.get_texture().get_image().save_png("/tmp/vague_%d.png" % k)
		k += 1
	quit()
