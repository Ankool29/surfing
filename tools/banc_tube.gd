## Banc d'essai de la simulation du tube (Vulkan requis : xvfb-run … --rendering-driver vulkan).
## 1) rupture de barrage comparée à Ritter ; 2) houle plongeante, masse/écume exportées dans /tmp/tube_XX.bin.
extends SceneTree

func _initialize() -> void:
	var f := TubeSim.charger_constantes()
	var tube := TubeSim.new(f)
	if tube.erreur != "":
		print("ERREUR ", tube.erreur)
		quit(1)
		return
	var g_c: float = f.g / tube.cellule
	tube.demarrer_barrage(40, 40)
	while tube.t < 0.4:
		tube.avancer(1.0 / 60.0)
	var front := 0.0
	var parts := tube.particules()
	for i in range(0, parts.size(), TubeSim.FLOTTANTS_PAR_PARTICULE):
		front = maxf(front, parts[i])
	var ritter := 42.0 + 2.0 * sqrt(g_c * 40.0) * tube.t
	print("Barrage : front à %.2f largeurs de colonne pour T = %.2f (Ritter, idéal sans frottement : %.2f)" % [(front - 2.0) / 40.0, tube.t * sqrt(2.0 * g_c / 40.0), (ritter - 2.0) / 40.0])

	var p := HouleSim.charger_constantes()
	var sim := HouleSim.new(p, 585)
	sim.pente = float(OS.get_environment("PENTE")) if OS.get_environment("PENTE") != "" else 0.05
	if OS.get_environment("H0") != "":
		sim.H0 = float(OS.get_environment("H0"))
		sim.T = float(OS.get_environment("T"))
	sim.recalculer()
	tube.demarrer_houle(sim)
	print("Houle : pente %.3f, %d particules, piston %.1f, y_mer=%.1f" % [sim.pente, tube.n_part, tube.x_piston, tube.y_mer])
	var n_image := 0
	var ms := 0.0
	var appels := 0
	while tube.t < float(OS.get_environment("DUREE") if OS.get_environment("DUREE") != "" else "30"):
		tube.avancer(1.0 / 60.0)
		ms += tube.duree_calcul_ms
		appels += 1
		if tube.t >= n_image * 0.25 + 12.0:
			var fa := FileAccess.open("/tmp/tube_%02d.bin" % n_image, FileAccess.WRITE)
			fa.store_buffer(tube.densite())
			n_image += 1
	parts = tube.particules()
	var nan := 0
	for i in range(0, parts.size(), TubeSim.FLOTTANTS_PAR_PARTICULE):
		if is_nan(parts[i]) or is_nan(parts[i + 1]):
			nan += 1
	print("Images : %d, NaN : %d, calcul moyen %.1f ms par image (ici, GPU logiciel)" % [n_image, nan, ms / appels])
	print("FENETRE %d %d %.3f %.3f %.3f %.3f %.3f %.3f" % [tube.nx, tube.ny, tube.y_mer, tube.hl, tube.pente, tube.xp, tube.xq, tube.pente_abs])
	tube.liberer()
	quit()
