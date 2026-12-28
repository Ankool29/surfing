## Banc d'essai des journées, sans écran : variété, spot surfable, accord entre la note et le pilote, cassure identique.
## godot --headless --path . -s res://tools/banc_journee.gd   (JOURS=50)
extends SceneTree

const Pilote := preload("res://tools/pilote.gd")
var echecs := 0

func _init() -> void:
	var n := int(OS.get_environment("JOURS")) if OS.get_environment("JOURS") != "" else 50
	var ok := 0
	var ecart := 0.0
	var gagnants := {}
	var surfables := {}
	var nuls := 0
	var t0 := Time.get_ticks_msec()
	var raisons := {}
	var liste: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/jours.json")).finistere
	var jours: Array[Journee] = []
	for g in n:
		var j := Journee.new()
		j.tirer(int(liste[g * 7 % liste.size()]))
		j.calculer()
		var c := j.classement()
		ok += int(j.spots.any(func(s: SpotSim) -> bool: return s.rides.size() > 0 and s.rides[0].duree >= 6.0))
		ecart += j.notes[c[0]].note - j.notes[c[-1]].note
		gagnants[j.noms[c[0]]] = gagnants.get(j.noms[c[0]], 0) + 1
		for i in j.spots.size():
			surfables[j.noms[i]] = surfables.get(j.noms[i], 0) + int(j.spots[i].rides.size() > 0 and j.spots[i].rides[0].duree >= 6.0)
			nuls += int(j.notes[i].note == 0.0)
			raisons[j.notes[i].raison] = raisons.get(j.notes[i].raison, 0) + 1
		if g < 5:
			print("jour %d : %.1f m %.0f s, vent %d km/h | " % [g, j.houle.x, j.houle.y, j.vent.force * 3.6], " | ".join(c.map(func(i: int) -> String: return "%s (%d°) %d : %s" % [j.noms[i], j.orientations[i], j.notes[i].note, j.notes[i].raison])))
		if g < 14:
			jours.append(j)
	print("%d ms par journée, %d %% de spots insurfables, écart moyen %.0f points" % [(Time.get_ticks_msec() - t0) / n, 100 * nuls / (n * jours[0].spots.size()), ecart / n])
	print("meilleur spot : %s\nvague de 6 s ou plus : %s" % [gagnants, surfables])
	print(raisons)
	_vrai("une vague de 6 s ou plus chaque jour (%d sur %d)" % [ok, n], ok == n)
	_vrai("aucun spot ne gagne presque toujours", gagnants.values().max() < n * 0.7 and gagnants.size() >= 4)
	# Accord entre la note et le pilote.
	var forme := VagueForme.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json")), FileAccess.get_file_as_bytes("res://data/vague3d.bin").to_float32_array(), (load("res://art/vague3d/eau.png") as Texture2D).get_image())
	var accords := 0
	var paires := 0
	var pertes := 0.0
	var ratios := PackedFloat32Array()
	for j in jours:
		var s_pilote: Array[float] = []
		for i in j.spots.size():
			var sp := j.spots[i]
			var total := 0.0
			if sp.rides.size() > 0:
				forme.regler(sp.rides[0])
				var s := Surfeur.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/surfeur.json")), forme)
				s.vent = Vector2.from_angle(deg_to_rad(sp.vent.direction)) * sp.vent.force * Vector2(1.0, sp.rides[0].sens)
				forme.clapot = VueVague.clapot_de(s.vent)
				for but in [-0.8, 0.5, 0.3]:
					s.recommencer(-3.4)
					var p := Pilote.new(but)
					while s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT:
						p.piloter(s)
						s.avancer(1.0 / 60.0)
					total = maxf(total, j.score(s))
				# La cassure vue de la plage (phase de la houle) et celle de la vague surfée (table) avancent ensemble.
				var r := sp.rides[0]
				var t_plage: float = (_phase(sp, r.fin) - _phase(sp, r.debut)) / sp.sim.omega
				ratios.append(t_plage / _duree_table(r))
			s_pilote.append(total)
			if OS.get_environment("DETAIL") != "" and sp.rides.size() > 0:
				var q := sp.rides[0]
				print("   note %3d pilote %4d | durée %4.1f angle %2d H %.1f creux %.1f clapot %.2f c %.1f fam %d" % [j.notes[i].note, total, q.duree, q.angle, q.H, q.creux, forme.clapot, q.c, sp.famille])
		for a in j.spots.size():
			for b in range(a + 1, j.spots.size()):
				if absf(j.notes[a].note - j.notes[b].note) > 12.0:
					paires += 1
					accords += int((j.notes[a].note > j.notes[b].note) == (s_pilote[a] > s_pilote[b]))
		pertes += s_pilote[j.classement()[0]] / maxf(s_pilote.max(), 1.0) / jours.size()
	print("note et pilote d'accord sur %d paires sur %d ; le meilleur spot donne %d %% du meilleur score" % [accords, paires, roundi(pertes * 100.0)])
	_vrai("accord d'au moins 80 %", accords >= paires * 0.8 and pertes > 0.8)
	var tri := Array(ratios)
	tri.sort()
	print("durée du déroulement, plage / vague surfée : médiane %.2f, de %.2f à %.2f" % [tri[tri.size() / 2], tri[tri.size() / 10], tri[tri.size() * 9 / 10]])
	_vrai("même cassure sur la plage et dans la vague", absf(tri[tri.size() / 2] - 1.0) < 0.2)
	var ciels := {}
	for g in liste.size():
		var x := Journee.new()
		x.tirer(int(liste[g % liste.size()]))
		ciels[x.ambiance] = ciels.get(x.ambiance, 0) + 1
	print("ciels sur %d journées : " % liste.size(), ciels)
	var tous: bool = ciels.size() == Ambiance.toutes.size() and ciels.values().min() * 25 >= liste.size()
	echecs += int(not tous)
	print("oui : " if tous else "NON : ", "chaque ciel revient au moins une fois sur 25")
	print("Échecs : %d" % echecs)
	quit(1 if echecs > 0 else 0)

func _phase(s: SpotSim, j: int) -> float:
	var x := s.x_casse[j] / s.dx
	var i := int(x)
	return lerpf(s.phase[i * s.nz + j], s.phase[mini(i + 1, s.nx - 1) * s.nz + j], x - i)

func _duree_table(r: Dictionary) -> float:
	var z := clampi(int(r.longueur), 1, SpotSim.N_TABLE + SpotSim.Z0 - 1)
	return r.table[(z - SpotSim.Z0) * 4]

func _vrai(nom: String, ok: bool) -> void:
	print("%s : %s" % [nom, "oui" if ok else "NON"])
	if not ok:
		echecs += 1
