## Vue de la plage, à part du jeu. CAS="FAMILLE,GRAINE,VENT,VERS,REGARD,ZOOM,INSTANT;…" → /tmp/plage_X.png ;
## FILM=secondes : film du premier cas à 15 images/s dans /tmp/film.
extends SceneTree

func _initialize() -> void:
	var taille := root.get_visible_rect().size
	var vue := VuePlage.new(Vector2(585, 270))
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vue)
	var ecran := TextureRect.new()
	ecran.texture = vue.get_texture()
	ecran.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ecran.size = Vector2(1170, 540)
	ecran.stretch_mode = TextureRect.STRETCH_SCALE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	ecran.material = VueVague.materiau_pixel(vue.size)
	root.add_child(ecran)
	var sim := HouleSim.new(HouleSim.charger_constantes(), 8)
	sim.H0 = 1.75
	sim.T = 12.5
	var spot := SpotSim.new(sim)
	# HOULE : hauteur appliquée après le choix du fond (6 = tout ferme).
	var houle := OS.get_environment("HOULE")
	var film := OS.get_environment("FILM")
	var k := 0
	for cas in OS.get_environment("CAS").split(";"):
		var v := cas.split_floats(",")
		spot.vent.force = v[2]
		spot.vent.direction = v[3]
		spot.nouveau(int(v[0]), int(v[1]))
		if houle != "":
			sim.H0 = float(houle)
			spot.propager()
			sim.H0 = 1.75
		vue.regler(spot, VuePlage.champs(spot, vue.fp))
		if v[4] < 5.0:                           # 9 : laisser la place choisie par la vue
			vue.pos.y = -v[4] * vue.fp.marche_m
		if v[5] < 5.0:
			vue.pos.x = lerpf(9.0, 52.0, maxf(-v[5], 0.0))
			vue.jumelles = v[5] > 0.0
			vue._zoom = maxf(v[5], 0.0)
		vue.temps = v[6]
		vue.avancer(0.0)
		if film != "":
			DirAccess.make_dir_recursive_absolute("/tmp/film")
			for i in int(float(film) * 15.0):
				vue.avancer(1.0 / 15.0)
				await process_frame
				await process_frame
				root.get_texture().get_image().save_jpg("/tmp/film/%04d.jpg" % i, 0.93)
			break
		for _i in 3:
			await process_frame
		root.get_texture().get_image().save_png("/tmp/plage_%d.png" % k)
		k += 1
	quit()
