## Écran de l'étape 1 : la houle en coupe, trois curseurs, vitesse du temps.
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
	var bouton_gpu := Button.new()
	bouton_gpu.text = "Test GPU"
	bouton_gpu.pressed.connect(func() -> void: info.text = TestGPU.lancer())
	boite.add_child(bouton_gpu)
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
	match cle:
		"H0": sim.H0 = v
		"T": sim.T = v
		"pente": sim.pente = v
	sim.recalculer()
	_maj_etiquette(cle, v)
	_maj_info()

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

func _process(delta: float) -> void:
	t += delta * VITESSES[i_vitesse]
	sim.echantillonner(t)
	for i in sim.n:
		image.set_pixel(i, 0, Color(sim.eta[i], sim.h[i], sim.mousse[i], 1.0))
	texture.update(image)
