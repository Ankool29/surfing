## Vue de la plage : on observe un spot depuis la dune. Les vagues viennent des champs de SpotSim.
class_name VuePlage
extends SubViewport

var fp: Dictionary
var camera: Camera3D
var ciel: MeshInstance3D
var mats: Array[ShaderMaterial] = []
var temps := 0.0
var regard := 0.0            # −1 à 1, de gauche à droite
var zoom := 0.0              # 0 à l'œil nu, 1 aux jumelles
var _surfeurs: Array[MeshInstance3D] = []
var _spot: SpotSim

func _init(taille_ecran: Vector2) -> void:
	fp = JSON.parse_string(FileAccess.get_file_as_string("res://data/plage.json"))
	var h: int = fp.hauteur_px
	size = Vector2i(roundi(h * taille_ecran.x / taille_ecran.y), h)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var mer := PlaneMesh.new()
	mer.subdivide_width = 260
	mer.subdivide_depth = 420
	_ajouter(mer, "res://shaders/plage_mer.gdshader")
	var terre := PlaneMesh.new()
	terre.subdivide_width = 260
	terre.subdivide_depth = 200
	_ajouter(terre, "res://shaders/plage_terre.gdshader")
	_ajouter(_herbes(int(fp.herbes)), "res://shaders/plage_herbe.gdshader")
	_ajouter(VueVague._gouttes(int(fp.gouttes)), "res://shaders/plage_embruns.gdshader")
	var boite := BoxMesh.new()
	boite.size = Vector3.ONE * 6000.0
	_ajouter(boite, "res://shaders/ciel3d.gdshader")
	ciel = get_child(-1)
	var eau: Image = (load("res://art/vague3d/eau.png") as Texture2D).get_image()
	eau.decompress()
	eau.generate_mipmaps()
	var tex := ImageTexture.create_from_image(eau)
	for m in mats:
		m.set_shader_parameter("eau", tex)
		m.set_shader_parameter("serre", fp.serre_x)
		m.set_shader_parameter("relief", fp.relief)
		m.set_shader_parameter("rivage", fp.rivage_m)
	camera = Camera3D.new()
	camera.near = 0.2
	camera.far = 9000.0
	add_child(camera)
	var corps := CapsuleMesh.new()
	corps.radius = 0.7
	corps.height = 3.2      # un peu grands, pour rester visibles
	var encre := StandardMaterial3D.new()
	encre.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	encre.albedo_color = Color("251b38")
	var blanc := encre.duplicate()
	blanc.albedo_color = Color("fff1d6")
	for i in int(fp.surfeurs):
		var s := MeshInstance3D.new()
		s.mesh = corps
		s.material_override = encre
		add_child(s)
		var planche := MeshInstance3D.new()
		planche.mesh = corps
		planche.material_override = blanc
		planche.rotation = Vector3(PI / 2.0, 0.0, 0.0)
		planche.scale = Vector3(0.45, 1.5, 0.45)
		planche.position = Vector3(0.6, -0.7, 0.0)
		s.add_child(planche)
		_surfeurs.append(s)

func _ajouter(mesh: Mesh, shader: String) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load(shader)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0)
	add_child(mi)
	mats.append(mat)

## Hauteur moyenne de la dune, comme dune() dans plage_terre.gdshader (sans ses irrégularités).
static func _dune(x: float, z: float) -> float:
	return 1.6 + smoothstep(27.0, 50.0, x) * lerpf(6.5, 13.6, smoothstep(2.0, 11.0, absf(z + 1.5)))

## Un triangle par brin ; UV.y = hauteur le long du brin, UV2 = (hasard, longueur).
func _herbes(n: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var touffe := r.randi() % 90
		var a := hash(touffe * 7 + 1) % 1000 / 1000.0
		var b := hash(touffe * 13 + 5) % 1000 / 1000.0
		var p := Vector3(lerpf(42.0, 53.0, a) + r.randfn(0, 0.35), 0.0, lerpf(-34.0, 34.0, b) + r.randfn(0, 0.5))
		p.y = _dune(p.x, p.z) - 0.15
		var l := r.randf_range(0.6, 1.35)
		st.set_uv2(Vector2(r.randf(), l))
		for v in [Vector3(-0.022, 0, 0), Vector3(0.022, 0, 0), Vector3(0, l, 1)]:
			st.set_uv(Vector2(0, v.z))
			st.add_vertex(p + Vector3(0, v.y, v.x))
	return st.commit()

## Les champs d'un spot, prolongés jusqu'au rivage, pour deux petites textures (peut tourner en tâche de fond).
static func champs(spot: SpotSim, fp: Dictionary) -> Array:
	var nz := spot.nz
	var nl := int(fp.rivage_m / spot.dx) + 1
	var a := PackedFloat32Array()
	var b := PackedFloat32Array()
	a.resize(nz * nl * 4)
	b.resize(nz * nl * 4)
	var k0 := spot.sim.omega * spot.sim.omega / SpotSim.G
	var bruit := FastNoiseLite.new()
	bruit.seed = spot.graine
	bruit.frequency = 0.03
	for j in nz:
		var xc := spot.x_casse[j]
		var der := (spot.nx - 1) * nz + j
		# Où commence le haut-fond rocheux sur cette ligne : la terre s'y accroche, quelle que soit la houle.
		var x_roche := 1e6
		for i in spot.nx:
			if spot.h[i * nz + j] < 1.0:
				x_roche = i * spot.dx
				break
		var kf := (spot.phase[der] - spot.phase[der - 4 * nz]) / (4.0 * spot.dx)
		# Après la cassure, les rouleaux filent vers la plage en s'usant, à une allure régulière.
		var ic := int(xc / spot.dx)
		var k_mousse := spot.sim.omega / sqrt(SpotSim.G * maxf(spot.h_casse[j] + spot.H_casse[j], 1.0))
		for l in nl:
			var i := mini(l, spot.nx - 1)
			var x := l * spot.dx
			var ij := i * nz + j
			var o := (l * nz + j) * 4
			var fin := smoothstep(spot.nx * spot.dx, fp.rivage_m, x)        # du bord de la grille au rivage
			var prof := lerpf(spot.h[ij], 0.05, fin)
			a[o] = spot.phase[ij] + (l - i) * spot.dx * kf * (1.0 + 0.8 * fin)
			a[o + 1] = minf(spot.hauteurs[ij], 0.75 * prof + 0.12) if l > i else spot.hauteurs[ij]
			a[o + 2] = maxf(x - (xc if xc >= 0.0 else fp.rivage_m - 32.0), -400.0)
			a[o + 3] = spot._creux(j) if xc >= 0.0 else 0.5
			var apres: float = a[o + 2]
			if xc >= 0.0 and apres > 0.0:
				var ph := lerpf(spot.phase[ic * nz + j], spot.phase[mini(ic + 1, spot.nx - 1) * nz + j], xc / spot.dx - ic)
				a[o] = ph + apres * k_mousse
				a[o + 1] = spot.H_casse[j] * (0.86 * exp(-apres / 85.0) + 0.14) * (1.0 - 0.7 * fin)
			b[o] = prof
			b[o + 2] = k0
			# Terre ferme : la pointe derrière son haut-fond ; quelques têtes de roche sur le récif.
			var loin := x - x_roche
			if spot.famille == 0:
				b[o + 1] = 13.0 * smoothstep(85.0, 200.0, loin)
			elif spot.famille == 1:
				b[o + 1] = 2.6 * smoothstep(0.12, 0.45, bruit.get_noise_2d(x, j * spot.dz)) * smoothstep(110.0, 180.0, loin)
			b[o + 3] = 0.0
	return [a.to_byte_array(), b.to_byte_array(), nz, nl]

## Donne à voir un spot. orientation : angle de la côte (°), qui déplace le soleil.
func regler(spot: SpotSim, c: Array, orientation := 0.0) -> void:
	_spot = spot
	var ta := ImageTexture.create_from_image(Image.create_from_data(c[2], c[3], false, Image.FORMAT_RGBAF, c[0]))
	var tb := ImageTexture.create_from_image(Image.create_from_data(c[2], c[3], false, Image.FORMAT_RGBAF, c[1]))
	var soleil := Vector3(fp.soleil[0], fp.soleil[1], fp.soleil[2]).normalized().rotated(Vector3.UP, deg_to_rad(orientation))
	regard = 0.45 * spot.cote if spot.famille == 0 else 0.0
	zoom = 0.0
	var nz := spot.nz
	var v := Vector2.from_angle(deg_to_rad(spot.vent.direction)) * spot.vent.force
	for m in mats:
		m.set_shader_parameter("champ", ta)
		m.set_shader_parameter("soleil", soleil)
		m.set_shader_parameter("fond", tb)
		m.set_shader_parameter("periode", spot.sim.T)
		m.set_shader_parameter("vent", v)
		m.set_shader_parameter("clapot", VueVague.clapot_de(v))
	# Les surfeurs attendent au pic, un peu au large de la cassure.
	for i in _surfeurs.size():
		var s := _surfeurs[i]
		s.visible = spot.rides.size() > 0
		if s.visible:
			var j: int = clampi(int(spot.rides[0].debut) + (i * 5) % 7 - 3, 0, nz - 1)
			s.position = Vector3((spot.x_casse[j] - 14.0 - (i * 7) % 11 - fp.rivage_m) * fp.serre_x, 0.0, (j - 0.5 * (nz - 1)) * spot.dz + (i * 3) % 5)

func avancer(delta: float) -> void:
	temps += delta
	for m in mats:
		m.set_shader_parameter("temps", temps)
	camera.fov = lerpf(fp.champ_deg, fp.champ_jumelles_deg, zoom)
	mats[3].set_shader_parameter("grain", lerpf(0.32, 0.15, zoom))
	camera.position = Vector3(fp.oeil[0], fp.oeil[1], 0.0)
	camera.rotation = Vector3(-deg_to_rad(lerpf(fp.plongee_deg, 3.9, zoom)), PI / 2.0 - regard * deg_to_rad(fp.panoramique_deg), 0.0)
	ciel.position = camera.position
	for s in _surfeurs:
		if s.visible:
			s.position.y = _hauteur(s.position) * fp.relief + 0.9

## Hauteur de l'eau sous un surfeur, comme dans plage_champ.gdshaderinc (sans les irrégularités).
func _hauteur(p: Vector3) -> float:
	var i := clampi(int((p.x / fp.serre_x + fp.rivage_m) / _spot.dx), 0, _spot.nx - 1)
	var j := clampi(int(p.z / _spot.dz + 0.5 * (_spot.nz - 1)), 0, _spot.nz - 1)
	var ij := i * _spot.nz + j
	var psi := wrapf(_spot.phase[ij] - TAU * temps / _spot.sim.T, -PI, PI)
	var L := minf(sqrt(9.81 * (_spot.h[ij] + _spot.hauteurs[ij])), 1.56 * _spot.sim.T) * _spot.sim.T
	return _spot.hauteurs[ij] * exp(-pow(psi / TAU / 0.13, 2.0)) if L > 0.0 else 0.0
