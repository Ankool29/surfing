## Vue de face en 3/4 (étape 3) : nappe d'eau 3D construite à partir des profils de la simulation 2D,
## rejoués avec un retard le long de la crête : la cassure traverse l'écran à la vitesse de déroulement,
## comme vue depuis la plage. Rendu basse résolution, filtre nearest (pixel art).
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
var v_deroule := 4.0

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
	var ciel := ShaderMaterial.new()
	ciel.shader = load("res://shaders/ciel_face.gdshader")
	ciel.set_shader_parameter("soleil", Vector3(fj.soleil[0], fj.soleil[1], fj.soleil[2]))
	env.sky = Sky.new()
	env.sky.sky_material = ciel
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.88, 0.92)
	env.fog_density = 0.0015
	env.fog_sky_affect = 0.0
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
func configurer(tube: TubeSim, _sim: HouleSim) -> void:
	tete = 0
	remplies = 0
	var x_debut := 2.0 * tube.x_piston
	for m in mats:
		m.set_shader_parameter("cellule", tube.cellule)
		m.set_shader_parameter("nx", float(tube.nx))
		m.set_shader_parameter("x_debut", x_debut)
		m.set_shader_parameter("y_mer", tube.y_mer)
		m.set_shader_parameter("h_vague", 20.0)
		m.set_shader_parameter("cyclique", false)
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
	_placer_camera(tube.x_casse * tube.cellule, 2.0)

func _placer_camera(x_casse_m: float, hauteur_vague: float) -> void:
	var cible := Vector3(x_casse_m, 0.5 * hauteur_vague, 0.0)
	camera.look_at_from_position(cible + Vector3(fj.camera_recul_m, fj.camera_hauteur_m, camera.position.z), cible)

## Cycle de déferlement enregistré (tools/enregistrer_profils.gd), rejoué en boucle : plus de fluide en direct.
## Renvoie la fraction du cycle où la lèvre est la plus longue (moment du tube).
func charger_profils(chemin: String) -> float:
	var fa := FileAccess.open_compressed(chemin, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var d: Dictionary = fa.get_var()
	var n: int = d.images
	var cols: int = d.nx
	var tout: PackedFloat32Array = d.profils
	var images: Array[Image] = []
	var meilleur := 0
	var levre_max := -1.0
	var x_levre := 0.0
	for i in n:
		var tranche := tout.slice(i * cols * 4, (i + 1) * cols * 4)
		images.append(Image.create_from_data(cols, 1, false, Image.FORMAT_RGBAF, tranche.to_byte_array()))
		var levre := 0.0
		var x_max := 0.0
		var plus_long := 0.0
		for x in cols:
			var l := maxf(tranche[x * 4 + 2] - tranche[x * 4], 0.0)
			levre += l
			if l > plus_long:
				plus_long = l
				x_max = x
		if levre > levre_max:
			levre_max = levre
			meilleur = i
			x_levre = x_max
	var cycle := Texture2DArray.new()
	cycle.create_from_images(images)
	for m in mats:
		m.set_shader_parameter("profils", cycle)
		m.set_shader_parameter("cyclique", true)
		m.set_shader_parameter("couches", n)
		m.set_shader_parameter("periode", d.T)
		m.set_shader_parameter("cellule", d.cellule)
		m.set_shader_parameter("nx", float(cols))
		m.set_shader_parameter("x_debut", d.x_debut)
		m.set_shader_parameter("y_mer", d.y_mer)
		m.set_shader_parameter("h_vague", d.H / d.cellule)
	for nom in ["y_mer", "hl", "pente", "xp", "xq", "pente_abs", "cellule"]:
		mat_fond.set_shader_parameter(nom, d[nom])
		mat_mer.set_shader_parameter(nom, d[nom])
	mat_fond.set_shader_parameter("longueur_m", fj.longueur_m * 1.5)
	mat_fond.set_shader_parameter("x0", d.x_debut)
	mat_fond.set_shader_parameter("x1", float(cols) + 40.0)
	mat_mer.set_shader_parameter("x0", -20000.0)
	mat_mer.set_shader_parameter("x1", d.x_debut + 2.0)
	mat_mer.set_shader_parameter("longueur_m", 40000.0)
	_placer_camera(x_levre * d.cellule, d.H)   # caméra devant l'endroit où la lèvre est la plus longue
	return float(meilleur) / n

## Heure de la vague (mode cyclique : tout le rendu en découle).
func regler_temps(t: float) -> void:
	for m in mats:
		m.set_shader_parameter("maintenant", t)

func regler_deroulement(angle_deg: float, sens: float, h_casse: float) -> void:
	v_deroule = sqrt(9.81 * maxf(h_casse, 0.3)) / tan(deg_to_rad(angle_deg))
	for m in mats:
		m.set_shader_parameter("v_deroule", v_deroule)
		m.set_shader_parameter("sens", sens)
	# Caméra décalée vers l'épaule (3/4), tournée vers la partie qui casse.
	var cible := camera.position - Vector3(fj.camera_recul_m, fj.camera_hauteur_m, camera.position.z)
	camera.look_at_from_position(Vector3(camera.position.x, camera.position.y, sens * fj.camera_decalage_m), cible)

## Ajoute le profil de l'instant t à l'anneau.
func enregistrer(profil: PackedFloat32Array, t: float) -> void:
	if profil.size() < nx * 4:
		return
	tete = (tete + 1) % couches
	remplies = mini(remplies + 1, couches)
	anneau.update_layer(Image.create_from_data(nx, 1, false, Image.FORMAT_RGBAF, profil.to_byte_array()), tete)
	for m in mats:
		m.set_shader_parameter("tete", tete)
		m.set_shader_parameter("remplies", remplies)
		m.set_shader_parameter("maintenant", t)
