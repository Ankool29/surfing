## Audit chiffré de la vague et du surfeur (rien n'est jugé ici : des mesures à comparer au réel). PARTIE = vagues, glisse, hasard.
extends SceneTree

const Pilote := preload("res://tools/pilote.gd")
var forme: VagueForme
var fs: Dictionary

func _initialize() -> void:
	var fv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json"))
	var eau: Image = (load("res://art/vague3d/eau.png") as Texture2D).get_image()
	eau.decompress()
	forme = VagueForme.new(fv, FileAccess.get_file_as_bytes("res://data/vague3d.bin").to_float32_array(), eau)
	fs = JSON.parse_string(FileAccess.get_file_as_string("res://data/surfeur.json"))
	for p in OS.get_environment("PARTIE").split(","):
		call(p)
	quit()

func _reg(H: float, v: float, creux := 0.8, duree := 40.0) -> void:
	var table := PackedFloat32Array()
	for i in SpotSim.N_TABLE:
		table.append_array([absf(i + SpotSim.Z0) / v, 1.0, creux, 1.0])
	forme.temps = 0.0
	forme.z_monde = 0.0
	forme.regler({"H": H, "c": sqrt(9.81 * H * 2.28), "longueur": v * duree, "duree": duree, "table": table})

func _surfeur() -> Surfeur:
	var s := Surfeur.new(fs, forme)
	s.recommencer(-3.4)
	return s

func _q(a: Array, x: float) -> float:
	a.sort()
	return a[clampi(int(a.size() * x), 0, a.size() - 1)] if a.size() > 0 else 0.0

func vagues() -> void:
	for region in ["finistere", "oahu", "tahiti", "aquitaine"]:
		var angle: Array = []
		var gam: Array = []
		var vit: Array = []
		var rap: Array = []
		var saut_v: Array = []
		var saut_h: Array = []
		var haut: Array = []
		for jj in 4:
			var j := Journee.new(region)
			j.tirer(jj * 17 + 3)
			j.calculer()
			for s in j.spots:
				for r in s.rides:
					forme.regler(r)
					haut.append(r.H)
					vit.append(r.c)
					rap.append(r.c * r.c / (9.81 * r.H))
					var avant := 0.0
					for z in range(2, int(minf(r.longueur, 380.0)), 2):
						var v := forme.v_en(z)
						angle.append(rad_to_deg(atan2(r.c, v)))
						if avant > 0.0:
							saut_v.append(absf(v - avant) / avant)
						avant = v
						saut_h.append(absf(forme.spot_en(z, 1) - forme.spot_en(z - 1, 1)))
				for q in s.nz:
					if s.x_casse[q] > 0.0 and s.h_casse[q] > 0.1:
						gam.append(s.H_casse[q] / s.h_casse[q])
		print("%s : %d vagues, H %.1f/%.1f/%.1f, c %.1f/%.1f, c²/gH %.2f, H/h %.2f/%.2f/%.2f, angle 5%% %.0f 50%% %.0f 95%% %.0f, part <30° %.2f, saut de vitesse sur 2 m méd %.2f 95%% %.2f, saut H /m max %.3f" % [region, haut.size(), _q(haut, .05), _q(haut, .5), _q(haut, .95), _q(vit, .05), _q(vit, .95), _q(rap, .5), _q(gam, .05), _q(gam, .5), _q(gam, .95), _q(angle, .05), _q(angle, .5), _q(angle, .95), angle.filter(func(x): return x < 30.0).size() / float(angle.size()), _q(saut_v, .5), _q(saut_v, .95), _q(saut_h, 1.0)])

func glisse() -> void:
	# Vitesses, accélérations et rotations selon la hauteur, pilote des figures (bas/haut/retour).
	var Fig: GDScript = load("res://tools/pilote_figures.gd")
	for H in [1.0, 1.5, 2.0, 3.0, 4.0, 5.5]:
		for qui in ["droit", "figures"]:
			_reg(H, sqrt(9.81 * H * 2.28) * 0.85)
			var s := _surfeur()
			var p: RefCounted = Fig.new(qui == "droit")
			var vs: Array = []
			var g: Array = []
			var rot: Array = []
			var va: Array = []
			var route := 0.0
			while (s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT) and s.t_ride < 25.0:
				p.piloter(s)
				var v0 := s.v
				var c0 := s.cap
				s.avancer(1.0 / 60.0)
				if s.t_ride > 1.0:
					vs.append(s.vitesse_sol())
					va.append((s.v - s._eau()).length())
					g.append((s.v - v0).length() * 60.0 / 9.81)
					rot.append(rad_to_deg(c0.angle_to(s.cap)) * 60.0)
			if vs.is_empty(): continue
			print("H %.1f %s : %.1f s %s | sol moy %.1f max %.1f m/s, repère √(c²+2gH) %.1f | eau moy %.1f max %.1f | g méd %.2f 95%% %.2f max %.2f | rotation 95%% %.0f°/s" % [H, qui, s.t_ride, s.message, vs.reduce(func(a, b): return a + b) / vs.size(), _q(vs, 1.0), sqrt(forme.c * forme.c + 2 * 9.81 * H), va.reduce(func(a, b): return a + b) / va.size(), _q(va, 1.0), _q(g, .5), _q(g, .95), _q(g, 1.0), _q(rot, .95)])
	# Vitesse de pointe le long de la vague tenue 3 s : filer droit contre pomper (monter et descendre), selon la cadence.
	for cas in [[0.45, 1.5], [0.45, 2.5], [0.9, 1.5], [0.9, 2.5]]:
		var amp: float = cas[0]
		var H: float = cas[1]
		var l := "pouce ±%.2f H %.1f, c %.1f : " % [amp, H, sqrt(9.81 * H * 2.28)]
		for cad in [0.0, 0.7, 1.0, 1.4, 2.0]:
			_reg(H, 5.0, 0.5)
			var s := _surfeur()
			var b := Pilote.new(-0.9)
			var d := 0.0
			var t := 0.0
			while (s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT) and t < 5.0:
				if s.t_ride < 1.5: b.piloter(s)
				else:
					t += 1.0 / 60.0
					var h := s.p.y / maxf(forme._h, 0.2)
					s.commande = Vector2(1.0, clampf((0.55 - h) * 1.5 - s.v.dot(s.tu) * 0.3, -0.3, 0.3)) if cad == 0.0 else Vector2(1.0, amp * sin(TAU * cad * t))
					d += s.v.z / 60.0
				s.avancer(1.0 / 60.0)
			l += "cadence %.1f → %.1f m/s (%s, a%.1f) ; " % [cad, d / maxf(t, 0.1), s.message, forme.a]
		print(l)
	# Virage en bas : vitesse avant et après.
	for H in [1.5, 2.5]:
		_reg(H, 5.5)
		var s := _surfeur()
		var m := Moniteur.new("bas")
		var l := ""
		var ph := ""
		while s.etat <= Surfeur.DEBOUT and s.t_ride < 9.0:
			m.piloter(s)
			if m.phase != ph:
				ph = m.phase
				l += " %s %.1f" % [ph, s.vitesse_sol()]
			s.avancer(1.0 / 60.0)
		print("virage en bas H %.1f, vitesse sol à l'entrée de chaque phase :%s" % [H, l])
	# Même vague à 30, 60, 120 images/s.
	for hz in [30.0, 60.0, 120.0]:
		_reg(2.0, 5.5)
		var s := _surfeur()
		var t := 0.0
		while s.etat <= Surfeur.DEBOUT and t < 12.0:
			if s.etat == Surfeur.RAME and s.pret and s.tu.y > 0.42: s.se_lever()
			s.commande = Vector2(0.7, 0.8 * sin(t * 2.5))
			s.avancer(1.0 / hz)
			t += 1.0 / hz
		print("%d images/s : z %.2f, v %.2f, %s %.2f s" % [hz, s.z, s.vitesse_sol(), s.message, s.t_ride])
	# Loin sur l'épaule : la vague le lâche-t-elle ?
	for H in [1.0, 2.0, 3.5]:
		_reg(H, 3.0)
		var s := _surfeur()
		var l := ""
		var suiv := 2.0
		while s.etat <= Surfeur.DEBOUT and s.t_ride < 25.0:
			if s.etat == Surfeur.RAME and s.pret and s.tu.y > 0.42: s.se_lever()
			s.commande = Vector2(1.0, 0.0)
			s.avancer(1.0 / 60.0)
			if s.t_ride > suiv:
				suiv += 3.0
				l += " %.0fs a%.1f pente%.0f° vz%.1f" % [s.t_ride, forme.a, rad_to_deg(asin(s.tu.y)), s.v.z]
		print("tout droit devant, H %.1f :%s | %s %.1f s" % [H, l, s.message, s.t_ride])

func hasard() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(OS.get_environment("GRAINE")) if OS.get_environment("GRAINE") != "" else 1
	var raisons := {}
	var alertes := {}
	var n := 0
	var t0 := Time.get_ticks_msec()
	var figs := {}
	var durees: Array = []
	var vols: Array = []
	while Time.get_ticks_msec() - t0 < 100000:
		n += 1
		_reg(r.randf_range(0.6, 5.0), r.randf_range(3.0, 9.0), r.randf_range(0.0, 1.8), 25.0)
		forme.z_monde = r.randf_range(0.0, 300.0)
		var s := _surfeur()
		s.vent = Vector2(r.randf_range(-10, 12), r.randf_range(-6, 6))
		forme.clapot = VueVague.clapot_de(s.vent)
		var suite := 0.0
		var but := Vector2.ZERO
		var pire := ""
		while s.etat <= Surfeur.DEBOUT and s.t_ride < 40.0:
			if s.etat == Surfeur.RAME and s.pret and r.randf() < 0.05: s.se_lever()
			suite -= 1.0 / 60.0
			if suite <= 0.0:
				suite = r.randf_range(0.15, 1.1)
				but = Vector2.from_angle(r.randf_range(0, TAU)) * r.randf_range(0.3, 1.0)
				if r.randf() < 0.45: but.x = absf(but.x)
			s.commande = s.commande.lerp(but, 0.3)
			var p0 := s.p
			var v0 := s.v
			var e0 := s.etat
			var f0 := s.flotte
			var w0 := s.vol
			s.avancer(1.0 / 60.0)
			if e0 != Surfeur.DEBOUT or s.etat != Surfeur.DEBOUT: continue
			var saut := (s.p - p0).length() - maxf(v0.length(), s.v.length()) / 60.0
			var etiq := "%s" % ("levre" if f0 > 0.0 or s.flotte > 0.0 else ("vol" if w0 > 0.0 or s.vol > 0.0 else ("tube" if s.dans_tube else "face")))
			for c in [["position NaN", not s.p.is_finite() or not s.v.is_finite()], ["saut > 25 cm", saut > 0.25], ["à-coup > 8 g", (s.v - v0).length() * 60.0 / 9.81 > 8.0], ["vitesse > 1,6 repère", s.vitesse_sol() > 1.6 * sqrt(forme.c * forme.c + 19.62 * forme.H)], ["sous le creux", s.p.y < -0.25 * forme.H], ["arrêté sur l'eau", (s.v - s._eau()).length() < 0.8 and s.vol <= 0.0 and s.flotte <= 0.0]]:
				if c[1]:
					var k := "%s (%s)" % [c[0], etiq]
					alertes[k] = alertes.get(k, 0) + 1
					if alertes[k] <= 2:
						print("   alerte %s : vague %d H %.1f a %.2f u %.0f v (%.1f %.1f %.1f) avant (%.1f %.1f %.1f) saut %.2f creux %.1f" % [k, n, forme.H, forme.a, s.u, s.v.x, s.v.y, s.v.z, v0.x, v0.y, v0.z, saut, forme.creux_ici])
			if w0 > 0.0 and s.vol <= 0.0: vols.append(w0)
		durees.append(s.t_ride)
		raisons[s.message] = raisons.get(s.message, 0) + 1
		for x in s.figures.faites: figs[x.genre] = figs.get(x.genre, 0) + 1
	print("hasard : %d vagues, durée méd %.1f s, fins %s" % [n, _q(durees, .5), raisons])
	print("figures au hasard : %s ; vols méd %.2f max %.2f (%d)" % [figs, _q(vols, .5), _q(vols, 1.0), vols.size()])
	print("alertes (images) : %s" % alertes)

func depart() -> void:
	# Part des départs réussis (debout 2 s plus tard), selon la hauteur et le creux ; appui « idéal » du pilote, ou dès que la vague porte.
	for H in [0.6, 0.8, 1.0, 1.5, 2.5, 3.5, 4.5, 5.5, 7.0]:
		var l := "H %.1f :" % H
		for creux in [0.1, 0.5, 1.0, 1.6]:
			for tot in [false, true]:
				var ok := 0
				var raisons := {}
				for k in 10:
					_reg(H, sqrt(9.81 * H * 2.28) * 0.85, creux)
					forme.z_monde = 13.0 * k
					var s := _surfeur()
					var p := Pilote.new(-0.9)
					while s.etat <= Surfeur.DEBOUT and s.t_ride < 2.5:
						if tot and s.etat == Surfeur.RAME:
							if s.pret: s.se_lever()
						else:
							p.piloter(s)
						s.avancer(1.0 / 60.0)
					ok += int(s.etat == Surfeur.DEBOUT)
					if s.etat != Surfeur.DEBOUT: raisons[s.message] = raisons.get(s.message, 0) + 1
				l += " | creux %.1f %s %d/10%s" % [creux, "tôt" if tot else "pilote", ok, " " + str(raisons.keys()[0]) if not raisons.is_empty() else ""]
		print(l)

func chute_h() -> void:
	# Drop de grosse vague, image par image.
	for H in [2.0, 5.5]:
		_reg(H, sqrt(9.81 * H * 2.28) * 0.85, 0.8)
		var s := _surfeur()
		var p := Pilote.new(-0.9)
		var i := 0
		while s.etat <= Surfeur.DEBOUT and s.t_ride < 2.5:
			p.piloter(s)
			s.avancer(1.0 / 60.0)
			i += 1
			if s.etat == Surfeur.DEBOUT and i % 9 == 0:
				print("H%.1f t%.2f a%.2f u%.0f h%.2f pente %.0f° v(%.1f %.1f %.1f) cmd %s" % [H, s.t_ride, forme.a, s.u, s.p.y / forme._h, rad_to_deg(asin(clampf(s.tu.y, -1, 1))), s.v.x, s.v.y, s.v.z, s.commande.snapped(Vector2(.1, .1))])
		print("   fin : " + s.message)

func mousse_v() -> void:
	# Temps passé et vitesse atteinte loin dans la partie cassée.
	for creux in [0.2, 1.0, 1.6]:
		for H in [1.0, 2.0, 4.0]:
			_reg(H, 7.0, creux)
			var s := _surfeur()
			var p := Pilote.new(-0.9)
			var vm := 0.0
			var am := 0.0
			while s.etat <= Surfeur.DEBOUT and s.t_ride < 12.0:
				if s.t_ride < 2.0: p.piloter(s)
				else: s.commande = Vector2(-0.6, 0.0) if s.t_ride < 4.0 else Vector2(1.0, 0.0)
				s.avancer(1.0 / 60.0)
				if forme.a > 1.8: vm = maxf(vm, s.vitesse_sol())
				am = maxf(am, forme.a)
			print("creux %.1f H %.1f : %s %.1f s, âge max %.1f, vitesse max en zone cassée %.1f (repère %.1f)" % [creux, H, s.message, s.t_ride, am, vm, sqrt(forme.c * forme.c + 19.62 * H)])

func score_abus() -> void:
	# Le même geste répété : vaut-il mieux qu'un beau ride ? Points par figure sur une vague de 25 s.
	for quoi in ["floater", "aerien", "aerien360", "rebond", "derapage", "haut", "tube", "file"]:
		var tot := 0.0
		var faites := 0
		var duree := 0.0
		for k in 8:
			_reg(1.8, 5.0 + 0.15 * k, 0.9, 25.0)
			forme.z_monde = 11.0 * k
			var s := _surfeur()
			var p: RefCounted = Pilote.new(0.7 if quoi == "tube" else -0.9) if quoi in ["tube", "file"] else Moniteur.new(quoi)
			while s.etat <= Surfeur.DEBOUT:
				p.piloter(s)
				s.avancer(1.0 / 60.0)
			var j := Journee.new("finistere")
			tot += j.score(s)
			faites += s.figures.faites.size()
			duree += s.t_ride
		print("%s : %.0f points par vague, %.1f figures, %.1f s" % [quoi, tot / 8, faites / 8.0, duree / 8])

func spots() -> void:
	# Sur les vraies vagues : départs par taille, sections qui ferment, angle de déroulement par niveau.
	var paquets := {}
	var niveaux := {}
	var sections: Array = []
	var perdu := {}
	for region in ["finistere", "oahu", "tahiti", "californie"]:
		for jj in 3:
			var j := Journee.new(region)
			j.tirer(jj * 29 + 5)
			j.calculer()
			for i in j.spots.size():
				for r0 in j.spots[i].rides:
					for f in [0.7, 1.0, 1.3]:
						var r: Dictionary = j.vague(i, r0.sens, f)
						forme.temps = 0.0
						forme.z_monde = 0.0
						forme.regler(r)
						var cle := "%d-%d m" % [int(r.H), int(r.H) + 1]
						if not paquets.has(cle): paquets[cle] = [0, 0, 0]
						for tot in 2:
							var s := _surfeur()
							var p := Pilote.new(-0.9)
							while s.etat <= Surfeur.DEBOUT and s.t_ride < 2.5:
								if tot == 1 and s.etat == Surfeur.RAME:
									if s.pret: s.se_lever()
								else: p.piloter(s)
								s.avancer(1.0 / 60.0)
							paquets[cle][tot] += int(s.etat == Surfeur.DEBOUT)
							if s.etat != Surfeur.DEBOUT: perdu[s.message] = perdu.get(s.message, 0) + 1
						paquets[cle][2] += 1
						if f == 1.0 and not r.has("secours"):
							var niv: int = j.notes[i].niveau if j.notes.size() > i and j.notes[i].has("niveau") else -1
							if not niveaux.has(niv): niveaux[niv] = []
							var n := 0
							var z := 4.0
							while z < minf(r.longueur, 380.0):
								niveaux[niv].append(rad_to_deg(atan2(r.c, forme.v_en(z))))
								var dt := forme.spot_en(z + 8.0, 0) - forme.spot_en(z, 0)
								if dt < 8.0 / (1.7 * r.longueur / maxf(r.duree, 0.1)):
									n += 1
									z += 8.0
								z += 2.0
							sections.append(n)
	print("départs réussis (pilote, tôt, essais) : %s ; échecs %s" % [paquets, perdu])
	for k in niveaux: print("niveau %d : angle 10%% %.0f, 50%% %.0f, 90%% %.0f (%d points)" % [k, _q(niveaux[k], .1), _q(niveaux[k], .5), _q(niveaux[k], .9), niveaux[k].size()])
	print("sections de 8 m qui filent 1,7 fois plus vite que la vague : %d sur %d vagues ; vagues qui en ont : %d" % [sections.reduce(func(a, b): return a + b), sections.size(), sections.filter(func(x): return x > 0).size()])

func allure() -> void:
	# Par niveau voulu du spot : angle, vitesse de la cassure, durée, difficulté du jour, tenue du pilote prudent, temps de calcul.
	var par := {}
	for region in OS.get_environment("REGIONS").split(","):
		for jj in 3:
			var j := Journee.new(region)
			j.tirer(jj * 31 + 7)
			for i in j.spots.size():
				var t0 := Time.get_ticks_msec()
				j.preparer(i)
				var ms := Time.get_ticks_msec() - t0
				var k: Dictionary = j.cote.lire(j.cles[i]).caractere
				if j.spots[i].rides.is_empty():
					print("FERME %s jour %d" % [j.cles[i], jj])
					continue
				var r: Dictionary = j.spots[i].rides[0]
				forme.temps = 0.0
				forme.z_monde = 0.0
				forme.regler(r)
				var s := _surfeur()
				var p := Pilote.new(-0.9)
				while s.etat <= Surfeur.DEBOUT:
					p.piloter(s)
					s.avancer(1.0 / 60.0)
				if not par.has(int(k.niveau)): par[int(k.niveau)] = []
				par[int(k.niveau)].append([r.angle, r.longueur / r.duree, r.duree, j.difficulte(r), minf(s.t_ride / r.duree, 1.0), ms, r.duree / k.duree[0]])
				if OS.get_environment("DETAIL") != "": print("  %s n%d angle %.0f v %.1f durée %.0f (veut %.0f-%.0f) H %.1f creux %.1f difficulté %d pilote %.1f s %s %d ms" % [j.cles[i], k.niveau, r.angle, r.longueur / r.duree, r.duree, k.duree[0], k.duree[1], r.H, r.creux, j.difficulte(r), s.t_ride, s.message, ms])
	for n in [1, 2, 3, 4, 5]:
		if not par.has(n): continue
		var l := "niveau %d (%d)" % [n, par[n].size()]
		for c in [["angle", 0], ["v", 1], ["durée", 2], ["difficulté", 3], ["tenu", 4], ["ms", 5]]:
			var a: Array = par[n].map(func(x): return x[c[1]])
			l += " | %s %.1f/%.1f/%.1f" % [c[0], _q(a, .1), _q(a, .5), _q(a, .9)]
		print(l)

func pompe() -> void:
	# Section rapide : combien de temps avant que la cassure le rattrape, droit devant ou en pompant (pouce vers l'avant, de haut en bas).
	for H in [1.2, 2.0, 3.0]:
		for part in [1.0, 1.2, 1.4]:
			var l := "H %.1f, cassure à %.1f m/s : " % [H, sqrt(9.81 * H * 2.0) * part]
			for cas in [[0.0, 0.0], [0.5, 0.8], [0.5, 1.2], [0.8, 0.8], [0.8, 1.2], [0.8, 3.0]]:
				var tt := 0.0
				var dd := 0.0
				var af := 0.0
				var fin := 0.0
				for k in 6:
					var v: float = sqrt(9.81 * H * 2.0) * part
					var table := PackedFloat32Array()
					for i in SpotSim.N_TABLE:
						var z: float = i + SpotSim.Z0
						table.append_array([absf(z) / 4.5 if z < 12.0 else 12.0 / 4.5 + (z - 12.0) / v, 1.0, 0.6, 1.0])
					forme.temps = 0.0
					forme.z_monde = 9.0 * k
					forme.regler({"H": H, "c": sqrt(9.81 * H * 2.0), "longueur": 150.0, "duree": 30.0, "table": table})
					var s := _surfeur()
					var b := Pilote.new(-0.9)
					var t := 0.0
					while s.etat <= Surfeur.DEBOUT and t < 10.0:
						if s.t_ride < 1.5: b.piloter(s)
						else:
							t += 1.0 / 60.0
							var h := s.p.y / maxf(forme._h, 0.2)
							var tenir := clampf((0.5 - h) * 1.5 - s.v.dot(s.tu) * 0.3, -0.3, 0.3)
							s.commande = Vector2(1.0, tenir if cas[0] == 0.0 else clampf(tenir + cas[0] * sin(TAU * cas[1] * t), -1.0, 1.0))
							if t > 3.0:
								dd += s.v.z / 60.0
							af = forme.a
							if OS.get_environment("SUIVI") != "" and k == 0 and H == 2.0 and part == 1.3 and cas[0] == 0.8 and int(t * 60) % 10 == 0:
								print("t%.1f a%.2f z%.0f h%.2f vz%.1f sol%.1f pente%.2f jambes%.2f pousse%.2f v_en%.1f mousse%.1f cmd%s" % [t, forme.a, s.z, h, s.v.z, s.vitesse_sol(), s.tu.y, s._jambes, s._pousse_s, forme.v_en(s.z + 2.0), s.mousse, s.commande.snapped(Vector2.ONE * .01)])
						s.avancer(1.0 / 60.0)
					tt += maxf(t - 3.0, 0.0)
					fin += af / 6.0
				l += "%s %.1f m/s avance %.1f | " % ["droit" if cas[0] == 0.0 else "±%.1f %.1f Hz" % cas, dd / maxf(tt, 0.01), -fin]
			print(l)
