## Captures de contrôle (xvfb-run, rendu compatibilité) : trois réglages de fond et de houle.
## xvfb-run godot --rendering-method gl_compatibility --path . -s res://tools/capture.gd
extends SceneTree

func _initialize() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame   # _ready de la scène
	var reglages := [[1.5, 10.0, 0.01], [1.5, 10.0, 0.05], [0.3, 18.0, 0.15], [3.0, 14.0, 0.03]]
	for j in reglages.size():
		scene.sim.H0 = reglages[j][0]
		scene.sim.T = reglages[j][1]
		scene.sim.pente = reglages[j][2]
		scene.sim.recalculer()
		scene._maj_info()
		scene.t = 37.0
		for _i in 4:
			await process_frame
		root.get_texture().get_image().save_png("/tmp/capture_%d.png" % j)
	quit()
