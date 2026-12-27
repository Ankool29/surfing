## Le vrai jeu avec son vrai son : la plage, puis une vague surfée par le pilote. À lancer avec --write-movie /tmp/son.avi --fixed-fps 30.
## GRAINE (journée), SPOT (0 à 7), PLAGE et SURF (secondes), AGE (0,7 : dans le tube).
extends SceneTree

const Pilote := preload("res://tools/pilote.gd")

func _env(nom: String, defaut: float) -> float:
	return float(OS.get_environment(nom)) if OS.get_environment(nom) != "" else defaut

func _initialize() -> void:
	seed(int(_env("GRAINE", 1)))
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var j = scene.journee
	j._attendre()
	for i in j.jour.spots.size():
		var s: SpotSim = j.jour.spots[i]
		print("spot %d : %s" % [i, "rien" if s.rides.is_empty() else "H %.1f creux %.2f durée %.0f s" % [s.rides[0].H, s.rides[0].table[40 * 4 + 2], s.rides[0].duree]])
	j.i_spot = int(_env("SPOT", 0))
	j._arriver(j.i_spot)
	var trace := ""
	for i in int(_env("PLAGE", 12.0) * 30.0):
		await process_frame
		trace += _ligne(scene, i, "plage")
	var r: Array = j.jour.spots[j.i_spot].rides
	j._partir(r[0].sens if r.size() > 0 else 1)
	var pilote := Pilote.new(_env("AGE", 0.7))
	for i in int(_env("SURF", 20.0) * 30.0):
		var s: Surfeur = scene.vue_vague.surfeur
		pilote.piloter(s)
		scene.pouce.vecteur = Vector2(s.commande.x * -scene.sens, s.commande.y)
		await process_frame
		trace += _ligne(scene, i, ["rame", "debout", "chute", "fini"][s.etat] + (" TUBE" if s.dans_tube else ""))
	print(trace)
	quit()

func _ligne(scene: Node, i: int, quoi: String) -> String:
	if i % 15 > 0:
		return ""
	var g: Dictionary = scene.son.gains
	return "%5.1f %-12s gr %.2f ch %.2f mo %.2f ve %.2f pl %.2f ge %.2f tu %.2f | coups %d (%.2f) souffles %d\n" % [i / 30.0, quoi, g.grondement, g.chuintement, g.mousse, g.vent, g.planche, g.gerbe, g.tube, scene.son.impacts, scene.son.dernier_impact, scene.son.souffles]
