## Maquette de la vue de face à partir d'un cycle enregistré : /tmp/maquette_X.png à quelques instants.
## NOM=plongeant xvfb-run -a godot --rendering-driver vulkan --resolution 480x270 --path . -s res://tools/maquette.gd
extends SceneTree

func _initialize() -> void:
	var fj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/face.json"))
	var vue := VueFace.new(fj, Vector2i(480, 270), 480)
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vue)
	var tube_frac := vue.charger_profils("res://data/profils/%s.bin" % OS.get_environment("NOM"))
	vue.regler_deroulement(fj.angle_defaut, 1.0, 2.0)
	# Instant où la tranche du milieu (z = 0) est au moment du tube, puis un peu avant et après.
	var periode: float = 10.0 if OS.get_environment("T") == "" else float(OS.get_environment("T"))
	var base: float = tube_frac * periode + 0.5 * fj.longueur_m / vue.v_deroule
	for k in 4:
		vue.regler_temps(base + (k - 1) * 0.6)
		for _i in 3:
			await process_frame
		vue.get_texture().get_image().save_png("/tmp/maquette_%d.png" % k)
	quit()
