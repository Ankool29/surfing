## Vue de face : la vague est une vraie nappe 3D (surplomb et tube compris), pilotée par la physique.
## Forme : data/vague3d.bin (tools/generer_vague3d.py), lue par shaders/vague3d.gdshader.
## Cycle : la houle monte, casse au pic, déroule (la caméra suit la cassure), s'éteint, puis la suivante arrive.
class_name VueVague
extends SubViewport

signal vague_finie            # juste avant que la suivante arrive

var fv: Dictionary
var camera: Camera3D
var ciel: MeshInstance3D
var mats: Array[ShaderMaterial] = []
var forme: VagueForme        # la vague (horloge, forme), partagée avec la physique du surfeur
var surfeur: Surfeur
var corps: CorpsSurfeur
var fv_soleil: Array         # azimut du soleil dans le décor
var _z_cam := 0.0
var _tube := 0.0             # 0 vue de l'épaule, 1 vue dans l'axe du tube
var _cible := Vector3.ZERO
var _sillage: Array[Vector4] = []
var _prochain := 0.0
var _tex_spot: ImageTexture
var _voir := 0.0             # transparence du rideau devant le surfeur

func _init(config: Dictionary, taille_ecran: Vector2) -> void:
	fv = config
	var h: int = fv.hauteur_px
	size = Vector2i(roundi(h * taille_ecran.x / taille_ecran.y), h)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED

	var eau: Image = (load("res://art/vague3d/eau.png") as Texture2D).get_image()
	eau.decompress()
	eau.generate_mipmaps()
	forme = VagueForme.new(fv, FileAccess.get_file_as_bytes("res://data/vague3d.bin").to_float32_array(), eau)
	var tex_eau := ImageTexture.create_from_image(eau)

	var nu: int = fv.points
	var na: int = fv.ages
	var formes := lire_formes(fv)

	var nappe := PlaneMesh.new()
	nappe.subdivide_width = nu - 2
	nappe.subdivide_depth = int(fv.mailles_long) - 2
	var m := _ajouter(nappe, "res://shaders/vague3d.gdshader")
	m.set_shader_parameter("formes", formes)
	m.set_shader_parameter("nu", nu)
	m.set_shader_parameter("na", na)
	m.set_shader_parameter("nz", int(fv.mailles_long))
	m.set_shader_parameter("ages", Vector2(fv.age_min, fv.age_max))
	m.set_shader_parameter("etendue", fv.etendue_m)
	var mer := PlaneMesh.new()
	mer.size = Vector2(6000, 6000)
	mer.subdivide_width = 40
	mer.subdivide_depth = 40
	_ajouter(mer, "res://shaders/vague3d.gdshader", Vector3(0, -0.35, 0)).set_shader_parameter("plan_eau", true)
	_ajouter(_gouttes(int(fv.gouttes)), "res://shaders/embruns3d.gdshader")
	var boite := BoxMesh.new()
	boite.size = Vector3.ONE * 3000.0
	_ajouter(boite, "res://shaders/ciel3d.gdshader")
	ciel = get_child(-1)
	for mat in mats:
		mat.set_shader_parameter("eau", tex_eau)

	camera = Camera3D.new()
	camera.fov = fv.champ_deg
	camera.near = 0.1
	camera.far = 4000.0
	add_child(camera)
	surfeur = Surfeur.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/surfeur.json")), forme)
	corps = CorpsSurfeur.new(surfeur)
	add_child(corps)
	corps.eventail.set_shader_parameter("eau", tex_eau)
	fv_soleil = fv.soleil
	eclairer()

func _ajouter(mesh: Mesh, shader: String, position := Vector3.ZERO) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(shader)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = position
	mi.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)   # sommets déplacés dans le shader
	add_child(mi)
	mats.append(mat)
	return mat

## Un petit carré par goutte ; UV2.x = numéro de la goutte.
static func _gouttes(n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		for coin in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_uv(coin)
			st.set_uv2(Vector2(i + 1, 0))
			st.add_vertex(Vector3.ZERO)
	st.index()                   # quatre coins calculés par goutte au lieu de six
	return st.commit()

## La vague à surfer (une entrée de SpotSim.rides).
func regler(ride: Dictionary) -> void:
	forme.regler(ride)
	_tex_spot = ImageTexture.create_from_image(Image.create_from_data(SpotSim.N_TABLE, 1, false, Image.FORMAT_RGBAF, forme.table.to_byte_array()))
	recommencer(-fv.montee_s)
	eclairer()
	for m in mats:
		m.set_shader_parameter("H", forme.H)
		m.set_shader_parameter("spot", _tex_spot)
		m.set_shader_parameter("spot_z0", float(SpotSim.Z0))
		m.set_shader_parameter("tf", forme.tf)
		m.set_shader_parameter("c_onde", forme.c)

## Les coupes de la vague (data/vague3d.bin), une couche par forme et par plan.
static func lire_formes(conf: Dictionary) -> Texture2DArray:
	var brut := FileAccess.get_file_as_bytes("res://data/vague3d.bin")
	var couches: Array[Image] = []
	var octets := int(conf.points * conf.ages) * 16
	for i in int(conf.formes * conf.plans):
		couches.append(Image.create_from_data(int(conf.points), int(conf.ages), false, Image.FORMAT_RGBAF, brut.slice(i * octets, (i + 1) * octets)))
	var formes := Texture2DArray.new()
	formes.create_from_images(couches)
	return formes

## À rappeler quand l'ambiance change.
func eclairer() -> void:
	for mat: ShaderMaterial in mats + corps.mats:
		mat.set_shader_parameter("soleil", Ambiance.soleil(fv_soleil))
	corps.habiller(0 if Ambiance.pays == Ambiance.TROPIQUES else int(Ambiance.toutes[Ambiance.actuelle].tenue), Ambiance.decor)
	var tons := Gradient.new()
	tons.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	tons.offsets = [0.0, 0.25, 0.55]
	tons.colors = [Ambiance.couleur("mousse_ombre"), Ambiance.couleur("mousse_mi"), Ambiance.couleur("mousse_jour")]
	corps.gerbe.color_initial_ramp = tons

## Passage en pixel art d'une vue 3D : palette et tramage.
static func materiau_pixel(taille: Vector2i) -> ShaderMaterial:
	var conf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json"))
	var pixel := ShaderMaterial.new()
	pixel.shader = load("res://shaders/pixel.gdshader")
	pixel.set_shader_parameter("taille", Vector2(taille))
	Ambiance.peindre(pixel)
	pixel.set_shader_parameter("tramage", conf.tramage)
	pixel.set_shader_parameter("palette_force", conf.palette_force)
	return pixel

static func clapot_de(v: Vector2) -> float:
	return smoothstep(1.0, 13.0, v.x + 0.45 * absf(v.y)) if v.x > -2.0 else 0.35 * smoothstep(4.0, 14.0, absf(v.y))

## Aspect de l'eau : vent local (x vers la plage, y le long de la crête, dans le sens du ride), en m/s.
func regler_vent(v: Vector2) -> void:
	forme.clapot = clapot_de(v)
	surfeur.vent = v
	for m in mats:
		m.set_shader_parameter("vent", v)
		m.set_shader_parameter("clapot", forme.clapot)
		m.set_shader_parameter("huile", 1.0 - smoothstep(0.5, 3.0, v.length()))

func recommencer(depuis: float) -> void:
	surfeur.recommencer(depuis)
	corps.recommencer()
	_sillage.clear()
	_prochain = 0.0
	_z_cam = 0.0
	_tube = 0.0
	_cible = Vector3(fv.camera_cible[0], fv.camera_cible[1], 0.0) * forme.H

func avancer(delta: float) -> void:
	surfeur.avancer(delta)
	if (surfeur.etat == Surfeur.CHUTE or surfeur.etat == Surfeur.FINI) and surfeur.t_etat > surfeur.fs.reprise_s:
		vague_finie.emit()
		recommencer(surfeur.fs.reprise_t)
	corps.actualiser(delta)
	corps.visible = not surfeur.plonge or surfeur.t_etat < 0.5
	_voir = move_toward(_voir, 1.0 if surfeur.etat == Surfeur.DEBOUT and surfeur.flotte <= 0.0 and surfeur.vol <= 0.0 and forme.age_en(surfeur.z) > 0.2 else 0.0, delta * 4.0)
	var milieu := surfeur.p + Vector3(0, 0.45, 0) + surfeur.n * 0.3
	mats[0].set_shader_parameter("surfeur", Vector4(milieu.x, milieu.y, milieu.z, _voir))
	var ombre := Vector4(surfeur.p.x, 0.0, surfeur.p.z, 0.0)      # en l'air, son ombre sur l'eau dit où il va retomber
	if surfeur.vol > 0.0:
		ombre.w = 1.0
		forme.viser(surfeur.z)
		ombre.y = forme.pt(surfeur._surface(surfeur.p.x)).y
	mats[0].set_shader_parameter("ombre_vol", ombre)
	_maj_sillage(delta)
	var suivi := surfeur.etat == Surfeur.DEBOUT
	# La caméra suit le surfeur ; avant le départ et après la chute, elle reste où elle est.
	var lisse := 1.0 - exp(-fv.suivi * delta)
	if suivi:
		_z_cam = lerpf(_z_cam, surfeur.z - 1.2, lisse) + surfeur.v.z * delta * exp(-0.5 / maxf(surfeur.t_etat, 0.01))
	var H := forme.H
	for m in mats:
		m.set_shader_parameter("temps", forme.temps)
		m.set_shader_parameter("age_s", forme.t)
		m.set_shader_parameter("vie", forme.vie)
		m.set_shader_parameter("creux", forme.creux)
		m.set_shader_parameter("reste", forme.reste)
		m.set_shader_parameter("z_vue", _z_cam)
		m.set_shader_parameter("z_monde", forme.z_monde)
	# Caméra sur l'épaule ; elle recule moins vite que la vague ne grandit : une grosse vague paraît grosse.
	var e: float = fv.camera_base_m + fv.camera_par_m * H
	# Plus il est loin sous la lèvre, plus la caméra passe dans l'axe du tube : le rideau d'eau ne le cache pas.
	var fond := smoothstep(0.25, 1.1, forme.age_en(surfeur.z)) if suivi and surfeur.dans_tube else 0.0
	_tube = lerpf(_tube, fond, 1.0 - exp(-(2.0 if fond > _tube else 0.7) * delta))
	var oeil := Vector3(fv.camera[0], fv.camera[1], fv.camera[2]).lerp(Vector3(fv.camera_tube[0], fv.camera_tube[1], fv.camera_tube[2]), _tube) * e
	oeil.y += 0.06 * sin(forme.temps * 0.9)
	var vise := Vector3(fv.camera_cible[0] * H, fv.camera_cible[1] * H, fv.camera_cible[2] * e)
	if suivi:
		vise = vise.lerp(surfeur.p + Vector3(0, 0.7, -_z_cam), lerpf(0.6, 0.85, _tube))
	_cible = _cible.lerp(vise, lisse)
	camera.look_at_from_position(oeil + Vector3(0, 0, _z_cam), _cible + Vector3(0, 0, _z_cam))
	ciel.position = camera.position
	if surfeur.etat == Surfeur.RAME:
		corps.visible = surfeur.p.x < oeil.x - 1.2   # il arrive de derrière la caméra

## Points déposés dans l'eau : ils sont ensuite emportés vers la crête avec elle.
func _maj_sillage(delta: float) -> void:
	for i in _sillage.size():
		_sillage[i].z += delta
	while _sillage.size() > 39 or (_sillage.size() > 0 and _sillage[-1].z > 2.7):
		_sillage.pop_back()
	_prochain -= delta
	var tete: Array[Vector4] = []
	if surfeur.flotte > 0.0 or surfeur.vol > 0.0:                    # pas de sillage sur la lèvre, et il repart de zéro après
		_sillage.clear()
	elif surfeur.etat <= Surfeur.DEBOUT:
		var force := clampf((surfeur.v - surfeur._eau()).length() / 7.0, 0.0, 1.0) * (1.0 if surfeur.etat == Surfeur.DEBOUT else 0.45)
		force = clampf(force + absf(surfeur.virage) * 0.02, 0.0, 1.2)
		var ici := Vector4(surfeur.z + forme.z_monde, forme.arc(surfeur.u) - forme.c * forme.temps, 0.0, force)
		if _prochain <= 0.0:
			_sillage.push_front(ici)
			_prochain = 0.07
		tete.append(ici)
	var points := PackedVector4Array(tete + _sillage)
	mats[0].set_shader_parameter("n_sillage", mini(points.size(), 40))
	var zones := PackedVector4Array()
	for k in range(0, 40, 8):
		var z := Vector4(INF, INF, -INF, -INF)
		for i in range(k, mini(k + 9, mini(points.size(), 40))):
			var q := points[i]
			z = Vector4(minf(z.x, q.x), minf(z.y, q.y), maxf(z.z, q.x), maxf(z.w, q.y))
		zones.append(z + Vector4(-1.1, -1.1, 1.1, 1.1))      # 1,1 m : demi-largeur du plus vieux sillage, bords déchirés compris
	mats[0].set_shader_parameter("sillage_zones", zones)
	points.resize(40)
	mats[0].set_shader_parameter("sillage", points)
