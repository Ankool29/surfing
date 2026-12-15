## Banc d'essai sans écran : compare la physique aux valeurs théoriques.
## godot --headless --path . -s res://tools/banc_houle.gd
extends SceneTree

var echecs := 0

func _init() -> void:
	var p := HouleSim.charger_constantes()
	var g: float = p.g
	var sim := HouleSim.new(p, 480)

	sim.T = 8.0
	sim.recalculer()
	_verifier("vitesse en eau profonde", sim.omega / sim.nombre_onde(200.0), g * sim.T / TAU)
	sim.T = 20.0
	sim.recalculer()
	_verifier("vitesse en eau peu profonde", sim.omega / sim.nombre_onde(0.3), sqrt(g * 0.3))
	sim.T = 10.0
	sim.recalculer()
	var k5 := sim.nombre_onde(5.0)
	_verifier("dispersion à 5 m", g * k5 * tanh(k5 * 5.0), sim.omega * sim.omega)

	# Point de déferlement (comparé hors de Godot à un calcul indépendant).
	for cas in [[1.5, 10.0, 0.03], [1.5, 10.0, 0.01], [1.5, 10.0, 0.15], [0.3, 18.0, 0.15]]:
		sim.H0 = cas[0]
		sim.T = cas[1]
		sim.pente = cas[2]
		sim.recalculer()
		print("CASSE H0=%s T=%s pente=%s : h=%.3f H=%.3f Ir=%.3f type=%d gamma=%.3f" % [cas[0], cas[1], cas[2], sim.h_casse, sim.H_casse, sim.iribarren, sim.type_deferlement, sim.gamma_casse])

	var debut := Time.get_ticks_usec()
	for i in 200:
		sim.echantillonner(i * 0.016)
	print("echantillonner : %.3f ms par image" % ((Time.get_ticks_usec() - debut) / 200000.0))
	print("Échecs : %d" % echecs)
	quit(1 if echecs > 0 else 0)

func _verifier(nom: String, obtenu: float, attendu: float) -> void:
	var ecart := absf(obtenu - attendu) / absf(attendu)
	print("%s : %.4f (attendu %.4f, écart %.2f %%)" % [nom, obtenu, attendu, ecart * 100.0])
	if ecart > 0.02:
		echecs += 1
