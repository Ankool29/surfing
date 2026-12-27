## Banc d'essai de la glisse, sans écran : énergie, vitesse en bas, pilote automatique sur plusieurs vagues.
## godot --headless --path . -s res://tools/banc_surfeur.gd   (DETAIL=1 pour la trace du premier ride)
extends SceneTree

const Pilote := preload("res://tools/pilote.gd")
var echecs := 0

func _init() -> void:
	var fv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json"))
	var fs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/surfeur.json"))
	var forme := VagueForme.new(fv, FileAccess.get_file_as_bytes("res://data/vague3d.bin").to_float32_array(), (load("res://art/vague3d/eau.png") as Texture2D).get_image())
	var sim := HouleSim.new(HouleSim.charger_constantes(), 585)

	# 1) Sans eau ni frottement, sur une vague figée : ½v² + g·y constant.
	_houle(sim, forme, 1.5, 10.0, 0.08, 50.0)
	var s := Surfeur.new(fs, forme)
	forme.t = 3.0
	forme.avancer(0.0)
	s.z = forme.z_cassure() + 6.0
	s.u = 70.0
	s._reperes()
	s.v = s.tl * 3.0
	var e0 := 0.5 * s.v.length_squared() + 9.81 * s.p.y
	var h0 := s.p.y
	var vbas := 0.0
	for i in 900:
		var pes := Vector3(0, -9.81, 0)
		s.v += (pes - s.n * pes.dot(s.n)) / 1200.0
		s._deplacer(1.0 / 1200.0)
		if s.p.y < 0.02:
			vbas = s.v.length()
			break
	var e1 := 0.5 * s.v.length_squared() + 9.81 * s.p.y
	_verifier("énergie sans frottement", e1, e0, 0.03)
	print("  descente de %.2f m : vitesse au sol en bas %.1f m/s, repère √(c²+2gH) = %.1f m/s" % [h0, s.vitesse_sol(), sqrt(forme.c ** 2 + 2 * 9.81 * h0)])

	# 2) Pilote automatique.
	for cas in [["8 %, 1,5 m, 50°", 1.5, 10.0, 0.08, 50.0, -0.8, true], ["tube", 1.5, 10.0, 0.08, 50.0, 0.7, true],
			["2 %, 1,5 m, 50°", 1.5, 10.0, 0.02, 50.0, -1.2, true], ["12 %, 3 m, 50°", 3.0, 14.0, 0.12, 50.0, -0.8, true],
			["petite houle à 24°", 0.6, 7.0, 0.08, 24.0, -0.8, false]]:
		_houle(sim, forme, cas[1], cas[2], cas[3], cas[4])
		s = Surfeur.new(fs, forme)
		var pilote := Pilote.new(cas[5])
		var k := 0
		while (s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT) and k < 6000:
			pilote.piloter(s)
			s.avancer(1.0 / 60.0)
			k += 1
			if OS.get_environment("DETAIL") == cas[0] and k % 15 == 0:
				print("   t=%.2f e%d u=%.1f p=(%.1f %.2f %.1f) age=%.2f pente=%.2f v=(%.1f %.1f %.1f) sol=%.1f cmd=%s tube=%s" % [forme.t, s.etat, s.u, s.p.x, s.p.y, s.z - forme.z_cassure(), forme.a, s.tu.y, s.v.x, s.v.y, s.v.z, s.vitesse_sol(), s.commande.snapped(Vector2(.1, .1)), s.dans_tube])
		var tenu := s.message == "Vague terminée" or s.t_tube > 5.0
		print("%s : %s, ride %.1f s, tube %.1f s, max %.0f km/h (vague %.1f m, c %.1f, déroule %.1f)" % [cas[0], s.message, s.t_ride, s.t_tube, s.v_max * 3.6, forme.H, forme.c, forme.v_deroule])
		if tenu != cas[6]:
			echecs += 1
	# 3) Régularité : dix vagues différentes, devant la cassure puis dans le tube.
	for but in [-0.8, 0.7]:
		_houle(sim, forme, 1.5, 10.0, 0.08, 50.0)
		s = Surfeur.new(fs, forme)
		var reussis := 0
		var bilan := {}
		for essai in 10:
			var pilote := Pilote.new(but)
			s.recommencer(-3.4)
			while s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT:
				pilote.piloter(s)
				s.avancer(1.0 / 60.0)
			reussis += int(s.message == "Vague terminée" if but < 0.0 else s.t_tube > 3.0)
			bilan[s.message] = bilan.get(s.message, 0) + 1
		print("dix vagues, âge visé %.1f : %d réussies, %s" % [but, reussis, bilan])
		if reussis < 7:
			echecs += 1
	# 4) Pouce tenu vers le haut dès le départ : rollers, pas de chute immédiate.
	for _essai in 5:
		s.recommencer(-3.4)
		while s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT:
			if s.pret and s.tu.y > 0.36:
				s.se_lever()
			s.commande = Vector2(0, 1) if s.etat == Surfeur.DEBOUT else Vector2.ZERO
			s.avancer(1.0 / 60.0)
		print("pouce vers le haut : %s après %.1f s" % [s.message, s.t_ride])
		if s.t_ride < 2.5:
			echecs += 1
	# 5) Sans toucher l'écran une fois debout : l'aide s'efface, on ne doit pas finir la vague.
	for _essai in 5:
		s.recommencer(-3.4)
		while s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT:
			if s.pret and s.tu.y > 0.36:
				s.se_lever()
			s.avancer(1.0 / 60.0)
		print("sans rien toucher : %s après %.1f s" % [s.message, s.t_ride])
		if s.message == "Vague terminée" or s.t_ride < 4.0:
			echecs += 1
	# 6) Rattrapé par la mousse : on s'en sort en filant vers l'épaule.
	_houle(sim, forme, 1.5, 10.0, 0.02, 50.0)
	var sauves := 0
	for essai in 10:
		s.recommencer(-3.4)
		var pilote := Pilote.new(-0.8)
		var touche := -1.0
		while (s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT) and (touche < 0.0 or s.t_ride < touche + 3.5):
			pilote.piloter(s)
			if s.t_ride > 3.0 and touche < 0.0:
				s.commande = Vector2(-0.6 if s.v.z > forme.v_en(s.z) * 0.8 else 0.0, 0.0)      # il traîne
				touche = s.t_ride if s.mousse > 0.3 else -1.0
			elif touche >= 0.0 and s.t_ride > touche + 0.4:
				s.commande = Vector2(1.0, -0.25)
			s.avancer(1.0 / 60.0)
		sauves += int(touche >= 0.0 and s.etat == Surfeur.DEBOUT)
	print("sorti de la mousse : %d fois sur 10" % sauves)
	echecs += int(sauves < 7)
	# En plein dedans sans en sortir, on tombe quand même, et plus vite sur une grosse vague.
	var tenues: Array[float] = []
	for h: float in [1.0, 2.5]:
		forme.H = h
		forme.t = 5.0
		forme.avancer(0.0)
		s.recommencer(-3.4)
		s._etat(Surfeur.DEBOUT)
		var duree := 0.0
		while s.etat == Surfeur.DEBOUT and duree < 9.0:
			s.u = 60.0
			forme.a = 5.0
			forme._i = forme._na - 2
			forme._f = 1.0
			s._regles(Surfeur.PAS)
			duree += Surfeur.PAS
		tenues.append(duree)
	print("dans la mousse sans bouger : %.1f s sur 1 m, %.1f s sur 2,5 m (%s)" % [tenues[0], tenues[1], s.message])
	echecs += int(tenues[0] > 4.0 or tenues[1] > tenues[0] or tenues[1] < 0.6)
	print("Échecs : %d" % echecs)
	quit(1 if echecs > 0 else 0)

func _houle(sim: HouleSim, forme: VagueForme, h0: float, periode: float, pente: float, angle: float) -> void:
	sim.H0 = h0
	sim.T = periode
	sim.pente = pente
	sim.recalculer()
	var c := sqrt(9.81 * (sim.h_casse + sim.H_casse))
	forme.regler_droite(sim, c / tan(deg_to_rad(angle)), c)

func _verifier(nom: String, obtenu: float, attendu: float, tol: float) -> void:
	var ecart := absf(obtenu - attendu) / absf(attendu)
	print("%s : %.2f (attendu %.2f, écart %.1f %%)" % [nom, obtenu, attendu, ecart * 100.0])
	if ecart > tol:
		echecs += 1
