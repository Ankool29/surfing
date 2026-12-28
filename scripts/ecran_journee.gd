## La journée : choisir un spot sur la carte, l'observer depuis la plage, surfer trois vagues, verdict.
class_name EcranJournee
extends Control

signal surfer(spot: SpotSim, i_ride: int)
signal libre
signal apprendre(lecon: String)
signal retour_plage

enum { CARTE, PLAGE, SURF, VERDICT, LIBRE, ECOLE, ACCUEIL }

const SEUIL := 4.0           # unités d'écran avant que le pouce fasse avancer

var _pied := -1              # doigt qui fait marcher (moitié gauche)
var _tete := -1              # doigt qui tourne la tête (moitié droite)
var _origine := Vector2.ZERO
var _b_jumelles: Button
var _b_carte: Button
var _b_region: Button
var _b_ecole: Button
var _b_carnet: Button
var carnet := Carnet.new()
var _page: EcranCarnet
var _nouveau: Label          # objectif réussi ou record battu, pendant quelques secondes
var _t_nouveau := 0.0
var _annonces: PackedStringArray = []
var _faits: PackedStringArray = []      # tout ce qui a été réussi pendant la session, pour le verdict
var region := "finistere"
var _repere: Control
var carte: CarteCote
var _depart := false              # « Y aller » touché, spot pas encore calculé
var etat := ACCUEIL
var _accueil: EcranAccueil
var jour: Journee
var vue: VuePlage
var i_spot := 0
var i_choisi := -1
var n_vague := 0                 # vagues surfées
var passees := 0                 # vagues arrivées jusqu'au pic
var _rang := 0                   # place de la première dans la série du jour
var _sens := 1
var _profil: ProfilSerie
var meilleur := 0
var _detail := ""               # d'où viennent les points de la meilleure vague
var _tache := -1
var _montre := -1                # spot affiché par la vue
var _aide := 6.0
var _ecran: TextureRect
var _meteo: Label
var _titre: Label
var _conseil: Label
var _bas: HBoxContainer
var _b_gauche: Button
var _b_droite: Button
var _b_accueil: Button
var _b_plage: Button
var _points: Label
var _panneau: PanelContainer
var _liste: VBoxContainer

func _init(taille: Vector2) -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	vue = VuePlage.new(taille)
	add_child(vue)
	_ecran = TextureRect.new()
	_ecran.set_anchors_preset(PRESET_FULL_RECT)
	_ecran.texture = vue.get_texture()
	_ecran.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ecran.mouse_filter = MOUSE_FILTER_IGNORE
	_ecran.material = VueVague.materiau_pixel(vue.size)
	add_child(_ecran)
	carte = CarteCote.new()
	carte.carnet = carnet
	carte.choisi.connect(func(i: int) -> void:
		_depart = false
		jour.urgent = i)
	carte.aller.connect(func() -> void:
		_depart = true
		carte.attendre(true))
	add_child(carte)
	_repere = Control.new()
	_repere.mouse_filter = MOUSE_FILTER_IGNORE
	_repere.draw.connect(_dessiner_repere)
	add_child(_repere)
	_meteo = _texte(Vector2(4, 2), 8)
	_titre = _texte(Vector2(0, 16), 14)
	_titre.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_titre.offset_top = 14
	_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_conseil = _texte(Vector2.ZERO, 8)
	_conseil.text = "Pouce gauche pour marcher, pouce droit pour tourner la tête\nÀ droite : les jumelles, et la carte pour changer de spot"
	_conseil.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_conseil.offset_top = 34
	_conseil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_points = _texte(Vector2.ZERO, 10)
	_points.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_points.offset_top = 3
	_points.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_profil = ProfilSerie.new()
	_profil.position = Vector2(taille.x * 0.5 - 49.0, 17)
	_profil.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_profil)
	_bas = HBoxContainer.new()
	_bas.add_theme_constant_override("separation", 6)
	_bas.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	_bas.grow_horizontal = GROW_DIRECTION_BOTH
	_bas.grow_vertical = GROW_DIRECTION_BEGIN
	_bas.offset_bottom = -6
	add_child(_bas)
	_b_gauche = _bouton(_bas, "Surfer la gauche")
	_b_gauche.pressed.connect(func() -> void: _partir(-1))
	_b_droite = _bouton(_bas, "Surfer la droite")
	_b_droite.pressed.connect(func() -> void: _partir(1))
	_b_accueil = _bouton(self, "Accueil", EcranCarnet.icone_maison())
	_b_accueil.position = Vector2(taille.x - 72, 2)
	_b_accueil.pressed.connect(accueillir)
	_b_ecole = _bouton(self, "Apprendre")
	_b_ecole.pressed.connect(func() -> void:
		_depart = false
		carte.attendre(false)
		_apprendre(""))
	_b_carnet = _bouton(self, "Carnet", EcranCarnet.icone())
	_b_carnet.position = Vector2(taille.x - 72, 28)
	_b_carnet.pressed.connect(func() -> void: _page.ouvrir(region, carte.regions[region].nom))
	_b_jumelles = _bouton(self, "", icone_jumelles())
	_b_jumelles.position = Vector2(taille.x - 28, 30)
	_b_jumelles.gui_input.connect(func(e: InputEvent) -> void:      # au doigt : marche aussi pendant que l'autre pouce fait avancer
		if e is InputEventScreenTouch and e.pressed:
			vue.jumelles = not vue.jumelles)
	_b_carte = _bouton(self, "", CarteSpot.icone())
	_b_carte.position = Vector2(taille.x - 28, 56)
	_b_carte.pressed.connect(func() -> void:
		carte.montrer(i_spot)
		_passer(CARTE))
	_b_region = _bouton(self, "")
	_b_region.position = Vector2(taille.x - 184, 2)
	_b_region.pressed.connect(func() -> void:
		_depart = false
		if carte.monde:
			carte.regler(jour)
		else:
			carte.montrer_monde()
		_nommer_region())
	carte.voyager.connect(func(ou: String) -> void:
		if ou == region:
			carte.regler(jour)
			_nommer_region()
			return
		region = ou
		carnet.d.region = ou
		carnet.sauver()
		nouvelle_journee())
	_b_plage = _bouton(self, "Plage", icone())
	_b_plage.position = Vector2(taille.x - 54, 2)
	_b_plage.pressed.connect(revenir)
	_nouveau = _texte(Vector2.ZERO, 12)
	_nouveau.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_nouveau.offset_top = 112
	_nouveau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nouveau.add_theme_color_override("font_color", Color("ffd94a"))
	_accueil = EcranAccueil.new(carnet)
	_accueil.choisi.connect(_jouer)
	add_child(_accueil)
	_page = EcranCarnet.new(carnet)
	add_child(_page)
	_page.apprendre.connect(_apprendre)
	_panneau = PanelContainer.new()
	_panneau.add_theme_stylebox_override("panel", CarteSpot.cadre())
	_panneau.set_anchors_and_offsets_preset(PRESET_CENTER)
	_panneau.grow_horizontal = GROW_DIRECTION_BOTH
	_panneau.grow_vertical = GROW_DIRECTION_BOTH
	add_child(_panneau)
	_liste = VBoxContainer.new()
	_liste.add_theme_constant_override("separation", 3)
	_panneau.add_child(_liste)

func _ready() -> void:
	region = carnet.d.get("region", "finistere")
	nouvelle_journee()
	accueillir()

## L'écran d'ouverture : circuit, surf libre, ou fabriquer sa vague.
func accueillir() -> void:
	_depart = false
	carte.en_circuit = false
	carte.montrer_monde()
	_accueil.actualiser(carte.regions)
	_passer(ACCUEIL)

func _jouer(mode: String) -> void:
	if mode == "vague":
		_passer(LIBRE)
		libre.emit()
		return
	carte.en_circuit = mode == "circuit"
	if carte.en_circuit and not carnet.ouverte(region):      # dernière région visitée en surf libre
		region = carnet.ordre().filter(carnet.ouverte)[-1]
		nouvelle_journee()
		return
	carte.regler(jour)
	_nommer_region()
	_passer(CARTE)

func _compter_objectifs() -> void:
	_b_carnet.text = "Carnet %d/3" % carnet.objectifs(region).count(true) if carte.en_circuit else "Carnet"

func _texte(p: Vector2, corps: int) -> Label:
	var l := Label.new()
	l.position = p
	l.add_theme_font_size_override("font_size", corps)
	l.add_theme_color_override("font_outline_color", Color("251b38"))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func _bouton(parent: Node, texte: String, image: Texture2D = null) -> Button:
	var b := Button.new()
	b.text = texte
	b.icon = image
	parent.add_child(b)
	return b

func nouvelle_journee() -> void:
	if jour != null:
		jour.arret = true
	_attendre()
	for _i in 4:                              # pas deux fois de suite le même ciel, si possible
		jour = Journee.new(region)
		jour.tirer(randi())
		if jour.ambiance != Ambiance.actuelle:
			break
	_tache = WorkerThreadPool.add_task(jour.calculer)
	Ambiance.decor = randi() % 4
	Ambiance.pays = Ambiance.PAYS.find(jour.cote.fc.get("decor", "bretagne"))
	Ambiance.appliquer(jour.ambiance)
	carte.regler(jour)
	_nommer_region()
	_depart = false
	i_choisi = -1
	meilleur = 0
	_montre = -1
	_aide = 6.0
	_passer(CARTE)

func _nommer_region() -> void:
	_b_region.text = "‹ %s" % carte.regions[region].nom if carte.monde else "Voyager"

func _attendre() -> void:
	if _tache >= 0:
		WorkerThreadPool.wait_for_task_completion(_tache)
		_tache = -1

func _exit_tree() -> void:
	jour.arret = true
	_attendre()

func _passer(e: int) -> void:
	etat = e
	_lacher()
	visible = e != LIBRE and e != ECOLE
	carte.visible = e == CARTE or e == ACCUEIL
	carte.mouse_filter = MOUSE_FILTER_STOP if e == CARTE else MOUSE_FILTER_IGNORE
	carte.fond = e == ACCUEIL
	carte._aide.modulate.a = float(e == CARTE)
	carte.queue_redraw()
	if e == CARTE:
		_compter_objectifs()
	mouse_filter = MOUSE_FILTER_STOP if e == PLAGE or e == VERDICT else MOUSE_FILTER_IGNORE
	var plage := e == PLAGE or e == VERDICT
	_ecran.visible = plage
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS if plage else SubViewport.UPDATE_DISABLED
	_meteo.visible = e == PLAGE
	_titre.visible = e == PLAGE
	_bas.visible = e == PLAGE
	_b_accueil.visible = e == CARTE or e == PLAGE
	_b_ecole.visible = _b_accueil.visible
	_accueil.visible = e == ACCUEIL
	_b_ecole.position = Vector2(160.0 if e == CARTE else size.x - 152.0, 2)
	_b_jumelles.visible = e == PLAGE
	_b_carte.visible = e == PLAGE
	_b_region.visible = e == CARTE
	_b_carnet.visible = e == CARTE
	_page.hide()
	_nouveau.visible = e == SURF
	_b_plage.visible = e == SURF
	_points.visible = e == SURF
	_profil.visible = e == SURF
	_conseil.visible = false
	_panneau.visible = e == VERDICT

## Retour sur le sable, depuis une vague ou depuis le mode libre ; à la carte si aucune plage n'a été visitée.
func revenir() -> void:
	if etat == LIBRE:
		accueillir()
		retour_plage.emit()
		return
	_t_nouveau = 0.0
	_passer(PLAGE if _montre >= 0 else CARTE)
	retour_plage.emit()

func _partir(sens: int) -> void:
	jour.niveau = jour.notes[i_spot].niveau
	var s := jour.spots[i_spot]
	var i := 0
	for k in s.rides.size():
		if s.rides[k].sens == sens:
			i = k
	if i_choisi != i_spot:
		meilleur = 0
	i_choisi = i_spot
	n_vague = 0
	_faits.clear()
	passees = 0
	_sens = s.rides[i].sens if s.rides.size() > 0 else 1
	_rang = jour.premiere(vue.prochaine(s.rides[i].debut) if s.rides.size() > 0 else 0)
	_passer(SURF)
	_ecrire_points()
	surfer.emit(s, i)

func _apprendre(lecon: String) -> void:
	_passer(ECOLE)
	apprendre.emit(lecon)

func _ecrire_points() -> void:
	_points.text = "Vague %d sur %d   surfées %d sur %d   meilleur score %d" % [passees + 1, jour.fj.passages, n_vague, jour.fj.vagues, meilleur]
	var h := PackedFloat32Array()
	for p in range(passees, mini(passees + 3, int(jour.fj.passages))):
		h.append(vague(p).H)
	_profil.montrer(h, vague(-1, jour.fj.series.taille[1]).H)

## La p-ième vague de la session (par défaut, celle qui arrive).
func vague(p := passees, facteur := 0.0) -> Dictionary:
	return jour.vague(i_choisi, _sens, facteur if facteur > 0.0 else jour.serie[posmod(_rang + p, Series.N)])

## Appelé quand une vague est finie. Une vague laissée ne compte pas ; dès qu'on se lève, elle compte.
func compter(s: Surfeur) -> void:
	if etat != SURF:
		return
	passees += 1
	if s.t_ride > 0.0:
		n_vague += 1
		_noter(s)
		if jour.score(s) > meilleur:
			meilleur = jour.score(s)
			_detail = jour.detail(s)
	if n_vague >= jour.fj.vagues or passees >= jour.fj.passages:
		_verdict()
	else:
		_ecrire_points()

## La vague entre dans le carnet, enregistré aussitôt.
func _noter(s: Surfeur) -> void:
	var spot := jour.spots[i_choisi]
	var avant := carnet.ordre().filter(carnet.ouverte).size()
	_annonces = carnet.vague(s, jour.score(s), {"region": region, "spot": jour.cles[i_choisi], "nom": jour.noms[i_choisi], "niveau": jour.niveau,
		"conditions": ("%.1f m, %d s, vent %d km/h, marée %s" % [s.vague.H, roundi(jour.houle.y), roundi(spot.vent.force * 3.6), jour.cote.nom_maree]).replace(".", ",")})
	var apres := carnet.ordre().filter(carnet.ouverte)
	if apres.size() > avant:
		_annonces.insert(0, "Nouvelle région du circuit : %s !" % carte.regions[apres[-1]].nom)
	_faits.append_array(_annonces)
	_nouveau.text = "\n".join(_annonces.slice(0, 3))
	_t_nouveau = 5.0

func _process(delta: float) -> void:
	_t_nouveau -= delta
	_nouveau.modulate.a = clampf(_t_nouveau, 0.0, 1.0)

func _verdict() -> void:
	_attendre()
	for e in _liste.get_children():
		e.queue_free()
	var c := jour.classement()
	var titre := "Bien vu, tu as trouvé le meilleur spot du jour !" if c[0] == i_choisi else "Le meilleur spot du jour était : %s" % jour.noms[c[0]]
	_ligne(titre, 11, Color("ffd94a"))
	for k in c.size():
		var i := c[k]
		_ligne("%d.  %s%s : %d sur 100, %s" % [k + 1, jour.noms[i], " (ton choix)" if i == i_choisi else "", roundi(jour.notes[i].note), jour.notes[i].raison], 8, Color.WHITE if i == i_choisi else Color("d9b8a8"))
	_ligne("Ta meilleure vague : %d points" % meilleur, 11, Color.WHITE)
	if meilleur > 0:
		_ligne(_detail, 8, Color("d9b8a8"))
	for x in _faits.slice(0, 4):
		_ligne(x, 9, Color("ffd94a"))
	var b := HBoxContainer.new()
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_theme_constant_override("separation", 6)
	_liste.add_child(b)
	_bouton(b, "Nouvelle journée").pressed.connect(nouvelle_journee)
	_bouton(b, "Retourner à la plage").pressed.connect(revenir)
	_passer(VERDICT)
	retour_plage.emit()

func _ligne(t: String, corps: int, couleur: Color) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", corps)
	l.add_theme_color_override("font_color", couleur)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if corps > 8 else HORIZONTAL_ALIGNMENT_LEFT
	_liste.add_child(l)

func avancer(delta: float) -> void:
	if _tache >= 0 and WorkerThreadPool.is_task_completed(_tache):
		_attendre()
	if etat == ACCUEIL:
		carte.avancer(delta)
		return
	if etat == CARTE:
		carte.avancer(delta)
		if _depart and jour.pret(carte.i_spot):
			_arriver(carte.i_spot)
		return
	_meteo.text = ("Houle au large : %.1f m, %d s\nVent : %d km/h\n%d images/s" % [jour.houle.x, roundi(jour.houle.y), roundi(jour.vent.force * 3.6), Engine.get_frames_per_second()]).replace(".", ",")
	_meteo.text += "\nMarée %s" % jour.cote.nom_maree + (", coefficient %d" % jour.cote.coefficient if region in ["finistere", "aquitaine"] else "") + "\n" + String(jour.cote.fc.get("source", "Fonds : Shom, IGN")).get_slice("    ", 0)
	_aide -= delta
	_conseil.visible = etat == PLAGE and _aide > 0.0
	_b_jumelles.modulate = Color("ffb060") if vue.jumelles else Color.WHITE
	vue.avancer(delta)

## On arrive sur le sable du spot choisi.
func _arriver(i: int) -> void:
	_depart = false
	carte.attendre(false)
	i_spot = i
	if _montre != i:
		_montre = i
		var fiche: Dictionary = jour.cote.fc.spots[jour.cles[i]]      # un spot peut avoir son propre décor
		Ambiance.pays = Ambiance.PAYS.find(fiche.get("decor", jour.cote.fc.get("decor", "bretagne")))
		Ambiance.appliquer(jour.ambiance)
		vue.regler(jour.spots[i], jour.champs[i], jour.orientations[i], jour.serie)
	var sens := jour.spots[i].rides.map(func(r: Dictionary) -> int: return r.sens)
	_b_gauche.visible = sens.is_empty() or -1 in sens
	_b_droite.visible = 1 in sens
	_b_gauche.text = "Surfer ici" if sens.is_empty() else "Surfer la gauche"
	_titre.text = jour.noms[i]
	_passer(PLAGE)

## Deux pouces : le gauche fait marcher tant qu'il est tenu décalé, le droit tourne la tête.
func _gui_input(e: InputEvent) -> void:
	if etat != PLAGE:
		return
	if e is InputEventScreenTouch:
		if e.pressed and e.position.x < size.x * 0.5 and _pied < 0:
			_pied = e.index
			_origine = e.position
		elif e.pressed and e.position.x >= size.x * 0.5 and _tete < 0:
			_tete = e.index
		elif not e.pressed and e.index == _pied:
			_pied = -1
			vue.marche = Vector2.ZERO
		elif not e.pressed and e.index == _tete:
			_tete = -1
		_repere.queue_redraw()
	elif e is InputEventScreenDrag and e.index == _pied:
		var d: Vector2 = e.position - _origine
		if d.length() > Pouce.RAYON:            # l'origine suit le pouce : demi-tour immédiat
			d = d.normalized() * Pouce.RAYON
			_origine = e.position - d
		var force := maxf(d.length() - SEUIL, 0.0) / (Pouce.RAYON - SEUIL)
		vue.marche = Vector2(d.x, -d.y).normalized() * force
		_repere.queue_redraw()
	elif e is InputEventScreenDrag and e.index == _tete:
		vue.tourner(e.relative)

func _lacher() -> void:
	_pied = -1
	_tete = -1
	vue.marche = Vector2.ZERO
	_repere.queue_redraw()

func _notification(quoi: int) -> void:
	if quoi in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and _repere:
		_lacher()                            # appel, écran éteint : le doigt levé ne nous parvient pas

func _dessiner_repere() -> void:
	if _pied >= 0:
		Pouce.repere(_repere, _origine, vue.marche)

## Petite icône de jumelles (16 × 14 pixels).
static func icone_jumelles() -> Texture2D:
	var img := Image.create(16, 14, false, Image.FORMAT_RGBA8)
	var clair := Color("f6dba4")
	for x: int in [1, 9]:
		img.fill_rect(Rect2i(x + 1, 2, 4, 4), clair)
		img.fill_rect(Rect2i(x, 6, 6, 6), clair)
		img.fill_rect(Rect2i(x + 1, 8, 4, 3), Color("2b7480"))
		img.set_pixel(x + 1, 8, Color.WHITE)
	img.fill_rect(Rect2i(7, 5, 2, 4), Color("e2bf86"))
	return ImageTexture.create_from_image(img)

## Petite icône de plage : soleil, mer, sable (16 × 14 pixels).
static func icone() -> Texture2D:
	var img := Image.create(16, 14, false, Image.FORMAT_RGBA8)
	for y in range(1, 13):
		for x in range(1, 15):
			var c := Color("ff8c3a") if y < 7 else (Color("2b7480") if y < 10 else Color("f6dba4"))
			if Vector2(x - 9.5, y - 5.5).length() < 2.6 and y < 7:
				c = Color("fff1d6")
			if y == 9 and x % 5 < 3:
				c = Color.WHITE
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)
