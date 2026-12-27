## Les trois prochaines vagues vues de profil, comme en se retournant vers le large. La première est celle qui arrive.
class_name ProfilSerie
extends Control

var hauteurs := PackedFloat32Array()     # en mètres
var echelle := 1.0                       # hauteur (m) qui remplit le dessin

func montrer(h: PackedFloat32Array, maximum: float) -> void:
	hauteurs = h
	echelle = maxf(maximum, 0.3)
	queue_redraw()

func _draw() -> void:
	var police := get_theme_default_font()
	for k in hauteurs.size():
		var ici := k == 0
		var clair := Color("9fe3d2") if ici else Color("6f8fa3")
		var x0 := 34.0 * k
		var haut := 13.0 * hauteurs[k] / echelle
		for x in 30:                      # colonnes d'un pixel : une bosse penchée vers nous
			var q := (x - 17.0) / (9.0 if x < 17 else 5.0)
			var y := roundf(haut * exp(-q * q))
			draw_rect(Rect2(x0 + x, 14.0 - y, 1.0, y + 1.0), Color("1f4a66"))
			draw_rect(Rect2(x0 + x, 14.0 - y, 1.0, 1.0), clair)
		var texte := ("%.1f m" % hauteurs[k]).replace(".", ",")
		draw_string_outline(police, Vector2(x0, 23.0), texte, HORIZONTAL_ALIGNMENT_CENTER, 32.0, 8, 4, Color("251b38"))
		draw_string(police, Vector2(x0, 23.0), texte, HORIZONTAL_ALIGNMENT_CENTER, 32.0, 8, Color.WHITE if ici else Color("d9b8a8"))
