## La lumière du moment : couleurs du ciel, de l'eau, de la mousse… et la palette qui va avec.
## Données : data/ambiances.json, data/palettes/<nom>.txt (tools/generer_palettes.py). Les shaders la lisent par ambiance.gdshaderinc.
class_name Ambiance
extends RefCounted

static var toutes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/ambiances.json"))
static var actuelle := "couchant"
static var tropiques := false       # décor de la région : palmiers, récif, verts vifs
static var decor := 0               # décor de la planche du jour
static var _pixels: Array[ShaderMaterial] = []      # les passages en pixel art à repeindre

static func appliquer(nom: String) -> void:
	actuelle = nom
	for cle: String in toutes[nom]:
		if cle in ["nom", "soleil", "tenue"]:
			continue
		var v = toutes[nom][cle]
		if v is Array:
			v = Vector3(v[0], v[1], v[2]) if v.size() == 3 else Vector4(v[0], v[1], v[2], v[3])
		RenderingServer.global_shader_parameter_set("a_" + cle, v)
	for m in _pixels:
		_poser_palette(m)

static func peindre(pixel: ShaderMaterial) -> void:
	_pixels.append(pixel)
	_poser_palette(pixel)

static func _poser_palette(m: ShaderMaterial) -> void:
	var p := palette()
	m.set_shader_parameter("palette", p)
	m.set_shader_parameter("n_palette", p.size())

## Direction du soleil : azimut du décor, hauteur de l'ambiance.
static func soleil(base: Array) -> Vector3:
	var s: Array = toutes[actuelle].soleil
	var h := deg_to_rad(s[0])
	var plat := Vector3(base[0], 0.0, base[2]).normalized().rotated(Vector3.UP, deg_to_rad(s[1]))
	return plat * cos(h) + Vector3(0, sin(h), 0)

static func couleur(cle: String) -> Color:
	var c: Array = toutes[actuelle][cle]
	return Color(c[0], c[1], c[2])

static func palette() -> PackedVector3Array:
	var couleurs := PackedVector3Array()
	for ligne in FileAccess.get_file_as_string("res://data/palettes/%s.txt" % actuelle).split("\n", false):
		var c := Color.html(ligne)
		couleurs.append(Vector3(c.r, c.g, c.b))
	if tropiques:                          # les palettes d'origine n'ont pas de vert végétal
		for t: Array in [["roche_jour", Vector3(0.55, 0.98, 0.40), [1.22, 1.0, 0.78]], ["roche_ombre", Vector3(0.62, 1.12, 0.78), [1.25, 0.95, 0.7]], ["roche_jour", Vector3(0.95, 0.90, 0.82), [0.95, 0.7]], ["sable_jour", Vector3(0.80, 0.62, 0.35), [1.0]]]:
			var b := couleur(t[0])
			for f: float in t[2]:
				couleurs.append(Vector3(b.r, b.g, b.b) * t[1] * f)
	return couleurs
