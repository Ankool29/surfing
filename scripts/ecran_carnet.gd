## La page du carnet : records à gauche, objectifs de la région à droite, chacun avec son geste ou sa leçon.
class_name EcranCarnet
extends PanelContainer

signal apprendre(lecon: String)
signal recommencer

const VIF := Color("ffd94a")
const PALE := Color("d9b8a8")
const RECOMMENCER := "Recommencer le circuit"

var carnet: Carnet
var _colonnes: HBoxContainer
var _titre: Label
var _b_recommencer: Button

func _init(c: Carnet) -> void:
	carnet = c
	visible = false
	var cadre := CarteSpot.cadre()
	cadre.set_content_margin_all(9)
	cadre.bg_color.a = 0.95
	add_theme_stylebox_override("panel", cadre)
	set_anchors_and_offsets_preset(PRESET_CENTER)
	grow_horizontal = GROW_DIRECTION_BOTH
	grow_vertical = GROW_DIRECTION_BOTH
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 7)
	add_child(pile)
	_titre = _texte(pile, "", 12, VIF)
	_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_colonnes = HBoxContainer.new()
	_colonnes.add_theme_constant_override("separation", 18)
	pile.add_child(_colonnes)
	var b := Button.new()
	b.text = "Fermer"
	b.custom_minimum_size = Vector2(70, 20)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	b.pressed.connect(hide)
	var bas := HBoxContainer.new()
	bas.alignment = BoxContainer.ALIGNMENT_CENTER
	bas.add_theme_constant_override("separation", 12)
	pile.add_child(bas)
	bas.add_child(b)
	_b_recommencer = Button.new()
	_b_recommencer.custom_minimum_size.y = 20
	_b_recommencer.pressed.connect(func() -> void:
		if _b_recommencer.text == RECOMMENCER:
			_b_recommencer.text = "Effacer objectifs et tournois ? Touche encore"
			return
		hide()
		recommencer.emit())
	bas.add_child(_b_recommencer)

## Petite maison pour revenir à l'accueil (13 × 12 pixels).
static func icone_maison() -> Texture2D:
	return _dessin(["......r......", ".....rrr.....", "....rrrrr....", "...rrrrrrr...", "..rrrrrrrrr..", ".rrrrrrrrrrr.", "...bbbbbbb...", "...bvvbbbb...", "...bvvbaab...", "...bbbbaab...", "...bbbbaab..."], {"r": Color("e8413c"), "b": Color("fff1d6"), "v": Color("2b7480"), "a": Color("a5683f")})

func ouvrir(region: String, nom: String, en_circuit: bool) -> void:
	_b_recommencer.visible = en_circuit
	_b_recommencer.text = RECOMMENCER
	_titre.text = "Mon carnet"
	for e in _colonnes.get_children():
		_colonnes.remove_child(e)
		e.queue_free()
	var g := _colonne(150)
	_texte(g, "Mes records", 10, Color.WHITE)
	for cle: String in Carnet.RECORDS:
		var l := HBoxContainer.new()
		g.add_child(l)
		_texte(l, "%s : %s" % [Carnet.RECORDS[cle][0], carnet.ecrire(cle)], 8, Color.WHITE)
		_texte(l, carnet.d.records[cle].spot if carnet.d.records.has(cle) else "", 7, PALE)
	var d := _colonne(270)
	var faits := carnet.objectifs(region)
	_texte(d, "%s : %d objectifs sur %d" % [nom, faits.count(true), faits.size()], 10, Color.WHITE)
	_texte(d, ("Il en faut %d pour le tournoi, un seul par vague" % carnet.circuit.pour_passer if not carnet.inscrit(region) else "Le tournoi de %s t'attend" % carnet.circuit.regions[region].tournoi) if en_circuit else "Les objectifs se valident seulement dans le circuit", 8, VIF)
	var liste: Array = carnet.circuit.regions[region].objectifs
	for i in liste.size():
		var o: Dictionary = liste[i]
		var rang := HBoxContainer.new()
		rang.add_theme_constant_override("separation", 7)
		d.add_child(rang)
		var coche := TextureRect.new()
		coche.texture = _case(faits[i])
		coche.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		rang.add_child(coche)
		var mots := VBoxContainer.new()
		mots.size_flags_horizontal = SIZE_EXPAND_FILL
		mots.add_theme_constant_override("separation", 0)
		rang.add_child(mots)
		_texte(mots, o.texte, 9, VIF if faits[i] else Color.WHITE)
		if o.has("geste"):
			var l := _texte(mots, o.geste, 7, PALE)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 240
		if o.has("lecon"):
			var b := Button.new()
			b.text = "Apprendre"
			b.custom_minimum_size.y = 20
			b.pressed.connect(func() -> void:
				hide()
				apprendre.emit(o.lecon))
			rang.add_child(b)
	show()

func _colonne(large: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = large
	v.add_theme_constant_override("separation", 3)
	_colonnes.add_child(v)
	return v

func _texte(ou: Node, t: String, corps: int, couleur: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", corps)
	l.add_theme_color_override("font_color", couleur)
	ou.add_child(l)
	return l

## Petite coupe (11 × 10 pixels).
static func icone_coupe() -> Texture2D:
	return _dessin(["..ccccccc..", ".occcccbco.", "o.cccccbc.o", "o.cccccbc.o", ".occcccbco.", "...ccccc...", "....ccc....", ".....c.....", "....ooo....", "...ooooo..."], {"c": VIF, "b": Color("fff1d6"), "o": Color("d08a30")})

static func _case(faite: bool) -> Texture2D:
	return _dessin(["aaaaaaaaaa", "a........a", "a.......ba", "a......bba", "ab....bb.a", "abb..bb..a", "a.bbbb...a", "a..bb....a", "a........a", "aaaaaaaaaa"], {"a": PALE, "b": VIF if faite else Color.TRANSPARENT})

## Petite icône de carnet (12 × 14 pixels).
static func icone() -> Texture2D:
	return _dessin([".aaaaaaaaaa.", "babbbbbbbbba", ".abbbbbbbbba", "babvvvvvvbba", ".abbbbbbbbba", "babvvvvbbbba", ".abbbbbbbbba", "babvvvvvbbba", ".abbbbbbbbba", "babrrbbbbbba", ".abrrbbbbbba", "babbbbbbbbba", ".aaaaaaaaaa."], {"a": Color("e2bf86"), "b": Color("fff1d6"), "v": Color("2b7480"), "r": Color("e8413c")})

static func _dessin(lignes: Array, tons: Dictionary) -> Texture2D:
	var img := Image.create(lignes[0].length(), lignes.size(), false, Image.FORMAT_RGBA8)
	for y in lignes.size():
		for x in lignes[y].length():
			if tons.has(lignes[y][x]):
				img.set_pixel(x, y, tons[lignes[y][x]])
	return ImageTexture.create_from_image(img)
