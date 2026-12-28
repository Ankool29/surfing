## Banc du floater : une partie de la vague ferme d'un coup. Combien passent en filant, combien par-dessus la lèvre ?
## « pres » : surfeur tout près de la mousse. godot --headless --path . -s res://tools/banc_floater.gd
extends SceneTree
const Pilote := preload("res://tools/pilote.gd")
func _initialize() -> void:
	var fv = JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json"))
	var eau: Image = (load("res://art/vague3d/eau.png") as Texture2D).get_image()
	eau.decompress()
	var forme := VagueForme.new(fv, FileAccess.get_file_as_bytes("res://data/vague3d.bin").to_float32_array(), eau)
	var fs = JSON.parse_string(FileAccess.get_file_as_string("res://data/surfeur.json"))
	var bilan := {}
	for L in [9, 16]:
		for qui in ["file", "floater", "file pres", "floater pres"]:
			var ok := 0
			var n := 0
			var mont := 0
			var raisons := {}
			for z0 in range(24, 52, 2):
				var table := PackedFloat32Array()
				for i in SpotSim.N_TABLE:
					var z: float = i + SpotSim.Z0
					var t: float = absf(z) / 5.0
					if z > z0: t = z0 / 5.0 + minf(z - z0, L) * 0.04 + maxf(z - z0 - L, 0.0) / 5.0
					table.append_array([t, 1.0, 0.7, 1.0])
				forme.temps = 0.0
				forme.z_monde = 0.0
				forme.regler({"H": 1.8, "c": 6.0, "longueur": 150.0, "duree": 30.0, "table": table})
				var s := Surfeur.new(fs, forme)
				s.recommencer(-3.4)
				var m := Moniteur.new("floater")
				var b := Pilote.new(-0.3 if qui.ends_with("pres") else -0.9)
				var vu := false
				while (s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT) and s.z < z0 + L + 8:
					if s.t_ride < 1.0 or qui.begins_with("file"): b.piloter(s)
					else:
						# il voit la section : il descend, monte, passe dessus
						var reste: float = z0 - forme.z_cassure()
						vu = vu or s.flotte > 0.0
						if vu and s.flotte <= 0.0: b.piloter(s)
						elif s.flotte > 0.0: s.commande = Vector2(0.8, 0.8) if s.z < z0 + L + 1 else Vector2(0.8, -0.8)
						elif reste > 13.0 or s.z > z0 + L: b.piloter(s)
						elif reste > 9.0: s.commande = Vector2(0.9, -0.8)
						else: s.commande = Vector2(0.8, 0.8)
					s.avancer(1.0 / 60.0)
				n += 1
				mont += int(vu)
				ok += int(s.etat == Surfeur.DEBOUT)
				if s.etat != Surfeur.DEBOUT: raisons[s.message] = raisons.get(s.message, 0) + 1
			bilan["%s %d" % [qui, L]] = ok
			print("section %d m, %s : %d sur %d passent, %d montées %s" % [L, qui, ok, n, mont, raisons])
	var bon: bool = bilan["floater 9"] >= 12 and bilan["floater pres 16"] >= bilan["file pres 16"] + 4
	print("%s : le floater fait franchir une section qui ferme" % ("oui" if bon else "NON"))
	quit(0 if bon else 1)
