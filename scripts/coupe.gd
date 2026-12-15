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
var fj: Dictionary               # data/face.json
var mat_face: ShaderMaterial
var ecran_face: ColorRect
var historique: Texture2DArray   # dernières images de la simulation, en anneau
var tete := 0
var prochain := 0.0
var angle := 50.0
var sens := 1.0
var bouton_sens: Button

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
	fj = JSON.parse_string(FileAccess.get_file_as_string("res://data/face.json"))
	angle = fj.angle_defaut
	mat_face = ShaderMaterial.new()
	mat_face.shader = load("res://shaders/face.gdshader")
	mat_face.set_shader_parameter("taille", taille)
	mat_face.set_shader_parameter("couches", int(fj.couches))
	mat_face.set_shader_parameter("cadence", fj.cadence_s)
	mat_face.set_shader_parameter("m_par_px", fj.largeur_m / taille.x)
	mat_face.set_shader_parameter("inclinaison", deg_to_rad(fj.inclinaison_deg))
	mat_face.set_shader_parameter("pas_rayon", fj.pas_rayon)
	mat_face.set_shader_parameter("pas_max", int(fj.pas_max))
	ecran_face = ColorRect.new()
	ecran_face.set_anchors_preset(PRESET_FULL_RECT)
	ecran_face.material = mat_face
	ecran_face.mouse_filter = MOUSE_FILTER_IGNORE
	ecran_face.visible = false
	add_child(ecran_face)

	theme = Theme.new()
	theme.default_font_size = 8
	info = Label.new()
	info.position = Vector2(4, 2)
	add_child(info)
	var boite := VBoxContainer.new()
	boite.position = Vector2(taille.x - 146, 2)
	boite.add_theme_constant_override("separation", 0)
	add_child(boite)
	_curseur(boite, "H0", "Houle", p.H0_min, p.H0_max, 0.1, sim.H0, "m")
	_curseur(boite, "T", "Période", p.T_min, p.T_max, 0.5, sim.T, "s")
	_curseur(boite, "pente", "Pente du fond", p.pente_min, p.pente_max, 0.005, sim.pente, "")
	bouton = Button.new()
	bouton.text = "Temps x1"
	bouton.pressed.connect(_vitesse)
	boite.add_child(bouton)
	bouton_vue = Button.new()
	bouton_vue.text = "Vue rapprochée"
	bouton_vue.pressed.connect(_basculer_vue)
	boite.add_child(bouton_vue)
	_curseur(boite, "angle", "Déroulement", fj.angle_min, fj.angle_max, 1.0, angle, "°")
	bouton_sens = Button.new()
	bouton_sens.text = "Vague droite"
	bouton_sens.pressed.connect(_changer_sens)
	boite.add_child(bouton_sens)
	_maj_info()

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
	if cle == "angle":
		angle = v
		_maj_etiquette(cle, v)
		_maj_face()
		return
	match cle:
		"H0": sim.H0 = v
		"T": sim.T = v
		"pente": sim.pente = v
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
## Vue de face : la même simulation, rejouée avec un retard le long de la crête (étape 3).
func _basculer_vue() -> void:
	var avant := vue
	vue = (vue + 1) % 3
	proche = vue > 0
	if proche and tube == null:
		var f := TubeSim.charger_constantes()
		tube = TubeSim.new(f)
		if tube.erreur != "":
			info.text = tube.erreur
			vue = 0
			proche = false
			return
		image_proche = Image.create(tube.nx, tube.ny, false, Image.FORMAT_RGF)
		texture_proche = ImageTexture.create_from_image(image_proche)
		mat_proche.set_shader_parameter("densite", texture_proche)
		mat_proche.set_shader_parameter("grille", Vector2(tube.nx, tube.ny))
		mat_proche.set_shader_parameter("seuil_eau", f.seuil_eau)
		var vides: Array[Image] = []
		for _i in int(fj.couches):
			vides.append(Image.create(tube.nx, tube.ny, false, Image.FORMAT_RGF))
		historique = Texture2DArray.new()
		historique.create_from_images(vides)
		mat_face.set_shader_parameter("historique", historique)
		mat_face.set_shader_parameter("grille", Vector2(tube.nx, tube.ny))
		mat_face.set_shader_parameter("seuil_eau", f.seuil_eau)
		mat_face.set_shader_parameter("cellule", tube.cellule)
	if avant == 0 and proche:
		_relancer_tube()
	ecran_proche.visible = vue == 1
	ecran_face.visible = vue == 2
	bouton_vue.text = ["Vue rapprochée", "Vue de face", "Vue large"][vue]
	if vue == 0:
		_maj_info()

func _changer_sens() -> void:
	sens = -sens
	bouton_sens.text = "Vague droite" if sens > 0.0 else "Vague gauche"
	_maj_face()

## Vitesse de déroulement le long de la crête : v = c / tan(α), c = √(g·h) au point de déferlement.
func _maj_face() -> void:
	mat_face.set_shader_parameter("v_deroule", sqrt(9.81 * maxf(sim.h_casse, 0.3)) / tan(deg_to_rad(angle)))
	mat_face.set_shader_parameter("sens", sens)

func _relancer_tube() -> void:
	tube.demarrer_houle(sim)
	prochain = 0.0
	for mat in [mat_proche, mat_face]:
		mat.set_shader_parameter("x_debut", 2.0 * tube.x_piston)
		for nom in ["y_mer", "hl", "pente", "xp", "xq", "pente_abs"]:
			mat.set_shader_parameter(nom, tube.get(nom))
	_maj_face()

func _exit_tree() -> void:
	if tube != null:
		tube.liberer()

func _process(delta: float) -> void:
	if proche:
		if VITESSES[i_vitesse] > 0.0:
			tube.avancer(delta)
		if tube.densite().size() > 0:
			image_proche.set_data(tube.nx, tube.ny, false, Image.FORMAT_RGF, tube.densite())
			texture_proche.update(image_proche)
			if tube.t >= prochain:   # une couche de l'anneau toutes les `cadence_s` secondes simulées
				tete = (tete + 1) % int(fj.couches)
				historique.update_layer(image_proche, tete)
				mat_face.set_shader_parameter("couche_recente", tete)
				prochain = tube.t + fj.cadence_s
		info.text = ("Simulation : %d particules, calcul %.1f ms, temps réel x%.2f\n1 px = %.2f m, sans exagération" % [
			tube.n_part, tube.duree_calcul_ms, tube.temps_simule / maxf(delta, 0.001), tube.cellule * (tube.nx - 2.0 * tube.x_piston) / size.x]).replace(".", ",")
		return
	t += delta * VITESSES[i_vitesse]
	sim.echantillonner(t)
	for i in sim.n:
		image.set_pixel(i, 0, Color(sim.eta[i], sim.h[i], sim.mousse[i], 1.0))
	texture.update(image)
