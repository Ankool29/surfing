## Planche de contrôle du surfeur : postures × angles, en pixel art. xvfb-run … -s res://tools/planche_surfeur.gd → /tmp/pose_N.png
## TENUE (0, 1), DECOR (0 à 3).
extends SceneTree

const POSES := [["file", 0.25, 0.0, false], ["baissé", 0.95, 0.0, false], ["virage devant", 0.55, 20.0, false], ["virage derrière", 0.55, -20.0, false], ["tube", 1.0, 0.0, true], ["rame", 0.0, 0.0, false], ["chute", 0.5, 0.0, false]]

func _initialize() -> void:
	var fv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json"))
	var vv := VueVague.new(fv, Vector2(480, 270))
	root.add_child(vv)
	await process_frame
	vv.set_process(false)
	var vue := SubViewport.new()
	vue.size = Vector2i(110, 110)
	vue.own_world_3d = true
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vue)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8c4051")
	vue.add_child(env)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vue.add_child(cam)
	var s := vv.surfeur
	var corps := CorpsSurfeur.new(s, Vector3(-0.93, 0.17, -0.33).normalized())
	vue.add_child(corps)
	corps.habiller(int(OS.get_environment("TENUE")), int(OS.get_environment("DECOR")))
	var k := 0
	for pose in POSES:
		s.p = Vector3.ZERO
		s.n = Vector3.UP
		s.tu = Vector3(-1, 0, 0) if not pose[3] else Vector3(-0.5, 0.86, 0)
		s.cap = Vector3(0, 0, 1)
		s.acc = Vector3.ZERO
		s.v = Vector3(0, 0, 5)
		s.baisse = pose[1]
		s.virage = pose[2]
		s.dans_tube = pose[3]
		s.etat = Surfeur.RAME if pose[0] == "rame" else Surfeur.DEBOUT
		if pose[0] == "rame":
			corps._leve = 0.0
		for i in 60:
			corps.actualiser(1.0 / 60.0)
		if pose[0] == "chute":
			s.etat = Surfeur.CHUTE
		for angle in [0.5, 1.9, 3.6, 5.2]:
			if pose[0] == "chute":
				s.t_etat = angle * 0.17
				for i in 14:
					corps.actualiser(1.0 / 60.0)
			cam.position = Vector3(sin(angle) * 3.6, 1.1, cos(angle) * 3.6)
			cam.look_at(Vector3(0, 0.62, 0))
			for i in 3:
				await process_frame
			vue.get_texture().get_image().save_png("/tmp/pose_%02d.png" % k)
			k += 1
	quit()
