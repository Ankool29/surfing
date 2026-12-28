## Banc d'essai des séries, sans écran : godot --headless --path . -s res://tools/banc_series.gd   (JOURS=30)
extends SceneTree

const Pilote := preload("res://tools/pilote.gd")
var echecs := 0

func _vrai(quoi: String, ok: bool) -> void:
	echecs += int(not ok)
	print("oui : " if ok else "NON : ", quoi)

func _init() -> void:
	var fj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/journee.json"))
	# Longueur des séries (vagues de suite au-dessus de la normale), tempête proche et lointaine.
	var moyennes := []
	var mini_ := 9.0
	var maxi_ := 0.0
	var dans := 0
	var total := 0
	for d in [200.0, 4500.0]:
		var n := 0
		var vagues := 0
		for g in 400:
			var s := Series.tirer(g, d, fj.series)
			var suite := 0
			for v in s:
				mini_ = minf(mini_, v)
				maxi_ = maxf(maxi_, v)
				if v > 1.0:
					suite += 1
				elif suite > 0:
					n += 1
					vagues += suite
					total += 1
					dans += int(suite >= 2 and suite <= 8)
					suite = 0
		moyennes.append(vagues / float(n))
	print("vagues par série : %.1f (tempête proche), %.1f (lointaine) ; %d %% entre 2 et 8" % [moyennes[0], moyennes[1], 100 * dans / total])
	_vrai("séries plus longues quand la tempête est loin", moyennes[1] > moyennes[0] * 1.2)
	_vrai("séries de 2 à 6 vagues en moyenne", moyennes[0] >= 2.0 and moyennes[1] <= 6.0)
	_vrai("tailles de 0,6 à 1,3 (%.2f à %.2f)" % [mini_, maxi_], mini_ >= 0.6 and mini_ < 0.65 and maxi_ <= 1.3 and maxi_ > 1.25)
	# Toutes les vagues de toutes les journées se calculent ; attendre rapporte plus que prendre les trois premières.
	var forme := VagueForme.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json")), FileAccess.get_file_as_bytes("res://data/vague3d.bin").to_float32_array(), (load("res://art/vague3d/eau.png") as Texture2D).get_image())
	var mauvaises := 0
	var belles := 0
	var ferment := {}
	var patient := 0.0
	var presse := 0.0
	var gagne := 0
	var liste: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/jours.json")).finistere
	var jours := int(OS.get_environment("JOURS")) if OS.get_environment("JOURS") != "" else 30
	for g in jours:
		var j := Journee.new()
		j.tirer(int(liste[g * 7 % liste.size()]))
		j.calculer()
		for i in j.spots.size():
			for sens in [1, -1]:
				for f: float in [0.6, 0.8, 1.0, 1.15, 1.3]:
					var r := j.vague(i, sens, f)
					mauvaises += int(r.sens != sens or r.table.size() != SpotSim.N_TABLE * 4 or not is_finite(r.H) or r.H <= 0.0 or r.c <= 0.0)
		var i := j.classement()[0]
		var sens: int = j.spots[i].rides[0].sens
		for f in [0.6, 1.0, 1.3]:
			ferment[f] = ferment.get(f, 0) + int(j.vague(i, sens, f).has("secours"))
		var k := j.premiere(g)
		var facteurs := []
		for p in int(fj.passages):
			facteurs.append(j.serie[posmod(k + p, Series.N)])
		belles += int(facteurs.max() >= fj.series.belle)
		# Trois façons de surfer : un seul pilote donne trop de hasard.
		for but: float in [0.3, -0.8, 0.6]:
			var scores := []
			for f: float in facteurs:
				forme.regler(j.vague(i, sens, f))
				var s := Surfeur.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/surfeur.json")), forme)
				s.vent = Vector2.from_angle(deg_to_rad(j.spots[i].vent.direction)) * j.spots[i].vent.force * Vector2(1.0, sens)
				forme.clapot = VueVague.clapot_de(s.vent)
				s.recommencer(-3.4)
				var p := Pilote.new(but)
				while s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT:
					p.piloter(s)
					s.avancer(1.0 / 60.0)
				scores.append(j.score(s))
			# Le patient prend les trois plus grosses ; le pressé, les trois premières.
			var rangs := range(facteurs.size())
			rangs.sort_custom(func(a: int, b: int) -> bool: return facteurs[a] > facteurs[b])
			var sp: int = maxi(scores[rangs[0]], maxi(scores[rangs[1]], scores[rangs[2]]))
			var si: int = maxi(scores[0], maxi(scores[1], scores[2]))
			patient += sp / float(3 * jours)
			presse += si / float(3 * jours)
			gagne += int(sp >= si)
	print("vague qui ne se surfe pas au meilleur spot, sur %d jours : %s" % [jours, ferment])
	print("meilleure vague : %.0f points en attendant les grosses, %.0f avec les trois premières ; patient au moins aussi bon %d fois sur %d" % [patient, presse, gagne, 3 * jours])
	_vrai("toutes les vagues se calculent", mauvaises == 0)
	_vrai("une belle vague dans chaque session (%d sur %d)" % [belles, jours], belles == jours)
	_vrai("attendre la bonne vague rapporte plus", patient > presse * 1.05)
	# Laisser passer : le surfeur plonge, la vague ne compte pas.
	forme.regler_droite(HouleSim.new(HouleSim.charger_constantes(), 8), 5.0, 6.0)
	var s := Surfeur.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/surfeur.json")), forme)
	s.recommencer(-3.4)
	while s.etat == Surfeur.RAME:
		s.avancer(1.0 / 60.0)
	_vrai("une vague laissée ne fait pas tomber (%s)" % s.message, s.etat == Surfeur.FINI and s.t_ride == 0.0)
	print("Échecs : %d" % echecs)
	quit(1 if echecs > 0 else 0)
