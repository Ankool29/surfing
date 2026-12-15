## Vue de face (étape 4) : la vague dessinée (images PixelLab dans art/vague/), pilotée par la physique.
## Rendu en 144 px de haut, affiché sans retouche d'échelle. La caméra suit le rouleau : la mousse laissée
## derrière s'éloigne à la vitesse de déroulement. Constantes : data/vague.json.
class_name VueVague
extends SubViewport

var fv: Dictionary
var fond: Sprite2D
var rouleau: Sprite2D
var mousse: Sprite2D
var embruns: CPUParticles2D
var bandes := {}                        # "plongeant" / "glissant" : 8 images côte à côte
var images_mousse: Array[ImageTexture] = []
var type := 1                           # 0 glissant, 1 plongeant, 2 frontal (comme HouleSim)
var v_deroule := 4.0
var sens := 1.0
var _t := 0.0
var _decalage := 0.0

func _init(config: Dictionary, taille_ecran: Vector2) -> void:
	fv = config
	var h: int = fv.hauteur_px
	size = Vector2i(roundi(h * taille_ecran.x / taille_ecran.y), h)
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	bandes["plongeant"] = load("res://art/vague/plongeant.png")
	bandes["glissant"] = load("res://art/vague/glissant.png")
	var planche: Image = (load("res://art/vague/mousse.png") as Texture2D).get_image()
	var lm: int = fv.mousse_l
	for i in 8:
		images_mousse.append(ImageTexture.create_from_image(planche.get_region(Rect2i(i * lm, 0, lm, fv.mousse_h))))

	fond = Sprite2D.new()
	fond.texture = load("res://art/vague/fond.png")
	fond.centered = false
	fond.position = Vector2(floorf((size.x - fond.texture.get_width()) / 2.0), 0)
	add_child(fond)
	mousse = Sprite2D.new()
	mousse.centered = false
	mousse.region_enabled = true
	mousse.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mousse.position = Vector2(0, h - fv.mousse_h)
	add_child(mousse)
	rouleau = Sprite2D.new()
	rouleau.centered = false
	rouleau.region_enabled = true
	rouleau.position = Vector2(roundf(size.x * fv.rouleau_x), h - fv.rouleau_h)
	add_child(rouleau)

	# Embruns arrachés à la lèvre : petits pixels crème qui retombent.
	embruns = CPUParticles2D.new()
	embruns.amount = int(fv.embruns)
	embruns.lifetime = 0.9
	embruns.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embruns.direction = Vector2(-0.4, -1.0)
	embruns.spread = 35.0
	embruns.initial_velocity_min = 15.0
	embruns.initial_velocity_max = 45.0
	embruns.gravity = Vector2(0, 90)
	var couleurs := Gradient.new()
	couleurs.set_color(0, Color(0.98, 0.93, 0.80, 1.0))
	couleurs.set_color(1, Color(0.98, 0.80, 0.55, 0.0))
	embruns.color_ramp = couleurs
	add_child(embruns)
	regler(1, 4.0, 1.0)

func _ready() -> void:
	_appliquer_sens()

## Type de vague (nombre d'Iribarren), vitesse de déroulement (m/s) et sens (1 droite, -1 gauche).
func regler(type_vague: int, v: float, sens_vague: float) -> void:
	type = type_vague
	sens = sens_vague
	v_deroule = v
	rouleau.visible = type != 2
	rouleau.texture = bandes["glissant" if type == 0 else "plongeant"]
	var l: float = fv.rouleau_l
	var x0 := rouleau.position.x
	var largeur := x0 + float(fv.recouvrement_px) if type != 2 else float(size.x)
	mousse.region_rect.size = Vector2(largeur, fv.mousse_h)
	embruns.emitting = type != 2
	# Zone d'arrachement : la lèvre du rouleau (haut gauche du plongeant, haut de la crête du glissant).
	embruns.position = Vector2(x0 + (0.30 if type == 1 else 0.45) * l, rouleau.position.y + 14.0)
	embruns.emission_rect_extents = Vector2(0.22 * l, 8.0)
	if is_inside_tree():
		_appliquer_sens()

## Vague gauche : tout le dessin en miroir (la transformation n'existe qu'une fois dans l'arbre).
func _appliquer_sens() -> void:
	canvas_transform = Transform2D(Vector2(sens, 0), Vector2(0, 1), Vector2(size.x if sens < 0.0 else 0.0, 0))

func _process(delta: float) -> void:
	_t += delta
	var image := int(_t * fv.images_par_s) % 8
	var l: float = fv.rouleau_l
	rouleau.region_rect = Rect2(image * l, 0, l, fv.rouleau_h)
	mousse.texture = images_mousse[image]
	# La mousse reste où la vague a cassé : vue depuis le rouleau, elle part vers l'arrière.
	_decalage = fposmod(_decalage + v_deroule * fv.px_par_m * delta, float(fv.mousse_l))
	mousse.region_rect.position = Vector2(roundf(_decalage), 0)
