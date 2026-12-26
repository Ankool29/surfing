## Banc d'essai des spots, sans écran : Snell, énergie, plage plane, fonds générés.
## godot --headless --path . -s res://tools/banc_spot.gd   (GRAINES=30 par défaut)
extends SceneTree

const Pilote := preload("res://tools/pilote.gd")
var echecs := 0

func _init() -> void:
	var sim := HouleSim.new(HouleSim.charger_constantes(), 585)
	sim.H0 = 1.5
	sim.T = 12.0
	var spot := SpotSim.new(sim)
	# 1) Fond à lignes parallèles, houle oblique : Snell (kz constant) et énergie conservée avant la cassure.
	spot.h.resize(spot.nx * spot.nz)
	for i in spot.nx:
		for j in spot.nz:
			spot.h[i * spot.nz + j] = maxf(14.0 - i * spot.dx * 0.02, 3.6)
	spot.direction = 20.0
	spot.propager()
	_verifier("Snell", spot.kz[75], sim.omega * sim.omega / 9.81 * sin(deg_to_rad(20.0)), 0.02)
	_verifier("énergie", spot.flux[-1], spot.flux[0], 0.02)
	# Bosse douce : le total de l'énergie reste le même même quand la houle converge.
	for i in spot.nx:
		for j in spot.nz:
			var e := Vector2((i - 130) / 40.0, (j - 75) / 22.0)
			spot.h[i * spot.nz + j] = 9.0 - 3.5 * exp(-e.length_squared())
	spot.direction = 0.0
	spot.propager()
	_verifier("énergie sur une bosse", spot.flux[-1], spot.flux[0], 0.02)
	# 2) Plage plane face à la houle : tout casse d'un coup.
	for i in spot.nx:
		for j in spot.nz:
			spot.h[i * spot.nz + j] = maxf(12.0 - i * spot.dx * 0.024, 0.2)
	spot.propager()
	print("plage plane : angle %.1f°, vagues surfables %d (attendu 0)" % [spot.angle_en(75), spot.rides.size()])
	if spot.rides.size() > 0:
		echecs += 1
	# 3) Fonds générés.
	var n := int(OS.get_environment("GRAINES")) if OS.get_environment("GRAINES") != "" else 30
	for fam in 3:
		var bons := 0
		var duree := 0.0
		var angles := 0.0
		var deux := 0
		var essais := 0
		var t0 := Time.get_ticks_msec()
		for g in n:
			spot.nouveau(fam, g * 1000)
			essais += spot.graine - g * 1000 + 1
			if spot.surfable():
				bons += 1
				duree += spot.rides[0].duree
				angles += spot.rides[0].angle
				deux += int(spot.rides.size() > 1 and spot.rides[1].duree > 6.0)
		print("%s : %d sur %d surfables, durée %.1f s, angle %.0f°, deux sens %d, %.1f essais, %d ms par spot" % [spot.fs.familles[fam], bons, n,
			duree / maxf(bons, 1), angles / maxf(bons, 1), deux, float(essais) / n, (Time.get_ticks_msec() - t0) / n])
		if bons < n:
			echecs += 1
	# 4) Le pilote surfe de vrais spots, devant la cassure puis dans le tube.
	var fv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json"))
	var forme := VagueForme.new(fv, FileAccess.get_file_as_bytes("res://data/vague3d.bin").to_float32_array(), (load("res://art/vague3d/eau.png") as Texture2D).get_image())
	for fam in 3:
		var bilan := {}
		var part := 0.0
		for g in 6:
			spot.nouveau(fam, g * 1000 + 7)
			forme.regler(spot.rides[0])
			var s := Surfeur.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/surfeur.json")), forme)
			for but in [-0.8, 0.7]:
				s.recommencer(-3.4)
				var pilote := Pilote.new(but)
				while s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT:
					pilote.piloter(s)
					s.avancer(1.0 / 60.0)
				part += minf(s.t_ride / forme.duree(), 1.0) / 12.0
				bilan[s.message] = bilan.get(s.message, 0) + 1
		print("pilote, %s : %d %% du ride tenu, %s" % [spot.fs.familles[fam], roundi(part * 100.0), bilan])
		if part < 0.6:
			echecs += 1
	print("Échecs : %d" % echecs)
	quit(1 if echecs > 0 else 0)

func _verifier(nom: String, obtenu: float, attendu: float, tol: float) -> void:
	var ecart := absf(obtenu - attendu) / absf(attendu)
	print("%s : %.4f (attendu %.4f, écart %.1f %%)" % [nom, obtenu, attendu, ecart * 100.0])
	if ecart > tol:
		echecs += 1
