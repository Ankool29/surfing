## Vue de face : la vague est une vraie nappe 3D (surplomb et tube compris), pilotée par la physique.
## Forme : data/vague3d.bin (tools/generer_vague3d.py), lue par shaders/vague3d.gdshader.
## Cycle : la houle monte, casse au pic, déroule (la caméra suit la cassure), s'éteint, puis la suivante arrive.
class_name VueVague
extends SubViewport

var fv: Dictionary
var camera: Camera3D
var ciel: MeshInstance3D
var mats: Array[ShaderMaterial] = []
var H := 2.2                 # hauteur au déferlement (m)
var periode := 10.0
var v_deroule := 4.0
var t := 0.0                 # secondes depuis le début de la cassure (négatif : la houle monte)
var temps := 0.0
var creux := 1.0             # 1 : tube, 0 : crête qui s'écroule
var _z_monde := 0.0

func _init(config: Dictionary, taille_ecran: Vector2) -> void:
	fv = config
	var h: int = fv.hauteur_px
	size = Vector2i(roundi(h * taille_ecran.x / taille_ecran.y), h)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	t = -fv.montee_s

	var eau: Image = (load("res://art/vague3d/eau.png") as Texture2D).get_image()
	eau.decompress()
	eau.generate_mipmaps()
	var tex_eau := ImageTexture.create_from_image(eau)
	var soleil := Vector3(fv.soleil[0], fv.soleil[1], fv.soleil[2]).normalized()

	var nu: int = fv.points
	var na: int = fv.ages
	var brut := FileAccess.get_file_as_bytes("res://data/vague3d.bin")
	var couches: Array[Image] = []
	var octets := nu * na * 16
	for i in int(fv.formes * fv.plans):
		couches.append(Image.create_from_data(nu, na, false, Image.FORMAT_RGBAF, brut.slice(i * octets, (i + 1) * octets)))
	var formes := Texture2DArray.new()
	formes.create_from_images(couches)

	var nappe := PlaneMesh.new()
	nappe.subdivide_width = nu - 2
	nappe.subdivide_depth = int(fv.mailles_long) - 2
	var m := _ajouter(nappe, "res://shaders/vague3d.gdshader")
	m.set_shader_parameter("formes", formes)
	m.set_shader_parameter("nu", nu)
	m.set_shader_parameter("na", na)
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
		mat.set_shader_parameter("soleil", soleil)

	camera = Camera3D.new()
	camera.fov = fv.champ_deg
	camera.near = 0.1
	camera.far = 4000.0
	add_child(camera)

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
func _gouttes(n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		for coin in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_uv(coin)
			st.set_uv2(Vector2(i + 1, 0))
			st.add_vertex(Vector3.ZERO)
	return st.commit()

## Réglages venus de la physique (HouleSim) et vitesse de déroulement (m/s).
func regler(sim: HouleSim, v: float) -> void:
	H = maxf(sim.H_casse if sim.i_casse >= 0 else sim.H0, 0.3)
	periode = sim.T
	v_deroule = v
	creux = smoothstep(0.3, 0.65, sim.iribarren)   # du glissant au tube bien formé
	var valeurs := {
		"H": H, "v_deroule": v, "tf": sqrt(2.0 * H / 9.81), "c_onde": sqrt(9.81 * maxf(sim.h_casse, 0.3)),
		"casse": 0.0 if sim.type_deferlement == 2 else 1.0,
	}
	for m in mats:
		for nom in valeurs:
			m.set_shader_parameter(nom, valeurs[nom])

func avancer(delta: float) -> void:
	temps += delta
	t += delta
	var ride: float = fv.ride_periodes * periode
	if t > ride + fv.fin_s:
		_z_monde += v_deroule * t
		t = -fv.montee_s
	var vie := lerpf(0.3, 1.0, smoothstep(-fv.montee_s, 0.0, t)) * lerpf(1.0, 0.3, smoothstep(ride, ride + fv.fin_s, t))
	# Départ progressif : la caméra rattrape la cassure en deux secondes.
	var z := v_deroule * (t * smoothstep(0.0, 2.0, t))
	for m in mats:
		m.set_shader_parameter("temps", temps)
		m.set_shader_parameter("age_s", t)
		m.set_shader_parameter("vie", vie)
		m.set_shader_parameter("creux", creux * (1.0 - smoothstep(ride - 1.0, ride + 1.5, t)))   # le tube se referme à la fin
		m.set_shader_parameter("reste", 1.0 - smoothstep(ride + 0.3 * fv.fin_s, ride + fv.fin_s, t))
		m.set_shader_parameter("z_vue", z)
		m.set_shader_parameter("z_monde", _z_monde)
	# Caméra sur l'épaule ; elle recule moins vite que la vague ne grandit : une grosse vague paraît grosse.
	var e: float = fv.camera_base_m + fv.camera_par_m * H
	var oeil := Vector3(fv.camera[0], fv.camera[1], fv.camera[2]) * e
	oeil.y += 0.06 * sin(temps * 0.9)
	var cible := Vector3(fv.camera_cible[0] * H, fv.camera_cible[1] * H, fv.camera_cible[2] * e)
	camera.look_at_from_position(oeil + Vector3(0, 0, z), cible + Vector3(0, 0, z))
	ciel.position = camera.position
