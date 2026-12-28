## Garde les journées où un spot au moins offre une vague de 6 s : data/jours.json. À relancer si les spots ou la physique changent.
## DE=0 A=200 godot --headless --path . -s res://tools/choisir_jours.gd > morceau   (lignes « jour graine durée… »)
extends SceneTree

func _initialize() -> void:
	for g in range(int(OS.get_environment("DE")), int(OS.get_environment("A"))):
		var j := Journee.new(OS.get_environment("REGION") if OS.has_environment("REGION") else "finistere")
		j.tirer(g)
		var l := "jour %d" % g
		for i in j.spots.size():
			j.preparer(i)
			var r := j.spots[i].rides
			l += " %s:%.1f:%.1f:%d" % [j.cles[i], r[0].duree if r.size() else 0.0, r[0].H if r.size() else 0.0, j.notes[i].note]
		if OS.get_environment("DETAIL") != "":
			l += "  houles %s vent %.0f m/s de %.0f, %s" % [j.houles, j.vent.force, j.vent.direction, j.spots.map(func(s: SpotSim) -> String: return "angle %.0f creux %.1f sens %d x %.0f h %.1f" % [s.rides[0].angle, s.rides[0].creux, s.rides[0].sens, s.x_casse[s.rides[0].debut], s.h_casse[s.rides[0].debut]] if s.rides.size() else "ferme")]
		print(l)
	quit()
