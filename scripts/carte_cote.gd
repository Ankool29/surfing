## Carte d'une région : la météo et la marée du jour, les vrais spots, et le bouton pour y aller.
## Images : tools/generer_carte.py ; places des spots et des noms : fiche de la région.
class_name CarteCote
extends Control

signal choisi(i: int)
signal aller
signal voyager(region: String)

const TAILLE := Vector2(520, 240)     # pixels de la carte
const NIVEAUX := ["Débutant", "Facile", "Moyen", "Difficile", "Expert"]
const CADENCE := 1.0 / 12.0           # la mer de la carte n'a pas besoin de plus
const CLAIR := Color("fff1d6")
const VIF := Color("ffb060")
const NOIR := Color("251b38")
const EAU := Color("78dceb")

var jour: Journee
var carnet: Carnet
var i_spot := -1
var fond := false                    # derrière l'accueil : la carte seule, sans noms
var _coupe := EcranCarnet.icone_coupe()
var en_circuit := false              # planisphère : régions numérotées, et fermées tant qu'on ne les a pas gagnées
var monde := false                    # planisphère : on choisit une région au lieu d'un spot
var regions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/regions.json"))
var _temps := 0.0
var _vue: SubViewport
var _mer: ShaderMaterial
var _pixel: ShaderMaterial
var _meteo: Control
var _fiche: PanelContainer
var _nom: Label
var _detail: Label
var _b_aller: Button
var _aide: Label
var _source: Label
var _connu := false                  # la difficulté du jour est écrite sur la fiche

func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_mer = ShaderMaterial.new()
	_mer.shader = load("res://shaders/carte.gdshader")
	_mer.set_shader_parameter("bruit", load("res://art/carte/bruit.png"))
	_vue = SubViewport.new()
	_vue.size = Vector2i(TAILLE)
	_vue.disable_3d = true
	_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vue)
	var fond := ColorRect.new()
	fond.size = TAILLE
	fond.material = _mer
	_vue.add_child(fond)
	_pixel = VueVague.materiau_pixel(_vue.size)
	var ecran := TextureRect.new()
	ecran.set_anchors_preset(PRESET_FULL_RECT)
	ecran.texture = _vue.get_texture()
	ecran.texture_filter = TEXTURE_FILTER_NEAREST
	ecran.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ecran.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ecran.material = _pixel
	ecran.mouse_filter = MOUSE_FILTER_IGNORE
	ecran.show_behind_parent = true
	add_child(ecran)
	_meteo = Control.new()
	_meteo.position = Vector2(8, 8)
	_meteo.size = Vector2(134, 78)
	_meteo.mouse_filter = MOUSE_FILTER_IGNORE
	_meteo.draw.connect(_dessiner_meteo)
	add_child(_meteo)
	_fiche = PanelContainer.new()
	var cadre := CarteSpot.cadre()
	cadre.set_content_margin_all(7)
	_fiche.add_theme_stylebox_override("panel", cadre)
	_fiche.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_fiche.grow_vertical = GROW_DIRECTION_BEGIN
	_fiche.offset_left = 8
	_fiche.offset_bottom = -8
	add_child(_fiche)
	var pile := VBoxContainer.new()
	pile.custom_minimum_size.x = 120
	_fiche.add_child(pile)
	_nom = Label.new()
	_nom.add_theme_font_size_override("font_size", 12)
	_nom.add_theme_color_override("font_color", VIF)
	pile.add_child(_nom)
	_detail = Label.new()
	pile.add_child(_detail)
	_b_aller = Button.new()
	_b_aller.custom_minimum_size.y = 24
	for etat: String in ["normal", "hover", "pressed", "disabled"]:
		var f := CarteSpot.cadre()
		f.bg_color = VIF if etat != "disabled" else Color("a08a78")
		_b_aller.add_theme_stylebox_override(etat, f)
		_b_aller.add_theme_color_override("font_%scolor" % ("" if etat == "normal" else etat + "_"), NOIR)
	_b_aller.pressed.connect(func() -> void:
		if monde:
			voyager.emit(_noms()[i_spot])
		else:
			aller.emit())
	pile.add_child(_b_aller)
	_aide = Label.new()
	_aide.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_aide.grow_horizontal = GROW_DIRECTION_BOTH
	_aide.offset_top = 6
	_contour(_aide)
	add_child(_aide)
	_source = Label.new()
	var source := _source
	source.add_theme_font_size_override("font_size", 6)
	source.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	source.grow_horizontal = GROW_DIRECTION_BEGIN
	source.grow_vertical = GROW_DIRECTION_BEGIN
	_contour(source)
	add_child(source)
	source.offset_left = -6
	source.offset_right = -6
	source.offset_top = -3
	source.offset_bottom = -3

func _contour(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", NOIR)
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = MOUSE_FILTER_IGNORE

## Nouvelle journée. L'ambiance du jour est déjà appliquée ; la carte y ajoute ses verts et sa lande.
func regler(j: Journee) -> void:
	jour = j
	_mer.set_shader_parameter("cote", load("res://art/carte/%s.png" % j.region))
	var bretagne := j.region == "finistere"
	_mer.set_shader_parameter("lande", float(bretagne))
	_mer.set_shader_parameter("ombre_est", float(bretagne))
	_mer.set_shader_parameter("direction2", deg_to_rad(j.houles[1].z) if j.houles.size() > 1 else 0.0)
	_mer.set_shader_parameter("creux2", clampf(0.35 + 0.35 * j.houles[1].x, 0.5, 1.4) if j.houles.size() > 1 else 0.0)
	_source.text = "Fonds : Litto3D, Shom-IGN    Marées : Shom    Relief : IGN" if bretagne else j.cote.fc.source
	monde = false
	_aide.text = "Touche le nom d'un spot"
	_meteo.visible = true
	_meteo.size.y = 78.0 + 24.0 * (j.houles.size() - 1)
	_mer.set_shader_parameter("direction", deg_to_rad(j.cote.direction))
	_mer.set_shader_parameter("creux", clampf(0.35 + 0.35 * j.houle.x, 0.5, 1.4))
	var p := Ambiance.palette()
	var clair := Ambiance.couleur("roche_jour")
	var ombre := Ambiance.couleur("roche_ombre")
	for t: Array in [[clair * Color(0.80, 1.06, 0.62), [1.15, 1.0, 0.85, 0.7]], [ombre * Color(0.95, 1.25, 1.05), [1.4, 1.1, 0.9]], [clair * Color(1.05, 0.82, 0.72), [1.0, 0.8]]]:
		for f: float in t[1]:
			p.append(Vector3(t[0].r, t[0].g, t[0].b) * f)
	_pixel.set_shader_parameter("palette", p)
	_pixel.set_shader_parameter("n_palette", p.size())
	montrer(-1)
	_meteo.queue_redraw()

## Le planisphère, avec les régions où aller surfer.
func montrer_monde() -> void:
	monde = true
	_mer.set_shader_parameter("cote", load("res://art/carte/monde.png"))
	_mer.set_shader_parameter("lande", 0.35)
	_mer.set_shader_parameter("ombre_est", 0.0)
	_mer.set_shader_parameter("direction", 0.25)
	_mer.set_shader_parameter("creux", 0.6)
	_mer.set_shader_parameter("creux2", 0.0)
	_meteo.visible = false
	_aide.text = "Ton tour du monde" if en_circuit else "Où veux-tu surfer ?"
	_source.text = "Relief : Terrain Tiles"
	montrer(-1)

## Ce qui est écrit sur la carte : les spots de la région, ou les régions du monde.
func _points() -> Array:
	return _noms().map(func(r: String) -> Dictionary: return regions[r]) if monde else jour.cote.fc.spots.values()

func _noms() -> Array:
	return carnet.ordre() if en_circuit else regions.keys()

func _fermee(i: int) -> bool:
	return monde and en_circuit and i >= 0 and not carnet.ouverte(_noms()[i])

func montrer(i: int) -> void:
	i_spot = i
	_fiche.visible = i >= 0
	_aide.visible = i < 0
	if i >= 0:
		var f: Dictionary = _points()[i]
		_nom.text = f.nom
		if monde and en_circuit:
			_decrire_etape()
		elif monde:
			_detail.text = "%d spots, de %s à %s" % [f.spots, NIVEAUX[int(f.niveaux[0]) - 1], NIVEAUX[int(f.niveaux[1]) - 1]]
		else:
			_decrire()
	attendre(false)
	queue_redraw()

## Une région du circuit : ce qu'il reste à y faire, ou comment l'ouvrir.
func _decrire_etape() -> void:
	var region: String = _noms()[i_spot]
	var c: Dictionary = carnet.circuit.regions[region]
	_detail.text = "Étape %d sur %d, niveau %s" % [i_spot + 1, _noms().size(), NIVEAUX[int(c.niveau) - 1].to_lower()]
	if _fermee(i_spot):
		_detail.text += "\nPour l'ouvrir : finis dans les deux\npremiers du tournoi de %s" % carnet.circuit.regions[_noms()[i_spot - 1]].tournoi
	else:
		var faits := carnet.objectifs(region)
		_detail.text += "\nObjectifs réussis : %d sur %d\nTournoi : %s" % [faits.count(true), faits.size(), c.tournoi]
		if carnet.d.tournois.has(region):
			_detail.text += "\n" + ("Coupe gagnée" if carnet.coupe(region) else "Meilleure place : %de" % carnet.d.tournois[region].rang)
		elif carnet.inscrit(region):
			_detail.text += "\nTu peux t'inscrire"
		else:
			_detail.text += "\n(il en faut %d pour s'inscrire)" % carnet.circuit.pour_passer

## Difficulté habituelle du spot ; celle du jour s'ajoute dès que ses vagues sont calculées.
func _decrire() -> void:
	var f: Dictionary = _points()[i_spot]
	_connu = jour.pret(i_spot)
	_detail.text = "%s\n%s\n%s\nRegarde vers %s" % ["Aujourd'hui : " + NIVEAUX[jour.notes[i_spot].niveau - 1] if _connu else "Aujourd'hui : …", "D'habitude : " + NIVEAUX[int(jour.cote.caracteres[jour.cles[i_spot]].niveau) - 1], f.fond, Cote.provenance(f.orientation)]
	var mieux: Dictionary = carnet.d.spots.get(jour.cles[i_spot], {}) if carnet else {}
	if not mieux.is_empty():
		_detail.text += "\nTa meilleure vague : %d points\n(%s)" % [mieux.score, mieux.conditions]

## Le spot demandé se calcule encore : on patiente sur la carte.
func attendre(oui: bool) -> void:
	_b_aller.disabled = oui or _fermee(i_spot)
	_b_aller.text = "Fermée" if _fermee(i_spot) else "En route…" if oui else ("Partir" if monde else "Y aller")

func avancer(delta: float) -> void:
	var avant := int(_temps / CADENCE)
	_temps += delta
	if i_spot >= 0 and not monde and not _connu:
		_decrire()
	if int(_temps / CADENCE) != avant:
		_mer.set_shader_parameter("temps", _temps)
		_vue.render_target_update_mode = SubViewport.UPDATE_ONCE

## D'un pixel de la carte à l'écran (la carte couvre tout, quel que soit le format).
func _place(p: Array) -> Vector2:
	var e := maxf(size.x / TAILLE.x, size.y / TAILLE.y)
	return (size - TAILLE * e) * 0.5 + (Vector2(p[0], p[1]) + Vector2(0.5, 0.5)) * e

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var mieux := -1
	var pres := 14.0                     # unités d'écran autour du nom ou du point
	for i in _points().size():
		var z := _zone(i)
		var d: float = minf(e.position.distance_to(e.position.clamp(z.position, z.end)), e.position.distance_to(_place(_points()[i].carte)))
		if d < pres:
			pres = d
			mieux = i
	if mieux >= 0:
		montrer(mieux)
		if not monde:
			choisi.emit(mieux)

## Rectangle du nom d'un spot, pastille comprise.
func _zone(i: int) -> Rect2:
	var f: Dictionary = _points()[i]
	var l := get_theme_default_font().get_string_size(f.nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var p := _place(f.etiquette)
	if f.etiquette[0] > f.carte[0]:       # le nom s'écrit du côté opposé au point
		return Rect2(p.x - 4.0, p.y - 6.0, l + 11.0, 12.0)
	return Rect2(p.x - l - 7.0, p.y - 6.0, l + 11.0, 12.0)

func _draw() -> void:
	if jour == null or fond:
		return
	var police := get_theme_default_font()
	if monde and en_circuit:
		_tracer_route()
	for passe in 2:                      # le spot choisi par-dessus les autres
		for i in _points().size():
			if (i == i_spot) != (passe == 1):
				continue
			var f: Dictionary = _points()[i]
			var ton := VIF if i == i_spot else (Color("8f8799") if _fermee(i) else CLAIR)
			var a := _place(f.etiquette)
			var b := _place(f.carte)
			draw_line(a, b, NOIR, 3.0)
			draw_line(a, b, ton, 1.0)
			draw_rect(Rect2(b - Vector2(2.5, 2.5), Vector2(5, 5)), NOIR)
			draw_rect(Rect2(b - Vector2(1.5, 1.5), Vector2(3, 3)), ton)
			if monde and en_circuit:
				draw_circle(a, 6.0, NOIR)
				draw_circle(a, 5.0, ton)
				if carnet.coupe(_noms()[i]):
					draw_texture(_coupe, a + Vector2(-5.5, -17.0))
				if _fermee(i):               # un cadenas
					draw_rect(Rect2(a + Vector2(-2.5, -0.5), Vector2(5, 3.5)), NOIR)
					draw_arc(a + Vector2(0, -0.5), 1.7, PI, TAU, 8, NOIR, 1.0)
				else:
					draw_string(police, a + Vector2(-5, 3), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 10, 8, NOIR)
			else:
				draw_circle(a, 4.0, NOIR)
				draw_circle(a, 3.0, ton)
			var o := Vector2(a.x + 7.0 if f.etiquette[0] > f.carte[0] else _zone(i).position.x, a.y + 3.5)
			draw_string_outline(police, o, f.nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, NOIR)
			draw_string(police, o, f.nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ton)

## La route déjà ouverte, en pointillés, jusqu'à la prochaine étape.
func _tracer_route() -> void:
	var p := _points()
	for i in p.size() - 1:
		if _fermee(i):
			return
		draw_dashed_line(_place(p[i].carte), _place(p[i + 1].carte), VIF if not _fermee(i + 1) else CLAIR, 1.5, 4.0 if not _fermee(i + 1) else 2.0)

func _dessiner_meteo() -> void:
	if jour == null:
		return
	_meteo.draw_style_box(CarteSpot.cadre(), Rect2(Vector2.ZERO, _meteo.size))
	var kmh := roundi(jour.vent.force * 3.6)
	var y := 6.0
	for h in jour.houles:
		_ligne_meteo(y, ("Houle %.1f m, %d s" % [h.x, roundi(h.y)]).replace(".", ","), _de(h.z))
		_fleche(Vector2(18, y + 10), h.z, EAU)
		y += 24.0
	_ligne_meteo(y, "Vent %d km/h" % kmh if kmh >= 2 else "Pas de vent", _de(jour.vent.direction) if kmh >= 2 else "")
	if kmh >= 2:
		_fleche(Vector2(18, y + 10), jour.vent.direction, CLAIR)
	y += 24.0
	# Aux tropiques, la mer ne monte que de quelques dizaines de centimètres : pas de coefficient.
	var haut: float = 2.0 * jour.cote.coefficient / 100.0 * jour.cote.fc.spots[jour.cles[0]].demi_marnage
	_ligne_meteo(y, "Marée " + jour.cote.nom_maree, "coefficient %d" % jour.cote.coefficient if jour.region in ["finistere", "aquitaine"] else "%d cm entre basse et haute" % roundi(haut * 100.0))
	# Une onde de marée, et un point à l'heure du jour.
	var milieu := y + 10.0
	var onde := PackedVector2Array()
	for k in 21:
		onde.append(Vector2(8 + k, milieu + 6.0 * cos(k / 20.0 * TAU)))      # basse aux deux bouts, haute au milieu
	_meteo.draw_polyline(onde, EAU, 1.0)
	var q := acos(-clampf(jour.cote.maree, -1.0, 1.0)) / TAU
	if jour.cote.nom_maree == "descendante":
		q = 1.0 - q
	_meteo.draw_rect(Rect2(Vector2(8 + 20.0 * q, milieu + 6.0 * cos(q * TAU)) - Vector2(2, 2), Vector2(4, 4)), VIF)

func _ligne_meteo(y: float, haut: String, bas: String) -> void:
	var police := get_theme_default_font()
	_meteo.draw_string(police, Vector2(36, y + 9), haut, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, CLAIR)
	_meteo.draw_string(police, Vector2(36, y + 18), bas, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("c8bec8"))

func _de(angle: float) -> String:
	return ("de " + Cote.provenance(angle)).replace("de le ", "du ")

## Flèche qui pointe où va ce qui vient de `angle` (degrés au nord de l'ouest).
func _fleche(centre: Vector2, angle: float, ton: Color) -> void:
	var u := Vector2.from_angle(deg_to_rad(angle))
	var bout := centre + u * 10.0
	_meteo.draw_line(centre - u * 10.0, bout, ton, 2.0)
	for s: float in [-0.65, 0.65]:
		_meteo.draw_line(bout, bout - u.rotated(s) * 7.0, ton, 2.0)
