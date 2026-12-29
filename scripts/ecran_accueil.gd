## L'écran d'ouverture, posé sur le planisphère : trois façons de jouer, chacune dit ce qu'elle est.
class_name EcranAccueil
extends Control

signal choisi(mode: String)

var carnet: Carnet
var _ou: Label

func _init(c: Carnet) -> void:
	carnet = c
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	var voile := ColorRect.new()
	voile.color = Color(0.08, 0.05, 0.16, 0.45)
	voile.set_anchors_preset(PRESET_FULL_RECT)
	voile.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(voile)
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 9)
	pile.set_anchors_and_offsets_preset(PRESET_CENTER)
	pile.grow_horizontal = GROW_DIRECTION_BOTH
	pile.grow_vertical = GROW_DIRECTION_BOTH
	add_child(pile)
	var titre := Label.new()
	titre.text = "SURFING"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 34)
	titre.add_theme_color_override("font_color", CarteCote.CLAIR)
	titre.add_theme_color_override("font_outline_color", CarteCote.NOIR)
	titre.add_theme_constant_override("outline_size", 9)
	pile.add_child(titre)
	_ou = _choix(pile, "circuit", "Circuit", CarteCote.VIF, 15)
	_choix(pile, "libre", "Surf libre", CarteCote.CLAIR, 13).text = "Toutes les régions ouvertes, seuls les records comptent"
	_choix(pile, "vague", "Fabriquer une vague", CarteCote.CLAIR, 11).text = "Règle la tempête, le vent et le fond"

## Un grand bouton de deux lignes. Rend la seconde.
func _choix(ou: Node, mode: String, nom: String, ton: Color, corps: int) -> Label:
	var b := Button.new()
	b.custom_minimum_size = Vector2(230, corps * 2.0 + 14.0)
	for etat: String in ["normal", "hover", "pressed"]:
		var f := CarteSpot.cadre()
		f.bg_color = Color(0.08, 0.06, 0.14, 0.92) if etat != "pressed" else Color("4a3558")
		f.border_color = ton
		f.set_border_width_all(1)
		b.add_theme_stylebox_override(etat, f)
	b.pressed.connect(func() -> void: choisi.emit(mode))
	ou.add_child(b)
	var lignes := VBoxContainer.new()
	lignes.set_anchors_preset(PRESET_FULL_RECT)
	lignes.alignment = BoxContainer.ALIGNMENT_CENTER
	lignes.add_theme_constant_override("separation", -1)
	lignes.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(lignes)
	var l: Label
	for q: Array in [[nom, corps, ton], ["", 8, Color("d9b8a8")]]:
		l = Label.new()
		l.text = q[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", q[1])
		l.add_theme_color_override("font_color", q[2])
		l.mouse_filter = MOUSE_FILTER_IGNORE
		lignes.add_child(l)
	return l

func actualiser(regions: Dictionary) -> void:
	var ouvertes := carnet.ordre().filter(carnet.ouverte)
	_ou.text = "Le tour du monde, étape %d sur %d : %s" % [ouvertes.size(), carnet.ordre().size(), regions[ouvertes[-1]].nom]
