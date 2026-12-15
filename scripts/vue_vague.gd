## Vue de face (étape 4) : vague paramétrique. La géométrie (tube, lèvre, épaule, mousse) est calculée ici
## à partir de la physique, puis dessinée par shaders/vague_face.gdshader avec la palette de l'image d'ancrage.
## Rendu en 144 px de haut, affiché sans retouche d'échelle. La caméra suit le rouleau.
## Cycle d'une vague : la houle monte, la vague casse, le tube déroule, la vague ferme, puis la suivante.
class_name VueVague
extends SubViewport

var fv: Dictionary
var fond: Sprite2D
var vague: ColorRect
var mat: ShaderMaterial
var embruns: CPUParticles2D
var images_mousse: Array[ImageTexture] = []
var type := 1              # 0 glissant, 1 plongeant, 2 frontal (comme HouleSim)
var iribarren := 1.0
var hauteur_m := 2.0
var periode := 10.0
var v_deroule := 4.0
var angle := 50.0
var sens := 1.0
var _t := 0.0
var _decalage := 0.0

func _init(config: Dictionary, taille_ecran: Vector2) -> void:
	fv = config
	var h: int = fv.hauteur_px
	size = Vector2i(roundi(h * taille_ecran.x / taille_ecran.y), h)
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	var planche: Image = (load("res://art/vague/mousse.png") as Texture2D).get_image()
	var lm: int = fv.mousse_l
	for i in 8:
		images_mousse.append(ImageTexture.create_from_image(planche.get_region(Rect2i(i * lm, 0, lm, fv.mousse_h))))

	fond = Sprite2D.new()
	fond.texture = load("res://art/vague/fond.png")
	fond.centered = false
	fond.position = Vector2(floorf((size.x - fond.texture.get_width()) / 2.0), 0)
	add_child(fond)
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/vague_face.gdshader")
	mat.set_shader_parameter("taille", Vector2(size))
	mat.set_shader_parameter("taille_mousse", Vector2(lm, fv.mousse_h))
	vague = ColorRect.new()
	vague.size = Vector2(size)
	vague.material = mat
	add_child(vague)

	# Embruns arrachés au haut de la lèvre : petits pixels crème qui retombent.
	embruns = CPUParticles2D.new()
	embruns.amount = int(fv.embruns)
	embruns.lifetime = 0.9
	embruns.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embruns.direction = Vector2(-0.5, -1.0)
	embruns.spread = 30.0
	embruns.initial_velocity_min = 12.0
	embruns.initial_velocity_max = 40.0
	embruns.gravity = Vector2(0, 90)
	var couleurs := Gradient.new()
	couleurs.set_color(0, Color(0.98, 0.84, 0.60, 1.0))
	couleurs.set_color(1, Color(0.96, 0.58, 0.22, 0.0))
	embruns.color_ramp = couleurs
	add_child(embruns)

func _ready() -> void:
	_appliquer_sens()

## Réglages venus de la physique : type et nombre d'Iribarren, hauteur au déferlement (m), période (s),
## angle de déroulement (°), vitesse de déroulement (m/s), sens (1 droite, −1 gauche).
func regler(type_vague: int, xi: float, h_m: float, t_s: float, angle_deg: float, v: float, sens_vague: float) -> void:
	type = type_vague
	iribarren = xi
	hauteur_m = h_m
	periode = t_s
	angle = angle_deg
	v_deroule = v
	sens = sens_vague
	if is_inside_tree():
		_appliquer_sens()

## Vague gauche : tout le dessin en miroir (la transformation n'existe qu'une fois dans l'arbre).
func _appliquer_sens() -> void:
	canvas_transform = Transform2D(Vector2(sens, 0), Vector2(0, 1), Vector2(size.x if sens < 0.0 else 0.0, 0))

func _process(delta: float) -> void:
	_t += delta
	var w := float(size.x)
	# Cycle : montée de la houle, cassure, déroulement, fermeture (durées en fractions du cycle).
	var cycle: float = periode * fv.cycle_periodes
	var f := fposmod(_t, cycle) / cycle
	var montee: float = fv.part_montee
	var cassure: float = fv.part_cassure
	var fin: float = fv.part_fermeture
	var hf: float = clampf(0.45 + 0.55 * f / montee, 0.45, 1.0)
	var cassee: float = 0.0 if type == 2 else clampf((f - montee) / cassure, 0.0, 1.0)
	var ferme: float = clampf((f - (1.0 - fin)) / fin, 0.0, 1.0)

	var H: float = clampf(hauteur_m * fv.px_par_m, fv.h_min_px, fv.h_max_px) * hf
	var creux: float = clampf((iribarren - 0.4) / 0.8, 0.0, 1.0) if type == 1 else 0.0
	var L: float = H * clampf(fv.longueur_tube / tan(deg_to_rad(angle)), 0.6, 1.8) * (0.4 + 0.6 * cassee)
	var base: float = fv.base_px
	# Le rouleau reste au même endroit de l'écran ; à la fermeture il file vers l'épaule et tout casse.
	var x_r: float = w * fv.rouleau_x + ferme * w
	var r_tube: Vector2 = Vector2(0.5 * L * (0.75 + 0.25 * creux), H * (0.18 + 0.24 * creux) * (1.0 + 0.03 * sin(_t * 3.0)))
	var c: Vector2 = Vector2(x_r - 0.5 * L, base - r_tube.y - 1.0)
	var ep: float = maxf(3.0, 0.16 * H)
	var r_ext: Vector2 = Vector2(r_tube.x + ep, H - r_tube.y - 1.0)

	_decalage = fposmod(_decalage + v_deroule * fv.px_par_m * delta, float(fv.mousse_l))
	var image := int(_t * fv.images_par_s) % 8
	for nom_valeur in [["base", base], ["H", H], ["x_rouleau", x_r], ["c_tube", c], ["r_tube", r_tube],
			["r_ext", r_ext], ["creux", creux], ["cassee", cassee], ["L_epaule", H * fv.longueur_epaule],
			["L_mousse", H * fv.longueur_mousse], ["temps", _t], ["decalage", _decalage], ["mousse", images_mousse[image]]]:
		mat.set_shader_parameter(nom_valeur[0], nom_valeur[1])

	embruns.emitting = cassee > 0.5
	embruns.position = Vector2(c.x, c.y - r_ext.y + 2.0) if creux > 0.15 else Vector2(x_r - 0.3 * L, base - H + 4.0)
	embruns.emission_rect_extents = Vector2(maxf(r_ext.x * 0.7, 4.0), 3.0)
