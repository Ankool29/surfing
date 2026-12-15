# Vérification sans écran : charge chaque script du projet et compte les erreurs.
# godot --headless --path . -s res://tools/verif.gd
extends SceneTree

func _init() -> void:
	var erreurs := 0
	var scripts := _lister("res://")
	for chemin in scripts:
		var s = load(chemin)
		if s == null or (s is GDScript and s.reload() != OK):
			print("ERREUR : ", chemin)
			erreurs += 1
	print("Scripts vérifiés : %d, erreurs : %d" % [scripts.size(), erreurs])
	quit(1 if erreurs > 0 else 0)

func _lister(dossier: String) -> Array[String]:
	var res: Array[String] = []
	for f in DirAccess.get_files_at(dossier):
		if f.ends_with(".gd") and dossier.path_join(f) != "res://tools/verif.gd":
			res.append(dossier.path_join(f))
	for d in DirAccess.get_directories_at(dossier):
		if not d.begins_with(".") and d != "addons":
			res.append_array(_lister(dossier.path_join(d)))
	return res
