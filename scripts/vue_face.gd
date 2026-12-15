## Vue de face en 3/4 (étape 3) : nappe d'eau 3D construite à partir des profils de la simulation 2D,
## rejoués avec un retard le long de la crête. La caméra suit la partie qui casse : l'image reste en place
## et se rafraîchit à chaque nouvelle vague. Rendu basse résolution, filtre nearest (pixel art).
class_name VueFace
extends SubViewport

var fj: Dictionary
var couches := 320
var nx := 480
var tete := 0
var remplies := 0
var anneau: Texture2DArray
var mats: Array[ShaderMaterial] = []
var mat_fond: ShaderMaterial
var mat_mer: ShaderMaterial
var camera: Camera3D
var periode := 10.0
var v_deroule := 4.0
var t_casse := 0.0        # instant de la plus haute crête de la dernière période
var _fond := PackedFloat32Array()
var _y_mer := 0.0
var _crete_max := -1.0
var _t_crete := 0.0
var _debut_periode := 0.0

func _init(config: Dictionary, taille: Vector2i, colonnes: int) -> void:
	fj = config
	size = taille
	nx = colonnes
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	couches = int(fj.couches)
	var images: Array[Image] = []
	for _i in couches:
		images.append(Image.create(nx, 1, false, Image.FORMAT_RGBAF))
	anneau = Texture2DArray.new()
	anneau.create_from_images(images)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.56, 0.78, 0.94)
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.80, 0.92)
	env.fog_density = 0.003
	var monde := WorldEnvironment.new()
	monde.environment = env
	add_child(monde)
	camera = Camera3D.new()
	camera.fov = fj.champ_deg
	camera.far = 2000.0
	add_child(camera)

	var soleil := Vector3(fj.soleil[0], fj.soleil[1], fj.soleil[2])
	var eau: Shader = load("res://shaders/eau_face.gdshader")
	for nappe in 3:
		var m := ShaderMaterial.new()
		m.shader = eau
		m.set_shader_parameter("nappe", nappe)
		m.set_shader_parameter("profils", anneau)
		m.set_shader_parameter("couches", couches)
		m.set_shader_parameter("cadence", fj.cadence_s)
		m.set_shader_parameter("longueur_m", fj.longueur_m)
		m.set_shader_parameter("soleil", soleil)
		mats.append(m)
		_ajouter_plan(m, int(fj.mailles_travers), int(fj.mailles_long))
	var sol: Shader = load("res://shaders/sable_face.gdshader")
	mat_fond = ShaderMaterial.new()
	mat_fond.shader = sol
	mat_fond.set_shader_parameter("soleil", soleil)
	_ajouter_plan(mat_fond, 240, 4)
	mat_mer = ShaderMaterial.new()
	mat_mer.shader = sol
	mat_mer.set_shader_parameter("mode", 1)
	_ajouter_plan(mat_mer, 4, 4)

func _ajouter_plan(m: ShaderMaterial, travers: int, long: int) -> void:
	var plan := PlaneMesh.new()
	plan.subdivide_width = travers
	plan.subdivide_depth = long
	var mi := MeshInstance3D.new()
	mi.mesh = plan
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-5000, -5000, -5000), Vector3(10000, 10000, 10000))   # sommets déplacés dans le shader
	add_child(mi)

## Après chaque (re)démarrage de la simulation : fond, fenêtre et caméra.
func configurer(tube: TubeSim, sim: HouleSim) -> void:
	periode = sim.T
	_y_mer = tube.y_mer
	tete = 0
	remplies = 0
	_crete_max = -1.0
	_debut_periode = 0.0
	t_casse = 0.0
	var x_debut := 2.0 * tube.x_piston
	for m in mats:
		m.set_shader_parameter("cellule", tube.cellule)
		m.set_shader_parameter("nx", float(tube.nx))
		m.set_shader_parameter("x_debut", x_debut)
	var longueur: float = fj.longueur_m * 1.5
	for nom in ["y_mer", "hl", "pente", "xp", "xq", "pente_abs"]:
		mat_fond.set_shader_parameter(nom, tube.get(nom))
		mat_mer.set_shader_parameter(nom, tube.get(nom))
	for m in [mat_fond, mat_mer]:
		m.set_shader_parameter("cellule", tube.cellule)
		m.set_shader_parameter("longueur_m", longueur)
	mat_fond.set_shader_parameter("x0", x_debut)
	mat_fond.set_shader_parameter("x1", float(tube.nx) + 40.0)
	mat_mer.set_shader_parameter("x0", -20000.0)
	mat_mer.set_shader_parameter("x1", x_debut + 2.0)
	mat_mer.set_shader_parameter("longueur_m", 40000.0)
	_fond.resize(tube.nx)
	for x in tube.nx:
		_fond[x] = maxf(tube.y_mer - minf(tube.hl, minf(tube.pente * (tube.xp - x), tube.pente_abs * (tube.xq - x))), 2.0)
	var cible := Vector3(tube.x_casse * tube.cellule, tube.y_mer * tube.cellule + 1.0, 0.0)
	camera.position = cible + Vector3(fj.camera_recul_m, fj.camera_hauteur_m, 0.0)
	camera.look_at(cible)

func regler_deroulement(angle_deg: float, sens: float, h_casse: float) -> void:
	v_deroule = sqrt(9.81 * maxf(h_casse, 0.3)) / tan(deg_to_rad(angle_deg))
	for m in mats:
		m.set_shader_parameter("v_deroule", v_deroule)
		m.set_shader_parameter("sens", sens)
	# Caméra un peu décalée vers l'épaule (3/4).
	var cible := camera.position - Vector3(fj.camera_recul_m, fj.camera_hauteur_m, camera.position.z)
	camera.position.z = sens * fj.camera_decalage_m
	camera.look_at(cible)

## Ajoute le profil de l'instant t à l'anneau et place la cassure au centre de l'écran.
func enregistrer(profil: PackedFloat32Array, t: float) -> void:
	if profil.size() < nx * 4:
		return
	tete = (tete + 1) % couches
	remplies = mini(remplies + 1, couches)
	anneau.update_layer(Image.create_from_data(nx, 1, false, Image.FORMAT_RGBAF, profil.to_byte_array()), tete)
	var crete := -1.0e9
	for x in nx:
		if _fond[x] < _y_mer - 2.0:
			crete = maxf(crete, profil[x * 4 + 2])
	if crete > _crete_max:
		_crete_max = crete
		_t_crete = t
	if t - _debut_periode >= periode:
		t_casse = _t_crete
		_crete_max = -1.0e9
		_debut_periode = t
	var marge: float = 0.5 * fj.longueur_m / v_deroule
	var t_ref := t_casse + periode * floorf((t - marge - t_casse) / periode)
	for m in mats:
		m.set_shader_parameter("tete", tete)
		m.set_shader_parameter("remplies", remplies)
		m.set_shader_parameter("maintenant", t)
		m.set_shader_parameter("t_ref", t_ref)
