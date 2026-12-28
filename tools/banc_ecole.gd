## Banc de l'école : chaque démonstration réussit sa figure, un joueur en retard de 0 à 0,4 s aussi.
## godot --headless --path . -s res://tools/banc_ecole.gd
extends SceneTree

func _initialize() -> void:
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var ecole: Ecole = scene.ecole
	scene.journee._b_ecole.pressed.emit()
	scene.set_process(false)
	var echecs := 0
	for quoi: String in Moniteur.LECONS:
		ecole.lecon = quoi
		for retard_i: int in [-1, 0, 10, 18, 26]:      # −1 : la démonstration ; sinon, retard du pouce en images
			var e: int = Ecole.DEMO if retard_i < 0 else Ecole.ESSAI
			var t0 := Time.get_ticks_msec()
			ecole._lancer(e)
			var prep := Time.get_ticks_msec() - t0
			var retard: Array[Vector2] = []
			var suite := PackedStringArray()
			if e == Ecole.ESSAI:
				ecole.pouce._doigt = 0
			var n := 0
			while ecole.etat == e and n < 3000:
				n += 1
				if suite.is_empty() or suite[-1] != ecole.moniteur.phase:
					suite.append(ecole.moniteur.phase)
				retard.append(Vector2(-ecole._vise.x, ecole._vise.y))
				ecole.pouce.vecteur = retard[maxi(retard.size() - 1 - maxi(retard_i, 0), 0)]
				ecole.avancer(1.0 / 60.0)
			ecole.pouce._doigt = -1
			var ok := not ecole.moniteur.reussie(ecole.vue.surfeur).is_empty()
			echecs += int(not ok)
			print("%s : %s, %s en %.1f s d'écran (préparation %d ms) — %s | %s | %s" % ["oui" if ok else "NON", quoi, "démonstration" if e == Ecole.DEMO else "élève en retard de %d images" % retard_i, n / 60.0, prep, " > ".join(suite), ecole._titre.text, ecole._geste.text])
	print("Échecs : %d" % echecs)
	quit(1 if echecs > 0 else 0)
