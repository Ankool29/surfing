## Garde les journées où un spot au moins offre une vague de 6 s : data/jours.json. À relancer si les spots ou la physique changent.
## DE=0 A=200 godot --headless --path . -s res://tools/choisir_jours.gd > morceau   (lignes « jour graine durée… »)
extends SceneTree

func _initialize() -> void:
	for g in range(int(OS.get_environment("DE")), int(OS.get_environment("A"))):
		var j := Journee.new()
		j.tirer(g)
		var l := "jour %d" % g
		for i in j.spots.size():
			j.preparer(i)
			var r := j.spots[i].rides
			l += " %s:%.1f:%.1f:%d" % [j.cles[i], r[0].duree if r.size() else 0.0, r[0].H if r.size() else 0.0, j.notes[i].note]
		print(l)
	quit()
