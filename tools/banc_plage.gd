## Banc d'essai de la balade : godot --headless --path . -s res://tools/banc_plage.gd
## Marche par rapport au regard, limites, rochers, dune, pas, arrêt au lever du pouce, tête libre.
extends SceneTree

func _initialize() -> void:
	var vue := VuePlage.new(Vector2(585, 270))
	root.add_child(vue)
	var son := Son.new()
	root.add_child(son)
	await process_frame
	vue.pas_fait.connect(son.pas)
	var echecs := 0
	var au_hasard := RandomNumberGenerator.new()
	for famille in 3:
		for graine in 6:
			var spot := SpotSim.new(HouleSim.new(HouleSim.charger_constantes(), 8))
			spot.sim.H0 = 1.6
			spot.sim.T = 12.0
			spot.nouveau(famille, graine)
			vue.regler(spot, VuePlage.champs(spot, vue.fp))
			var essais := {"la place de départ est permise": vue.permis(vue.pos)}
			var vers := vue._cible - vue.pos
			essais["tourné vers la vague"] = Vector2(-sin(vue.cap), -cos(vue.cap)).dot(vers.normalized()) > 0.999
			# Face au large, le pouce à droite mène à droite (z diminue) ; en avant, vers l'eau.
			vue.cap = PI / 2.0
			var depart := vue.pos
			vue.marche = Vector2(0.0, 1.0)
			_marcher(vue, 20.0)
			essais["l'eau aux chevilles arrête"] = vue.pos.x < -1.5 and vue.pos.x >= vue.fp.pas.large[0] and is_equal_approx(vue.pos.y, depart.y)
			vue.marche = Vector2(0.0, -1.0)
			son.pas_faits = 0
			_marcher(vue, 1.5)
			var x0 := vue.pos.x
			_marcher(vue, 1.0)
			essais["vitesse de course"] = absf((vue.pos.x - x0) / vue.fp.serre_x - vue.fp.pas.course) < 0.5
			essais["on entend les pas"] = son.pas_faits >= 5
			_marcher(vue, 20.0)
			essais["on monte sur la dune"] = vue.pos.x > 55.0 and vue.camera.position.y > 6.0
			vue.pos = depart
			var bouts := []
			for sens in [-1.0, 1.0]:
				vue.marche = Vector2(sens, 0.0)
				_marcher(vue, 80.0)
				bouts.append(vue.pos.y)
			essais["la droite est à droite"] = bouts[0] > bouts[1] + 100.0
			vue.marche = Vector2.ZERO
			_marcher(vue, 2.0)
			essais["arrêt au lever du pouce"] = vue.allure == 0.0
			# Promenade au hasard : jamais hors limites, jamais dans la roche, jamais sous le sable.
			var sauf := true
			au_hasard.seed = graine
			for i in 60:
				vue.tourner(Vector2(au_hasard.randf_range(-400, 400), au_hasard.randf_range(-300, 300)))
				vue.marche = Vector2.from_angle(au_hasard.randf() * TAU)
				_marcher(vue, 3.0)
				sauf = sauf and vue.permis(vue.pos) and vue.camera.position.y > vue._dune(vue.pos.x, vue.pos.y) + 2.0 and absf(vue.tangage) < 1.3
			essais["promenade sans sortir ni traverser"] = sauf
			print("famille %d graine %d : plage de %d m" % [famille, graine, (bouts[0] - bouts[1]) / vue.fp.serre_z])
			for nom in essais:
				if not essais[nom]:
					echecs += 1
					print("  ÉCHEC : ", nom)
	print("Échecs : ", echecs)
	quit(1 if echecs else 0)

func _marcher(vue: VuePlage, s: float) -> void:
	for i in int(s * 30.0):
		vue.avancer(1.0 / 30.0)
