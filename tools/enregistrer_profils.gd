## Enregistre un cycle complet de déferlement (profils par colonne, 20 par seconde) pour un fond type.
## NOM=plongeant PENTE=0.08 H0=1.5 T=10 xvfb-run -a godot --rendering-driver vulkan --path . -s res://tools/enregistrer_profils.gd
## Sortie : data/profils/<NOM>.bin (dictionnaire compressé, lu par VueFace.charger_profils).
extends SceneTree

const IPS := 20.0

func _initialize() -> void:
	var nom := OS.get_environment("NOM")
	var p := HouleSim.charger_constantes()
	var sim := HouleSim.new(p, 585)
	sim.pente = float(OS.get_environment("PENTE"))
	sim.H0 = float(OS.get_environment("H0"))
	sim.T = float(OS.get_environment("T"))
	sim.recalculer()
	var tube := TubeSim.new(TubeSim.charger_constantes())
	if tube.erreur != "":
		print("ERREUR ", tube.erreur)
		quit(1)
		return
	tube.demarrer_houle(sim)
	var prochain := 2.0 * sim.T + 8.0   # régime établi : deux vagues sont déjà passées
	var n := int(round(sim.T * IPS))
	var profils := PackedFloat32Array()
	var images := 0
	while images < n:
		while tube.t < prochain:
			tube.avancer(prochain - tube.t)
		profils.append_array(tube.profils())
		images += 1
		prochain += 1.0 / IPS
	var donnees := {
		"nom": nom, "T": sim.T, "H": sim.H_casse, "h_casse": sim.h_casse, "iribarren": sim.iribarren,
		"ips": IPS, "images": n, "nx": tube.nx, "cellule": tube.cellule,
		"y_mer": tube.y_mer, "hl": tube.hl, "pente": tube.pente, "xp": tube.xp, "xq": tube.xq,
		"pente_abs": tube.pente_abs, "x_debut": 2.0 * tube.x_piston, "x_casse": tube.x_casse,
		"profils": profils,
	}
	var fa := FileAccess.open_compressed("res://data/profils/%s.bin" % nom, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	fa.store_var(donnees)
	fa.close()
	print("Profils %s : %d images, Iribarren %.2f, H %.2f m" % [nom, n, sim.iribarren, sim.H_casse])
	tube.liberer()
	quit()
