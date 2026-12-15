## Maquette de la vague 2D illustrée : /tmp/m2d_X.png, la cassure au tiers de l'écran.
## NOM=plongeant xvfb-run -a godot --rendering-driver vulkan --resolution 480x270 --path . -s res://tools/maquette2d.gd
extends SceneTree

func _initialize() -> void:
	var pv := ProfilsVague.charger("res://data/profils/%s.bin" % OS.get_environment("NOM"))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/vague2d.gdshader")
	mat.set_shader_parameter("traits", ImageTexture.create_from_image(pv.traits))
	mat.set_shader_parameter("images", pv.images)
	mat.set_shader_parameter("periode", pv.periode)
	var v := sqrt(9.81 * float(pv.donnees.h_casse)) / tan(deg_to_rad(50.0))
	mat.set_shader_parameter("v_deroule", v)
	var ecran := ColorRect.new()
	ecran.size = Vector2(480, 270)
	ecran.material = mat
	root.add_child(ecran)
	var i_tube := 0
	for i in pv.images:
		if pv.traits.get_pixel(i, 0).g > pv.traits.get_pixel(i_tube, 0).g:
			i_tube = i
	var c := pv.traits.get_pixel(i_tube, 0)
	print("tube max image %d : crête %.2f m, tube %.2f m, lèvre %.2f m, mousse %.2f" % [i_tube, c.r, c.g, c.b, c.a])
	var px: float = 28.0
	var base := float(i_tube) / pv.images * pv.periode + (160.0 - 240.0) / px / v
	for k in 4:
		mat.set_shader_parameter("maintenant", base + (k - 1) * 0.4)
		for _i in 3:
			await process_frame
		root.get_texture().get_image().save_png("/tmp/m2d_%d.png" % k)
	quit()
