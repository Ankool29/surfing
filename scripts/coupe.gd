## Écran principal : vue large (houle en coupe), vue rapprochée (fluide simulé) et vue de face (vague qui déroule).
extends Control

const VITESSES := [1.0, 3.0, 10.0, 0.0]
const TYPES := ["glissant", "plongeant (tube)", "frontal"]

var p: Dictionary
var sim: HouleSim
var t := 0.0
var i_vitesse := 0
var image: Image
var texture: ImageTexture
var info: Label
var bouton: Button
var etiquettes := {}
var tube: TubeSim
var proche := false
var image_proche: Image
var texture_proche: ImageTexture
var mat_proche: ShaderMaterial
var ecran_proche: ColorRect
var bouton_vue: Button
var vue := 0                     # 0 large, 1 rapprochée, 2 de face
var vue_vague: VueVague
var ecran_face: TextureRect
var spot: SpotSim                # spot surfé : celui du mode libre ou un spot de la journée
var spot_libre: SpotSim
var journee: EcranJournee
var libres: Array[Control] = []  # boutons du mode libre
var i_ride := 0                  # vague choisie parmi celles du spot
var sens := 1.0                  # 1 : droite, −1 : gauche (image en miroir)
var carte: CarteSpot
var tempete := {}                # force (m/s), taille (km), duree (h), distance (km), direction (°)
var tache := -1                  # recherche d'un spot en cours (WorkerThreadPool)
var pouce: Pouce
var annonce: Label               # consigne ou raison de la chute, au centre
var son: Son
var ecole: Ecole
var bouton_son: Button
var figure: Label                # nom et points de la dernière figure, près du surfeur
var t_figure := 9.0
var n_figures := 0
var boite: VBoxContainer         # panneau de réglages, repliable

func _ready() -> void:
	p = HouleSim.charger_constantes()
	var taille := get_viewport_rect().size
	var n := int(taille.x)
	sim = HouleSim.new(p, n)
	sim.recalculer()
	image = Image.create(n, 1, false, Image.FORMAT_RGBAF)
	texture = ImageTexture.create_from_image(image)

	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/coupe.gdshader")
	mat.set_shader_parameter("profil", texture)
	mat.set_shader_parameter("taille", taille)
	mat.set_shader_parameter("niveau_mer", p.niveau_mer_px)
	mat.set_shader_parameter("echelle", p.echelle_verticale_px)
	var ecran := ColorRect.new()
	ecran.set_anchors_preset(PRESET_FULL_RECT)
	ecran.material = mat
	ecran.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(ecran)
	mat_proche = ShaderMaterial.new()
	mat_proche.shader = load("res://shaders/rapproche.gdshader")
	mat_proche.set_shader_parameter("taille", taille)
	ecran_proche = ColorRect.new()
	ecran_proche.set_anchors_preset(PRESET_FULL_RECT)
	ecran_proche.material = mat_proche
	ecran_proche.mouse_filter = MOUSE_FILTER_IGNORE
	ecran_proche.visible = false
	add_child(ecran_proche)
	ecran_face = TextureRect.new()
	ecran_face.set_anchors_preset(PRESET_FULL_RECT)
	ecran_face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ecran_face.mouse_filter = MOUSE_FILTER_IGNORE
	ecran_face.visible = false
	add_child(ecran_face)

	mouse_filter = MOUSE_FILTER_IGNORE   # les touchers hors des boutons vont au pouce
	pouce = Pouce.new()
	pouce.appui.connect(func() -> void: vue_vague.surfeur.se_lever())
	add_child(pouce)

	theme = Theme.new()
	theme.default_font_size = 8
	info = Label.new()
	info.position = Vector2(4, 2)
	add_child(info)
	annonce = Label.new()
	annonce.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	annonce.offset_top = 46
	annonce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	annonce.add_theme_font_size_override("font_size", 14)
	annonce.add_theme_color_override("font_outline_color", Color("251b38"))
	annonce.add_theme_constant_override("outline_size", 5)
	annonce.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(annonce)
	figure = Label.new()
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	figure.size = Vector2(140, 14)
	figure.add_theme_font_size_override("font_size", 10)
	figure.add_theme_color_override("font_outline_color", Color("251b38"))
	figure.add_theme_constant_override("outline_size", 4)
	figure.mouse_filter = MOUSE_FILTER_IGNORE
	figure.visible = false
	add_child(figure)
	var bouton_reglages := Button.new()
	bouton_reglages.text = "Réglages"
	bouton_reglages.position = Vector2(taille.x - 50, 2)
	bouton_reglages.pressed.connect(func() -> void: boite.visible = not boite.visible)
	add_child(bouton_reglages)
	var bouton_journee := Button.new()
	bouton_journee.text = "Accueil"
	bouton_journee.icon = EcranCarnet.icone_maison()
	bouton_journee.position = Vector2(taille.x - 144, 2)
	add_child(bouton_journee)
	boite = VBoxContainer.new()
	boite.visible = false
	boite.position = Vector2(taille.x - 146, 20)
	boite.add_theme_constant_override("separation", 0)
	add_child(boite)
	bouton = Button.new()
	bouton.text = "Temps x1"
	bouton.pressed.connect(_vitesse)
	boite.add_child(bouton)
	bouton_vue = Button.new()
	bouton_vue.text = "Vue rapprochée"
	bouton_vue.pressed.connect(_basculer_vue)
	boite.add_child(bouton_vue)
	_curseur(boite, "pente", "Pente (vues de côté)", p.pente_min, p.pente_max, 0.005, sim.pente, "")
	spot = SpotSim.new(HouleSim.new(p, 8))      # sa propre houle : le calcul peut tourner en tâche de fond
	var bouton_carte := Button.new()
	bouton_carte.icon = CarteSpot.icone()
	bouton_carte.position = Vector2(taille.x - 78, 2)
	bouton_carte.pressed.connect(func() -> void: carte.visible = not carte.visible)
	add_child(bouton_carte)
	libres = [bouton_reglages, bouton_carte, bouton_journee]
	carte = CarteSpot.new(spot.fs.familles)
	carte.visible = false
	carte.position = Vector2(4, 28)
	add_child(carte)
	var fv := spot.vent.fv
	tempete = fv.depart.duplicate()
	carte.curseur("force", fv.force[0], fv.force[1], 0.5, tempete.force, func(v: float) -> String: return "Tempête : vent de %d km/h" % roundi(v * 3.6))
	carte.curseur("distance", 0.0, fv.distance_max, 100.0, tempete.distance, func(v: float) -> String: return "Distance : %d km" % int(v))
	carte.curseur("direction", -spot.fs.direction_max, spot.fs.direction_max, 1.0, tempete.direction, func(v: float) -> String:
		return "Direction : de face" if v == 0.0 else "Direction : %d° de la %s" % [absi(int(v)), "gauche" if v < 0.0 else "droite"])
	carte.vent_change.connect(_changer_vent)
	carte.hasard.connect(_meteo_hasard)
	_appliquer_tempete()
	sim.recalculer()
	_maj_info()
	carte.nouveau.connect(_nouveau_spot)
	carte.sens_change.connect(_changer_sens)
	carte.tempete_changee.connect(_changer_tempete)
	spot.nouveau(int(spot.fs.depart.famille), int(spot.fs.depart.graine))
	spot_libre = spot
	_maj_info()
	vue = 1   # le jeu s'ouvre sur la vague en 3D
	_basculer_vue()
	journee = EcranJournee.new(taille)
	add_child(journee)
	bouton_journee.pressed.connect(journee.revenir)
	journee.surfer.connect(_surfer_spot)
	journee.libre.connect(_mode_libre)
	journee.retour_plage.connect(_a_la_plage)
	ecole = Ecole.new(vue_vague, pouce)
	add_child(ecole)
	journee.apprendre.connect(func(lecon: String) -> void:
		_finir_tache()
		vue_vague.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		sens = 1.0
		ecran_face.flip_h = false
		ecole.ouvrir(lecon))
	ecole.quitter.connect(func() -> void:
		ecole.visible = false
		journee.revenir())
	vue_vague.vague_finie.connect(func() -> void:
		journee.compter(vue_vague.surfeur)
		if journee.etat == EcranJournee.SURF:
			vue_vague.regler(journee.vague()))
	son = Son.new()
	add_child(son)
	journee.vue.pas_fait.connect(son.pas)
	bouton_son = Button.new()
	bouton_son.icon = Son.icone(son.est_coupe())
	bouton_son.position.y = 2
	bouton_son.pressed.connect(func() -> void:
		son.basculer()
		bouton_son.icon = Son.icone(son.est_coupe()))
	add_child(bouton_son)
	_a_la_plage()

func _curseur(boite: VBoxContainer, cle: String, nom: String, mini: float, maxi: float, pas: float, valeur: float, unite: String) -> void:
	var lab := Label.new()
	boite.add_child(lab)
	var s := HSlider.new()
	s.min_value = mini
	s.max_value = maxi
	s.step = pas
	s.value = valeur
	s.custom_minimum_size = Vector2(140, 12)
	boite.add_child(s)
	etiquettes[cle] = [lab, nom, unite]
	_maj_etiquette(cle, valeur)
	s.value_changed.connect(func(v: float) -> void: _regler(cle, v))

func _regler(cle: String, v: float) -> void:
	sim.pente = v
	sim.recalculer()
	_maj_etiquette(cle, v)
	_maj_info()
	if proche:
		_relancer_tube()

func _maj_etiquette(cle: String, v: float) -> void:
	var e: Array = etiquettes[cle]
	var texte := ("%.1f %s" % [v, e[2]]) if e[2] != "" else ("%.1f %%" % (v * 100.0))
	e[0].text = "%s : %s" % [e[1], texte.replace(".", ",")]

func _vitesse() -> void:
	i_vitesse = (i_vitesse + 1) % VITESSES.size()
	bouton.text = "Pause" if VITESSES[i_vitesse] == 0.0 else "Temps x%d" % VITESSES[i_vitesse]

func _maj_info() -> void:
	var texte := "Iribarren %.2f : %s\n" % [sim.iribarren, TYPES[sim.type_deferlement]]
	if sim.i_casse >= 0:
		texte += "Casse par %.1f m de fond, vague de %.1f m (H/h %.2f)\n" % [sim.h_casse, sim.H_casse, sim.gamma_casse]
	texte += "1 px = %.1f m, relief x%.0f" % [sim.dx, p.echelle_verticale_px * sim.dx]
	info.text = texte.replace(".", ",")

## Vue rapprochée : la zone de déferlement simulée comme un vrai fluide (TubeSim), à l'échelle réelle.
## Vue de face : la vague en 3D (VueVague), pilotée par la physique (étape 4).
func _basculer_vue() -> void:
	vue = (vue + 1) % 3
	if vue == 1 and tube == null:
		var f := TubeSim.charger_constantes()
		tube = TubeSim.new(f)
		if tube.erreur != "":
			info.text = tube.erreur
			tube = null
			vue = 2
		else:
			image_proche = Image.create(tube.nx, tube.ny, false, Image.FORMAT_RGF)
			texture_proche = ImageTexture.create_from_image(image_proche)
			mat_proche.set_shader_parameter("densite", texture_proche)
			mat_proche.set_shader_parameter("grille", Vector2(tube.nx, tube.ny))
			mat_proche.set_shader_parameter("seuil_eau", f.seuil_eau)
	if vue == 2 and vue_vague == null:
		vue_vague = VueVague.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json")), size)
		add_child(vue_vague)
		ecran_face.texture = vue_vague.get_texture()
		ecran_face.material = VueVague.materiau_pixel(vue_vague.size)
	proche = vue == 1
	if proche:
		_relancer_tube()
	ecran_proche.visible = vue == 1
	ecran_face.visible = vue == 2
	pouce.visible = vue == 2
	annonce.visible = vue == 2
	if vue_vague != null:
		vue_vague.render_target_update_mode = SubViewport.UPDATE_ALWAYS if vue == 2 else SubViewport.UPDATE_DISABLED
	bouton_vue.text = ["Vue rapprochée", "Vue de face", "Vue large"][vue]
	_maj_face()
	if vue == 0:
		_maj_info()

## La plage occupe l'écran : la vague est mise en pause.
func _a_la_plage() -> void:
	while vue != 2:
		_basculer_vue()
	for b in libres:
		b.visible = false
	carte.visible = false
	boite.visible = false
	info.visible = false
	annonce.visible = false
	figure.visible = false
	pouce.visible = false
	vue_vague.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _reprendre(s: SpotSim, i: int) -> void:
	spot = s
	i_ride = i
	info.visible = true
	annonce.visible = true
	pouce.visible = true
	vue_vague.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_maj_face()

func _surfer_spot(s: SpotSim, i: int) -> void:
	_finir_tache()
	_reprendre(s, i)

func _mode_libre() -> void:
	for b in libres:
		b.visible = true
	_reprendre(spot_libre, 0)
	carte.visible = true

func _changer_sens() -> void:
	if tache >= 0:
		return
	i_ride = 1 - i_ride
	_maj_face()

func _nouveau_spot(famille: int) -> void:
	if tache >= 0:
		return
	carte.chercher(famille)
	tache = WorkerThreadPool.add_task(spot.nouveau.bind(famille % 3, randi() % 1000000))

func _finir_tache() -> void:
	if tache >= 0:
		WorkerThreadPool.wait_for_task_completion(tache)
		tache = -1
		i_ride = 0
		_maj_face()

## La houle que la tempête envoie jusqu'au spot.
func _appliquer_tempete() -> void:
	var h := spot.vent.houle(tempete.force, tempete.taille, tempete.duree, tempete.distance)
	for s: HouleSim in [sim, spot.sim]:
		s.H0 = clampf(h.x, 0.2, 6.0)
		s.T = maxf(h.y, 2.5)
	spot.direction = tempete.direction

## Même fond, autre météo : la vague change, ou disparaît.
func _changer_tempete(cle: String, v: float) -> void:
	_finir_tache()
	tempete[cle] = v
	_refaire()

func _changer_vent(force: float, direction: float) -> void:
	_finir_tache()
	spot.vent.force = force
	spot.vent.direction = direction
	_refaire()

func _meteo_hasard() -> void:
	_finir_tache()
	var r := RandomNumberGenerator.new()
	tempete = spot.vent.tirer(r)
	for cle: String in carte.curseurs:
		carte.curseurs[cle].value = tempete[cle]
	_refaire()

func _refaire() -> void:
	_appliquer_tempete()
	sim.recalculer()
	spot.propager()
	i_ride = 0
	_maj_info()
	_maj_face()
	if proche:
		_relancer_tube()

func _maj_face() -> void:
	if vue_vague == null or tache >= 0:
		return
	i_ride = mini(i_ride, maxi(spot.rides.size() - 1, 0))
	var ride: Dictionary = spot.rides[i_ride] if spot.rides.size() > 0 else spot.secours()
	if journee != null and journee.etat == EcranJournee.SURF:
		ride = journee.vague()
	sens = ride.sens
	vue_vague.regler(ride)
	vue_vague.regler_vent(Vector2.from_angle(deg_to_rad(spot.vent.direction)) * spot.vent.force * Vector2(1.0, sens))
	ecran_face.flip_h = sens < 0.0
	carte.montrer(spot, ride)

func _relancer_tube() -> void:
	tube.demarrer_houle(sim)
	mat_proche.set_shader_parameter("x_debut", 2.0 * tube.x_piston)
	for nom in ["y_mer", "hl", "pente", "xp", "xq", "pente_abs"]:
		mat_proche.set_shader_parameter(nom, tube.get(nom))

func _afficher_ride() -> void:
	var s := vue_vague.surfeur
	var texte := "Vague de %.1f m, %d images/s" % [vue_vague.forme.H, Engine.get_frames_per_second()]
	if s.etat == Surfeur.DEBOUT:
		texte = "%d km/h   %.1f s" % [roundi(s.vitesse_sol() * 3.6), s.t_ride]
		if s.t_tube > 0.0:
			texte += "   tube %.1f s" % s.t_tube
		texte += "\n%d images/s" % Engine.get_frames_per_second()
	info.text = texte.replace(".", ",")
	match s.etat:
		Surfeur.RAME:
			annonce.text = ""
			if s.pret:
				annonce.text = "Touche l'écran pour te lever !" if journee.etat != EcranJournee.SURF or journee.passees > 2 else "Touche l'écran pour la prendre, ou laisse-la passer"
		Surfeur.DEBOUT:
			annonce.text = "Glisse le pouce pour diriger" if s.t_ride < 2.5 and pouce.vecteur == Vector2.ZERO else ""
			if s.mousse > 0.3 and s.equilibre < 0.85:
				annonce.text = "Dans la mousse : file devant !"
		_:
			annonce.text = s.message
			if s.t_ride > 0.0:
				annonce.text += ("\n%.1f s, %d km/h max" % [s.t_ride, roundi(s.v_max * 3.6)]).replace(".", ",")
				if s.t_tube > 0.3:
					annonce.text += (", tube %.1f s" % s.t_tube).replace(".", ",")
				if journee.etat == EcranJournee.SURF:
					annonce.text += "\n" + journee.valeur(s)

## La figure qui vient d'être réussie, une seconde, au-dessus du surfeur.
func _afficher_figure(delta: float) -> void:
	var s := vue_vague.surfeur
	var faites := s.figures.faites
	if faites.size() > n_figures:
		var x: Dictionary = faites[-1]
		figure.text = "%s  +%d" % [Figures.NOMS[x.genre], roundi(x.points)]
		figure.modulate = Color("ffd94a") if x.qualite > 0.7 else Color.WHITE
		t_figure = 0.0
	n_figures = faites.size()
	t_figure += delta
	figure.visible = t_figure < 1.1 and s.etat == Surfeur.DEBOUT
	if figure.visible:
		var q := vue_vague.camera.unproject_position(s.p + Vector3(0, 2.0, 0)) * size.y / vue_vague.size.y
		if sens < 0.0:
			q.x = size.x - q.x
		figure.position = Vector2(clampf(q.x - 70.0, 0.0, size.x - 140.0), clampf(q.y - 16.0 - 8.0 * t_figure, 50.0, size.y - 30.0))
		figure.modulate.a = clampf((1.1 - t_figure) * 4.0, 0.0, 1.0)

func _exit_tree() -> void:
	if tache >= 0:
		WorkerThreadPool.wait_for_task_completion(tache)
	if tube != null:
		tube.liberer()

func _process(delta: float) -> void:
	bouton_son.position.x = size.x - {EcranJournee.SURF: 82, EcranJournee.LIBRE: 172, EcranJournee.ECOLE: 28}.get(journee.etat, 100)
	if journee.etat in [EcranJournee.CARTE, EcranJournee.PLAGE, EcranJournee.VERDICT, EcranJournee.ACCUEIL, EcranJournee.TOURNOI]:
		journee.avancer(delta)
		if journee.etat in [EcranJournee.CARTE, EcranJournee.ACCUEIL, EcranJournee.TOURNOI]:
			son.silence(delta)
		else:
			son.plage(journee.vue, delta, 1.0 if journee.etat == EcranJournee.PLAGE else 0.5)
		return
	if journee.etat == EcranJournee.ECOLE:
		ecole.avancer(delta)
		son.surf(vue_vague.surfeur, sens, delta)
		return
	if vue != 2 or VITESSES[i_vitesse] == 0.0:
		son.silence(delta)
	if tache >= 0 and WorkerThreadPool.is_task_completed(tache):
		_finir_tache()
	if vue == 1:
		if VITESSES[i_vitesse] > 0.0:
			tube.avancer(delta)
		if tube.densite().size() > 0:
			image_proche.set_data(tube.nx, tube.ny, false, Image.FORMAT_RGF, tube.densite())
			texture_proche.update(image_proche)
		info.text = ("Simulation : %d particules, calcul %.1f ms, temps réel x%.2f\n1 px = %.2f m, sans exagération" % [
			tube.n_part, tube.duree_calcul_ms, tube.temps_simule / maxf(delta, 0.001), tube.cellule * (tube.nx - 2.0 * tube.x_piston) / size.x]).replace(".", ",")
		return
	if vue == 2:
		# Le surfeur file vers la gauche de l'écran sur une droite, vers la droite sur une gauche.
		vue_vague.surfeur.commande = Vector2(pouce.vecteur.x * -sens, pouce.vecteur.y)
		vue_vague.avancer(delta * VITESSES[i_vitesse])
		if VITESSES[i_vitesse] > 0.0:
			son.surf(vue_vague.surfeur, sens, delta)
		_afficher_ride()
		_afficher_figure(delta)
		annonce.visible = not carte.visible      # le panneau passe devant les messages
		return
	t += delta * VITESSES[i_vitesse]
	sim.echantillonner(t)
	for i in sim.n:
		image.set_pixel(i, 0, Color(sim.eta[i], sim.h[i], sim.mousse[i], 1.0))
	texture.update(image)
