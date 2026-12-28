## Vue de la plage, à la première personne : on marche où l'on veut et on tourne la tête librement. Les vagues viennent des champs de SpotSim.
class_name VuePlage
extends SubViewport

signal pas_fait               # un pied touche le sable

var fp: Dictionary
var camera: Camera3D
var ciel: MeshInstance3D
var mats: Array[ShaderMaterial] = []
var vagues: MultiMeshInstance3D   # les vraies vagues 3D, une instance par crête suivie
var mat_vague: ShaderMaterial
var ligne := PackedFloat32Array()   # par rangée : phase, place, hauteur, creux ; puis casse (pour le son)
var periode := 12.0
var serie := Series.unie()          # taille de chaque vague, dans l'ordre d'arrivée
var _embruns: MeshInstance3D
var _herbe: MeshInstance3D
var _palmiers: MeshInstance3D
var _pins: MeshInstance3D
var _objets: MeshInstance3D  # ganivelles, poste de secours
var _crete_dune := 1.0
var _pays := -1
var temps := 0.0
var pos := Vector2.ZERO      # où l'on est (x, z à l'écran ; 0 : le bord de l'eau, x > 0 : vers la dune)
var cap := PI / 2.0          # radians : PI / 2 face au large, plus : vers la gauche
var tangage := 0.0           # radians, > 0 vers le ciel
var marche := Vector2.ZERO   # demandée par le pouce : x à droite, y en avant, longueur 1 au plus
var jumelles := false
var _zoom := 0.0             # 0 à l'œil nu, 1 aux jumelles
var _v := Vector2.ZERO       # m/s, le long de x et z
var _terre := PackedFloat32Array()   # hauteur de roche, rangée du sable
var _bruit: Image
var _surfeurs: Array[Node3D] = []
var _spot: SpotSim
var allure := 0.0            # m/s
var _foulee := 0.0           # nombre de pas faits
var _balance := 0.0
var _rivage := 600.0         # ligne d'eau, en mètres depuis le large de la grille
var _cible := Vector2.ZERO   # ce que l'on regarde (x, z à l'écran) : le premier tiers de la vague

func _init(taille_ecran: Vector2) -> void:
	fp = JSON.parse_string(FileAccess.get_file_as_string("res://data/plage.json"))
	var h: int = fp.hauteur_px
	size = Vector2i(roundi(h * taille_ecran.x / taille_ecran.y), h)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var eau: Image = (load("res://art/vague3d/eau.png") as Texture2D).get_image()
	eau.decompress()
	eau.generate_mipmaps()
	_bruit = eau
	var mer := PlaneMesh.new()
	mer.subdivide_width = 110
	mer.subdivide_depth = 400
	_ajouter(mer, "res://shaders/plage_mer.gdshader")
	var terre := PlaneMesh.new()
	terre.subdivide_width = 250
	terre.subdivide_depth = 140
	_ajouter(terre, "res://shaders/plage_terre.gdshader")
	_ajouter(null, "res://shaders/plage_herbe.gdshader")
	_herbe = get_child(-1)
	_ajouter(VueVague._gouttes(int(fp.gouttes)), "res://shaders/plage_embruns.gdshader")
	_embruns = get_child(-1)
	_creer_vagues()
	var boite := BoxMesh.new()
	boite.size = Vector3.ONE * 6000.0
	_ajouter(boite, "res://shaders/ciel3d.gdshader")
	ciel = get_child(-1)
	_ajouter(null, "res://shaders/plage_palmiers.gdshader")
	_palmiers = get_child(-1)
	_ajouter(null, "res://shaders/plage_pins.gdshader")
	_pins = get_child(-1)
	_ajouter(null, "res://shaders/plage_objets.gdshader")
	_objets = get_child(-1)
	var tex := ImageTexture.create_from_image(eau)
	for m in mats:
		m.set_shader_parameter("eau", tex)
		m.set_shader_parameter("serre", fp.serre_x)
		m.set_shader_parameter("serre_z", fp.serre_z)
		m.set_shader_parameter("relief", fp.relief)
	camera = Camera3D.new()
	camera.near = 0.2
	camera.far = 9000.0
	add_child(camera)
	for i in int(fp.surfeurs):
		_surfeurs.append(_assis(i))

## Un surfeur assis sur sa planche, face au large ; un peu grand, pour rester visible.
func _assis(i: int) -> Node3D:
	var s := Node3D.new()
	s.scale = Vector3.ONE * 1.6
	add_child(s)
	var noir := Color("1f2036")
	var peau: Color = [Color("d99a6c"), Color("8a5638"), Color("f0b98c")][i % 3]
	var cheveux: Color = [Color("2a1b1c"), Color("d8a44a"), Color("5a3222")][(i / 2) % 3]
	var planche: Color = [Color("f7f1e0"), Color("f2c14e"), Color("e8683f"), Color("6fc3b8")][i % 4]
	# couleur, position, taille, rotation (degrés) : des boules et des gélules étirées
	for m: Array in [
			[planche, Vector3(-0.35, 0.03, 0), Vector3(0.24, 1.15, 0.06), Vector3(0, 0, 76)],
			[noir, Vector3(-0.17, 0.16, 0.17), Vector3(0.09, 0.26, 0.09), Vector3(35, 0, 100)],
			[noir, Vector3(-0.17, 0.16, -0.17), Vector3(0.09, 0.26, 0.09), Vector3(-35, 0, 100)],
			[noir, Vector3(0.0, 0.42, 0), Vector3(0.15, 0.36, 0.20), Vector3(0, 0, 8)],
			[noir, Vector3(-0.10, 0.44, 0.22), Vector3(0.06, 0.28, 0.06), Vector3(0, 0, -25)],
			[noir, Vector3(-0.10, 0.44, -0.22), Vector3(0.06, 0.28, 0.06), Vector3(0, 0, -25)],
			[peau, Vector3(-0.07, 0.88, 0), Vector3(0.12, 0.15, 0.12), Vector3.ZERO],
			[cheveux, Vector3(-0.04, 0.92, 0), Vector3(0.135, 0.14, 0.135), Vector3.ZERO]]:
		var boule := SphereMesh.new()
		boule.radial_segments = 10
		boule.rings = 6
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = m[0]
		boule.material = mat
		var n := MeshInstance3D.new()
		n.mesh = boule
		n.position = m[1]
		n.scale = m[2] * 2.0
		n.rotation_degrees = m[3]
		s.add_child(n)
	return s

## La vague surfée (même forme, même eau, avec sa lèvre), répétée pour chaque crête du spot.
func _creer_vagues() -> void:
	var fv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vague.json"))
	mat_vague = ShaderMaterial.new()
	mat_vague.shader = load("res://shaders/vague3d.gdshader")
	mat_vague.set_shader_parameter("plage", true)
	mat_vague.set_shader_parameter("formes", VueVague.lire_formes(fv))
	mat_vague.set_shader_parameter("nu", int(fv.points))
	mat_vague.set_shader_parameter("na", int(fv.ages))
	mat_vague.set_shader_parameter("ages", Vector2(fv.age_min, fv.age_max))
	mat_vague.set_shader_parameter("brume", 700.0)
	mat_vague.set_shader_parameter("grain", 0.6)
	var bande := PlaneMesh.new()
	bande.subdivide_width = int(fp.mailles[0]) - 2
	bande.subdivide_depth = int(fp.mailles[1]) - 2
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bande
	vagues = MultiMeshInstance3D.new()
	vagues.multimesh = mm
	vagues.material_override = mat_vague
	vagues.custom_aabb = AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0)
	add_child(vagues)
	mats.append(mat_vague)

func _ajouter(mesh: Mesh, shader: String) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load(shader)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0)
	add_child(mi)
	mats.append(mat)

## Relief sous nos pieds : même calcul que dune() dans plage_terre.gdshader.
func _dune(x: float, z: float) -> float:
	var n := _lis_bruit(z * 0.009, x * 0.012) - 0.5
	var crete := lerpf(7.5, 14.0, smoothstep(0.35, 0.65, _lis_bruit(z * 0.0035 + 0.2, 0.71))) * _crete_dune
	return 1.6 * smoothstep(-1.0, 30.0, x) - 0.6 * smoothstep(3.0, -12.0, x) \
		+ smoothstep(27.0 + n * 7.0, 50.0 + n * 6.0, x) * crete \
		+ smoothstep(24.0, 40.0, x) * (_lis_bruit(z * 0.021, x * 0.021) - 0.5) * 2.6 \
		- smoothstep(54.0, 78.0, x) * crete * 0.45

## Canal A de la texture d'eau, lissé et répété comme le fait le shader.
func _lis_bruit(u: float, v: float) -> float:
	var t := _bruit.get_size()
	var p := Vector2(u, v) * Vector2(t) - Vector2(0.5, 0.5)
	var i := Vector2i(p.floor())
	var f := p - p.floor()
	var c := func(dx: int, dy: int) -> float: return _bruit.get_pixel(posmod(i.x + dx, t.x), posmod(i.y + dy, t.y)).a
	return lerpf(lerpf(c.call(0, 0), c.call(1, 0), f.x), lerpf(c.call(0, 1), c.call(1, 1), f.x), f.y)

## Un triangle par brin ; UV.y = hauteur le long du brin, UV2 = (hasard, longueur).
func _herbes(n: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var touffe := r.randi() % 420
		var a := hash(touffe * 7 + 1) % 1000 / 1000.0
		var b := hash(touffe * 13 + 5) % 1000 / 1000.0
		var p := Vector3(lerpf(39.0, 72.0, a * a) + r.randfn(0, 0.45), 0.0, lerpf(-170.0, 170.0, b) + r.randfn(0, 0.6))
		p.y = _dune(p.x, p.z) - 0.15
		var l := r.randf_range(0.6, 1.35)
		st.set_uv2(Vector2(r.randf(), l))
		for v in [Vector3(-0.022, 0, 0), Vector3(0.022, 0, 0), Vector3(0, l, 1)]:
			st.set_uv(Vector2(0, v.z))
			st.add_vertex(p + Vector3(0, v.y, v.x))
	return st.commit()

## Le décor de la région : dune, plantes, ouvrages (« pays » dans data/plage.json).
func _planter() -> void:
	_pays = Ambiance.pays
	var d: Dictionary = fp.pays[Ambiance.PAYS[_pays]]
	_crete_dune = d.dune
	for m in mats:
		m.set_shader_parameter("pays", _pays)
		m.set_shader_parameter("crete_dune", _crete_dune)
	_herbe.mesh = _herbes(int(d.herbes)) if d.herbes > 0 else null
	_palmiers.mesh = _cocotiers(int(d.palmiers), d.palmier) if d.palmiers > 0 else null
	_pins.mesh = _pinede(int(d.pins)) if d.pins > 0 else null
	_objets.mesh = _ganivelles() if _pays == Ambiance.LANDES else (_poste() if _pays == Ambiance.CALIFORNIE else null)

## Des pins derrière la dune. Boules d'aiguilles : un carré chacune, tourné vers l'œil par le shader.
func _pinede(n: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var pied := Vector3(lerpf(64.0, 98.0, sqrt(r.randf())), 0.0, r.randf_range(-190.0, 190.0))
		pied.y = _dune(pied.x, pied.z) - 0.4
		var haut := r.randf_range(12.0, 19.0)
		var penche := Vector3(r.randf_range(0.0, 3.5), haut, r.randfn(0.0, 1.0))        # couchés par le vent de mer
		var axe := func(t: float) -> Vector3: return pied + Vector3(penche.x * t * t, penche.y * t, penche.z * t * t)
		for k in 4:
			for c in 5:
				for q: Array in [[k, c], [k + 1, c], [k + 1, c + 1], [k, c], [k + 1, c + 1], [k, c + 1]]:
					var t: float = q[0] / 4.0
					var a: float = q[1] * TAU / 5.0
					var nor := Vector3(cos(a), 0.0, sin(a))
					st.set_color(Color(0.0, i / float(n), t))
					st.set_uv(Vector2(t, a))
					st.set_uv2(Vector2.ZERO)
					st.set_normal(nor)
					st.add_vertex(axe.call(t) + nor * lerpf(0.34, 0.12, t))
		var tete: Vector3 = axe.call(1.0)
		var ampleur := haut * r.randf_range(0.20, 0.27)
		for b in 9:
			var a := b * 2.4 + r.randf()
			var e := sqrt(b / 9.0) * ampleur
			var centre := tete + Vector3(cos(a) * e, r.randf_range(-0.6, 0.9) - e * 0.30, sin(a) * e)
			var rayon := ampleur * r.randf_range(0.42, 0.62)
			var hasard := r.randf()
			for coin: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				st.set_color(Color(1.0, hasard, 1.0))
				st.set_uv(coin * 1.3)
				st.set_uv2(Vector2(rayon, 0.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(centre)
	return st.commit()

## Une boîte entre deux points, d'épaisseur e. genre : 0 bois, 0.5 peinture, 1 blanc.
static func _poutre(st: SurfaceTool, a: Vector3, b: Vector3, e: Vector2, genre: float, usure := 0.6) -> void:
	var y := (b - a).normalized()
	var x := (Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3(1, 0, 0)).cross(y).normalized()
	var z := x.cross(y)
	st.set_color(Color(genre, usure, 0.0))
	for f: Array in [[x, z, e.x, e.y], [-x, z, e.x, e.y], [z, x, e.y, e.x], [-z, x, e.y, e.x]]:
		st.set_normal(f[0])
		var c: Vector3 = f[0] * f[2] * 0.5
		var l: Vector3 = f[1] * f[3] * 0.5
		for p: Vector3 in [a + c - l, a + c + l, b + c + l, a + c - l, b + c + l, b + c - l]:
			st.add_vertex(p)
	for f: Array in [[a, -y], [b, y]]:
		st.set_normal(f[1])
		var u: Vector3 = x * e.x * 0.5
		var v: Vector3 = z * e.y * 0.5
		for p: Vector3 in [-u - v, u - v, u + v, -u - v, u + v, -u + v]:
			st.add_vertex(f[0] + p)

## Clôtures de lattes de châtaignier au pied de la dune : elles retiennent le sable.
const PASSAGES := [Vector2(-150, -62), Vector2(-52, 34), Vector2(44, 150)]       # bouts des clôtures : on passe entre deux

static func _x_ganivelle(z: float) -> float:
	return 33.0 + 2.2 * sin(z * 0.045)

func _ganivelles() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bout: Vector2 in PASSAGES:
		var z := bout.x
		while z < bout.y:
			var x := _x_ganivelle(z)
			var sol := _dune(x, z)
			var gros := fmod(z - bout.x, 3.0) < 0.19
			var h := r.randf_range(1.35, 1.55) if gros else r.randf_range(0.95, 1.2)
			_poutre(st, Vector3(x, sol - 0.2, z), Vector3(x + r.randfn(0.0, 0.05), sol + h, z + r.randfn(0.0, 0.05)), Vector2(0.05, 0.13 if gros else 0.07), 0.0, r.randf())
			z += 0.19
	return st.commit()

## Poste de secours : cabane peinte sur pilotis, rampe, toit débordant.
const POSTES := [-78.0, 62.0]

func _poste() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z0: float in POSTES:
		var o := Vector3(24.0, 0.0, z0)
		o.y = _dune(o.x, o.z)
		for x: float in [-1.5, 1.5]:
			for z: float in [-1.4, 1.4]:
				_poutre(st, o + Vector3(x, -0.6, z), o + Vector3(x, 1.7, z), Vector2(0.18, 0.18), 0.0)
			_poutre(st, o + Vector3(x, 0.0, -1.4), o + Vector3(x, 1.6, 1.4), Vector2(0.09, 0.09), 0.0)
		_poutre(st, o + Vector3(-2.3, 1.75, 0), o + Vector3(2.0, 1.75, 0), Vector2(0.14, 3.8), 0.0, 0.9)
		_poutre(st, o + Vector3(0.45, 1.82, 0), o + Vector3(0.45, 4.0, 0), Vector2(2.4, 2.7), 0.5)
		_poutre(st, o + Vector3(-0.78, 2.75, 0), o + Vector3(-0.78, 3.55, 0), Vector2(0.10, 1.9), 0.0, 0.0)      # fenêtre vers la mer
		_poutre(st, o + Vector3(-1.5, 4.0, 0), o + Vector3(2.2, 4.35, 0), Vector2(0.13, 3.5), 1.0)
		for z: float in [-1.8, 1.8]:
			_poutre(st, o + Vector3(-2.25, 2.7, z), o + Vector3(-0.8, 2.7, z), Vector2(0.08, 0.08), 1.0)
		_poutre(st, o + Vector3(-2.25, 2.7, -1.8), o + Vector3(-2.25, 2.7, 1.8), Vector2(0.08, 0.08), 1.0)
		for z: float in [-1.8, 0.0, 1.8]:
			_poutre(st, o + Vector3(-2.25, 1.75, z), o + Vector3(-2.25, 2.7, z), Vector2(0.08, 0.08), 1.0)
		_poutre(st, o + Vector3(-1.4, 1.7, 1.9), o + Vector3(-1.4, -0.1, 6.2), Vector2(0.10, 1.1), 0.0, 0.9)      # rampe
	return st.commit()

## Des cocotiers par bouquets, penchés vers la mer. UV : le long, en travers ; couleur : palme ou tronc, hasard, hauteur dans l'arbre.
## forme : hauteurs, penchant et longueur des palmes ; courtes et sur un grand tronc droit, ce sont des palmiers de Californie.
func _cocotiers(n: int, forme: Dictionary) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var touffe := (i / 3) * 3
		var z := lerpf(-165.0, 165.0, (touffe + 1.5) / n) + r.randfn(0.0, 5.0)
		var pied := Vector3(r.randf_range(forme.place[0], forme.place[1]), 0.0, z)
		pied.y = _dune(pied.x, pied.z) - 0.3
		var haut := r.randf_range(forme.haut[0], forme.haut[1])
		var penche := Vector3(-r.randf_range(1.0, 5.5) * forme.penche, haut, r.randfn(0.0, 1.8) * forme.penche)
		var axe := func(t: float) -> Vector3: return pied + Vector3(penche.x * t * t, penche.y * t, penche.z * t * t)
		for k in 7:
			for c in 5:
				var coins := []
				for q: Array in [[k, c], [k + 1, c], [k + 1, c + 1], [k, c], [k + 1, c + 1], [k, c + 1]]:
					var t: float = q[0] / 7.0
					var a: float = q[1] * TAU / 5.0
					var nor := Vector3(cos(a), 0.0, sin(a))
					st.set_color(Color(0.0, i / float(n), t))
					st.set_uv(Vector2(t, a))
					st.set_normal(nor)
					st.add_vertex(axe.call(t) + nor * (lerpf(0.26, 0.13, t) + 0.16 * exp(-t * 14.0)))
		var tete: Vector3 = axe.call(1.0)
		var palmes := r.randi_range(11, 14)
		for p in palmes:
			var az := p * TAU / palmes * 2.4 + r.randf_range(-0.25, 0.25)
			var leve := r.randf_range(-0.35, 0.95)
			var longueur := r.randf_range(forme.palmes[0], forme.palmes[1])
			var dir := Vector3(cos(az), 0.0, sin(az))
			var cote := Vector3(-dir.z, 0.0, dir.x)
			var hasard := r.randf() * (0.85 if leve > -0.1 else 1.0)
			var nerf := func(t: float) -> Vector3: return tete + dir * longueur * (t * (1.0 - 0.22 * t)) + Vector3.UP * longueur * (leve * t * 0.8 - 0.75 * t * t)
			for k in 6:
				for s: float in [-1.0, 1.0]:
					for q: Array in [[k, 0.0], [k + 1, 0.0], [k + 1, s], [k, 0.0], [k + 1, s], [k, s]]:
						var t: float = q[0] / 6.0
						var w: float = q[1]
						st.set_color(Color(1.0, hasard, 1.0))
						st.set_uv(Vector2(t, w))
						st.set_normal((Vector3.UP + cote * w * 0.7 - dir * 0.3).normalized())
						st.add_vertex(nerf.call(t) + cote * w * 0.62 - Vector3.UP * absf(w) * 0.34)
	return st.commit()

## Les champs d'un spot, prolongés jusqu'au rivage, pour deux petites textures (peut tourner en tâche de fond).
static func champs(spot: SpotSim, fp: Dictionary) -> Array:
	var nz := spot.nz
	# Le rivage est tout près de la fin de la vague : on voit casser de près.
	var rivage: float = fp.rivage_m
	var fond_x := 0.0
	if spot.rides.size() > 0:
		for r in spot.rides:
			fond_x = maxf(fond_x, maxf(spot.x_casse[r.debut], spot.x_casse[r.fin]))
	else:
		var n := 0
		for x in spot.x_casse:
			if x >= 0.0:
				fond_x += x
				n += 1
		fond_x = fond_x / n if n > 0 else 360.0
	rivage = clampf(fond_x + fp.recul_m, 300.0, fp.rivage_m)
	var nl := int(rivage / spot.dx) + 1
	var a := PackedFloat32Array()
	var b := PackedFloat32Array()
	a.resize(nz * nl * 4)
	b.resize(nz * nl * 4)
	var k0 := spot.sim.omega * spot.sim.omega / SpotSim.G
	var bruit := FastNoiseLite.new()
	bruit.seed = spot.graine
	bruit.frequency = 0.03
	# Ligne suivie par la vague 3D : la cassure, prolongée là où rien ne casse, sans marche d'une ligne à l'autre.
	var suivi: Array[Vector4] = []           # x, hauteur, creux, casse
	var vivante := false
	for j in nz:
		var ok := spot.x_casse[j] >= 0.0
		vivante = vivante or ok
		suivi.append(Vector4(spot.x_casse[j], spot.H_casse[j], spot._creux(j), 1.0) if ok else Vector4(-1, 0, 0, 0))
	if vivante:
		for sens in [1, -1]:                 # chaque trou se remplit depuis ses deux bords
			var j := 0 if sens > 0 else nz - 1
			var dernier := Vector4(-1, 0, 0, 0)
			while j >= 0 and j < nz:
				if suivi[j].w == 1.0:
					dernier = suivi[j]
				elif dernier.x >= 0.0:
					var mien := Vector4(dernier.x, dernier.y, dernier.z, 0.0)
					suivi[j] = mien if suivi[j].x < 0.0 else suivi[j].lerp(mien, 0.5)
				j += sens
		for _p in 10:
			var d := suivi.duplicate()
			for j in range(1, nz - 1):
				suivi[j] = d[j - 1] * 0.25 + d[j] * 0.5 + d[j + 1] * 0.25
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
			var fin := smoothstep(rivage - 45.0, rivage, x)        # l'eau s'amincit au bord
			var prof := lerpf(spot.h[ij], 0.05, fin)
			a[o] = spot.phase[ij] + (l - i) * spot.dx * kf * (1.0 + 0.8 * fin)
			a[o + 1] = minf(spot.hauteurs[ij], 0.75 * prof + 0.12) if l > i else spot.hauteurs[ij]
			a[o + 2] = maxf(x - (xc if xc >= 0.0 else rivage - 25.0), -90.0)
			a[o + 3] = spot._creux(j) if xc >= 0.0 else 0.5
			var apres: float = a[o + 2]
			if xc >= 0.0 and apres > 0.0:
				var ph := lerpf(spot.phase[ic * nz + j], spot.phase[mini(ic + 1, spot.nx - 1) * nz + j], xc / spot.dx - ic)
				a[o] = ph + apres * k_mousse
				a[o + 1] = spot.H_casse[j] * (0.90 * exp(-apres / 48.0) + 0.10) * (1.0 - 0.7 * fin)
			a[o + 1] *= 1.0 - 0.88 * smoothstep(rivage - 88.0, rivage - 35.0, x)    # rien de haut n'arrive jusqu'à nous
			b[o] = prof
			b[o + 2] = k0
			# Terre ferme : la pointe derrière son haut-fond ; quelques têtes de roche sur le récif.
			var loin := x - x_roche
			if spot.famille == 0:
				b[o + 1] = 13.0 * smoothstep(85.0, 200.0, loin)
			elif spot.famille == SpotSim.REEL:
				b[o + 1] = _solide(spot, x + _recul_terre(spot, rivage) * smoothstep(rivage - 95.0, rivage, x), j)
			elif spot.famille == 1:
				b[o + 1] = 1.5 * smoothstep(0.16, 0.5, bruit.get_noise_2d(x, j * spot.dz)) * smoothstep(110.0, 180.0, loin)
			b[o + 3] = x - suivi[j].x if vivante else -999.0
	# Raccords doux le long de la plage : pas de déchirure là où la ligne de cassure saute.
	for _p in 3:
		var d := a.duplicate()
		for l in nl:
			for j in range(1, nz - 1):
				var o := (l * nz + j) * 4
				for c in 3:
					a[o + c] = 0.25 * d[o + c - 4] + 0.5 * d[o + c] + 0.25 * d[o + c + 4]
	# Pour la vague 3D : où est chaque crête selon sa phase, et où et quand elle casse, ligne par ligne.
	var p_min := INF
	var p_max := -INF
	for j in nz:
		p_min = minf(p_min, a[j * 4])
		p_max = maxf(p_max, a[((nl - 1) * nz + j) * 4])
	const NP := 320
	var crete := PackedFloat32Array()
	crete.resize(nz * NP)
	var ligne := PackedFloat32Array()
	var c_min := INF
	var c_max := -INF
	for j in nz:
		var l := 0
		for p in NP:
			var phi := lerpf(p_min, p_max, p / (NP - 1.0))
			while l < nl - 2 and a[((l + 1) * nz + j) * 4] < phi:
				l += 1
			var p0 := a[(l * nz + j) * 4]
			var p1 := a[((l + 1) * nz + j) * 4]
			crete[p * nz + j] = (l + clampf((phi - p0) / maxf(p1 - p0, 1e-4), -20.0, 20.0)) * spot.dx
		var xc := maxf(suivi[j].x, 0.0) / spot.dx
		var lc := clampi(int(xc), 0, nl - 2)
		var phi_c := lerpf(a[(lc * nz + j) * 4], a[((lc + 1) * nz + j) * 4], xc - lc)
		ligne.append_array([phi_c, xc * spot.dx, suivi[j].y, suivi[j].z])
		if vivante:
			c_min = minf(c_min, phi_c)
			c_max = maxf(c_max, phi_c)
	for j in nz:
		ligne.append_array([suivi[j].w, 0.0, 0.0, 0.0])
	return [a.to_byte_array(), b.to_byte_array(), nz, nl, rivage, crete.to_byte_array(), ligne.to_byte_array(), NP, Vector2(p_min, p_max), Vector2(c_min, c_max),
		Cote.relief(spot.reel.releve) if spot.famille == SpotSim.REEL else PackedByteArray()]

## Relief solide d'un vrai spot, au-dessus de la mer du jour, au point x (mètres de la grille) et à la rangée j.
static func _solide(spot: SpotSim, x: float, j: float) -> float:
	var f: Dictionary = spot.reel.releve
	return maxf(Cote.valeur(f.solide, f, spot.reel.u0 + x / f.pas, spot.reel.v0 + j * spot.dz / f.pas) - f.niveau, 0.0)

## La plage du jeu commence juste après la cassure ; la vraie, plus loin : la terre est ramenée d'autant.
static func _recul_terre(spot: SpotSim, rivage: float) -> float:
	return (spot.nx - 15) * spot.dx - rivage

## Donne à voir un spot. orientation : angle de la côte (°), qui déplace le soleil.
func regler(spot: SpotSim, c: Array, orientation := 0.0, tailles := Series.unie()) -> void:
	serie = tailles
	_spot = spot
	if _pays != Ambiance.pays:
		_planter()
	ligne = c[6] if c[6] is PackedFloat32Array else (c[6] as PackedByteArray).to_float32_array()
	periode = spot.sim.T
	var ta := ImageTexture.create_from_image(Image.create_from_data(c[2], c[3], false, Image.FORMAT_RGBAF, c[0]))
	var tb := ImageTexture.create_from_image(Image.create_from_data(c[2], c[3], false, Image.FORMAT_RGBAF, c[1]))
	var soleil := Ambiance.soleil(fp.soleil).rotated(Vector3.UP, deg_to_rad(orientation))
	var nz := spot.nz
	# On se place un peu plus loin que la fin de la vague, et on la regarde venir.
	_rivage = c[4]
	var place := 0.5 * (nz - 1)
	_cible = Vector2(-0.5 * _rivage * fp.serre_x * 0.5, 0.0)
	if spot.rides.size() > 0:
		var r := spot.rides[0]
		var j := int(lerpf(r.debut, r.fin, 0.5))
		place = lerpf(r.debut, r.fin, 0.8) + r.sens * fp.ecart_m / spot.dz
		_cible = Vector2((spot.x_casse[j] - _rivage) * fp.serre_x, (j - 0.5 * (nz - 1)) * spot.dz * fp.serre_z)
	var fond: PackedFloat32Array = (c[1] as PackedByteArray).to_float32_array()
	_terre.resize(nz)
	for j in nz:
		_terre[j] = fond[fond.size() - (nz - j) * 4 + 1]
	# Au bord de l'eau, tourné vers la vague ; un peu plus loin si la place est prise par les rochers.
	pos = Vector2(9.0, clampf((place - 0.5 * (nz - 1)) * spot.dz * fp.serre_z, -fp.marche_m, fp.marche_m))
	for k in range(1, 280):
		if permis(pos):
			break
		pos.y = clampf(pos.y + (k if k % 2 else -k), -fp.marche_m, fp.marche_m)
	cap = atan2(pos.x - _cible.x, pos.y - _cible.y)
	tangage = -deg_to_rad(fp.regard.plongee)
	marche = Vector2.ZERO
	_v = Vector2.ZERO
	jumelles = false
	_zoom = 0.0
	var v := Vector2.from_angle(deg_to_rad(spot.vent.direction)) * spot.vent.force
	mats[1].set_shader_parameter("reel", spot.famille == SpotSim.REEL)
	if spot.famille == SpotSim.REEL:
		var f: Dictionary = spot.reel.releve
		mats[1].set_shader_parameter("relief_reel", ImageTexture.create_from_image(Image.create_from_data(f.nz, f.nx, false, Image.FORMAT_RF, c[10])))
		mats[1].set_shader_parameter("place_reel", Vector4(spot.reel.u0, spot.reel.v0, 1.0 / f.pas, _recul_terre(spot, _rivage)))
	for m in mats:
		m.set_shader_parameter("champ", ta)
		m.set_shader_parameter("rivage", _rivage)
		m.set_shader_parameter("soleil", soleil)
		m.set_shader_parameter("fond", tb)
		m.set_shader_parameter("periode", spot.sim.T)
		m.set_shader_parameter("serie", serie)
		m.set_shader_parameter("vent", v)
		m.set_shader_parameter("clapot", VueVague.clapot_de(v))
	var suivies: Vector2 = c[9]
	vagues.visible = suivies.x < suivies.y
	_embruns.visible = vagues.visible
	if vagues.visible:
		var premiere := floorf((suivies.x - 7.0) / TAU)
		vagues.multimesh.instance_count = clampi(int(ceilf((suivies.y + 7.0) / TAU) - premiere), 1, 12)
		for i in vagues.multimesh.instance_count:
			vagues.multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		var H: float = spot.rides[0].H if spot.rides.size() > 0 else spot.sim.H0
		var t_crete := ImageTexture.create_from_image(Image.create_from_data(nz, c[7], false, Image.FORMAT_RF, c[5]))
		var t_ligne := ImageTexture.create_from_image(Image.create_from_data(nz, 2, false, Image.FORMAT_RGBAF, c[6]))
		for m: ShaderMaterial in [mat_vague, _embruns.material_override]:
			m.set_shader_parameter("crete", t_crete)
			m.set_shader_parameter("ligne", t_ligne)
			m.set_shader_parameter("phases", c[8])
			m.set_shader_parameter("omega", TAU / spot.sim.T)
		mat_vague.set_shader_parameter("premiere", premiere)
		mat_vague.set_shader_parameter("echelle", Vector4(fp.serre_x, fp.serre_z, fp.relief, _rivage))
		mat_vague.set_shader_parameter("H", H * fp.relief)
		# Lèvre ralentie : la plage est resserrée et la vague agrandie, le tube garde ainsi sa longueur.
		mat_vague.set_shader_parameter("tf", sqrt(2.0 * H / SpotSim.G) * fp.ralenti_levre)
		mat_vague.set_shader_parameter("huile", 1.0 - smoothstep(0.5, 3.0, spot.vent.force))
	# Les surfeurs attendent au large du pic, là où la houle n'est pas encore dessinée par la vague 3D.
	for i in _surfeurs.size():
		var s := _surfeurs[i]
		s.visible = spot.rides.size() > 0
		if s.visible:
			var j: int = clampi(int(spot.rides[0].debut) + (i * 5) % 7 - 3, 0, nz - 1)
			s.position = Vector3((spot.x_casse[j] - 68.0 - (i * 7) % 11 - _rivage) * fp.serre_x, 0.0, (j - 0.5 * (nz - 1)) * spot.dz * fp.serre_z + (i * 7) % 23 - 11)

## A-t-on le droit d'être là : de l'eau aux chevilles jusqu'en haut de la dune, sans entrer dans les rochers.
func permis(q: Vector2) -> bool:
	if q.x < fp.pas.large[0] or q.x > fp.pas.large[1] or absf(q.y) > fp.marche_m:
		return false
	if _pays == Ambiance.LANDES and absf(q.x - _x_ganivelle(q.y)) < 0.8 and PASSAGES.any(func(b: Vector2) -> bool: return q.y > b.x - 0.5 and q.y < b.y + 0.5):
		return false
	if _pays == Ambiance.CALIFORNIE and POSTES.any(func(z: float) -> bool: return absf(q.x - 24.0) < 3.0 and q.y > z - 2.6 and q.y < z + 6.6):
		return false
	if _spot.famille == SpotSim.REEL:         # vrais rochers : on regarde tout autour, et surtout vers la terre
		var x: float = q.x / fp.serre_x + _rivage
		var j: float = q.y / fp.serre_z / _spot.dz + 0.5 * (_spot.nz - 1)
		var recul: float = _recul_terre(_spot, _rivage) * smoothstep(_rivage - 95.0, _rivage, x)
		for d: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2(0, -1)]:
			if _solide(_spot, x + recul + d.x * fp.pas.marge_reel_m, j + d.y * fp.pas.marge_reel_m / _spot.dz) > fp.pas.roche_m:
				return false
		return true
	for d: float in [-fp.pas.marge_m, 0.0, fp.pas.marge_m]:
		if _terre[clampi(roundi((q.y / fp.serre_z + d) / _spot.dz + 0.5 * (_spot.nz - 1)), 0, _spot.nz - 1)] > fp.pas.roche_m:
			return false
	return true

## Tourner la tête : glissement du doigt, en unités d'écran. Plus fin aux jumelles.
func tourner(d: Vector2) -> void:
	var r: Dictionary = fp.regard
	var pas: float = deg_to_rad(r.sens_deg) * (camera.fov / r.champ)
	cap = wrapf(cap - d.x * pas, -PI, PI)
	tangage = clampf(tangage - d.y * pas, -deg_to_rad(r.bas_deg), deg_to_rad(r.haut_deg))

## Un pas dans le sens voulu, par rapport au regard. Contre un obstacle, on glisse le long.
func _marcher(delta: float) -> void:
	var p: Dictionary = fp.pas
	var m := marche.limit_length(1.0)
	var voulue := Vector2.ZERO
	if m != Vector2.ZERO:
		voulue = (Vector2(cos(cap), -sin(cap)) * m.x + Vector2(-sin(cap), -cos(cap)) * m.y).normalized() * lerpf(p.marche, p.course, m.length())
	_v = _v.lerp(voulue, 1.0 - exp(-p.elan * delta))
	if _v.length() < 0.05:
		_v = Vector2.ZERO
	var avant := pos
	var d := _v * delta * Vector2(fp.serre_x, fp.serre_z)
	for essai: Vector2 in [d, Vector2(d.x, 0.0), Vector2(0.0, d.y)]:
		if permis(pos + essai):
			pos += essai
			break
	allure = ((pos - avant) / Vector2(fp.serre_x, fp.serre_z)).length() / delta if delta > 0.0 else 0.0
	var marchant := allure > 0.3
	var course := clampf((allure - p.marche) / (p.course - p.marche), 0.0, 1.0)
	_balance = lerpf(_balance, lerpf(p.balance_m[0], p.balance_m[1], course) if marchant else 0.0, 1.0 - exp(-8.0 * delta))
	if marchant:
		var n := int(_foulee)
		_foulee += lerpf(p.cadence[0], p.cadence[1], course) * delta
		if int(_foulee) != n:
			pas_fait.emit()

func avancer(delta: float) -> void:
	temps += delta
	_marcher(delta)
	for m in mats:
		m.set_shader_parameter("temps", temps)
	_zoom = move_toward(_zoom, 1.0 if jumelles else 0.0, delta * 4.0)
	camera.fov = lerpf(fp.regard.champ, fp.regard.jumelles, smoothstep(0.0, 1.0, _zoom))
	mats[3].set_shader_parameter("grain", lerpf(0.26, 0.12, _zoom))
	camera.position = Vector3(pos.x, maxf(_dune(pos.x, pos.y), 0.0) + fp.regard.hauteur, pos.y)
	camera.position.y += _balance * absf(sin(PI * _foulee)) * (1.0 - 0.7 * _zoom)      # on tient mieux les jumelles
	camera.rotation = Vector3(tangage, cap, 0.0)
	ciel.position = camera.position
	for s in _surfeurs:
		if s.visible:
			s.position.y = _hauteur(s.position) * fp.relief
			s.rotation = Vector3(0.0, sin(temps * 0.2 + s.position.z) * 0.5, sin(temps * 1.1 + s.position.z) * 0.06)

## De nous à la cassure de la rangée j, en vrais mètres, dans le repère de la caméra (x : à droite).
func vers_cassure(j: int) -> Vector3:
	var q := Vector3((ligne[j * 4 + 1] - _rivage) * fp.serre_x, 0.0, (j - 0.5 * (_spot.nz - 1)) * _spot.dz * fp.serre_z) - camera.position
	return camera.basis.inverse() * Vector3(q.x / fp.serre_x, 0.0, q.z / fp.serre_z)

## Rang, dans la série, de la prochaine vague qui cassera à la rangée j.
func prochaine(j: int) -> int:
	if ligne.size() <= j * 4:                # plage pas encore affichée
		return 0
	return int(floorf((TAU * temps / periode - ligne[j * 4]) / TAU)) + 1

func force_vent() -> float:
	return _spot.vent.force

## Hauteur de l'eau sous un surfeur, comme dans plage_champ.gdshaderinc (sans les irrégularités).
func _hauteur(p: Vector3) -> float:
	var i := clampi(int((p.x / fp.serre_x + _rivage) / _spot.dx), 0, _spot.nx - 1)
	var j := clampi(int(p.z / fp.serre_z / _spot.dz + 0.5 * (_spot.nz - 1)), 0, _spot.nz - 1)
	var ij := i * _spot.nz + j
	var tours := _spot.phase[ij] / TAU - temps / _spot.sim.T
	var psi := wrapf(tours * TAU, -PI, PI)
	var L := minf(sqrt(9.81 * (_spot.h[ij] + _spot.hauteurs[ij])), 1.56 * _spot.sim.T) * _spot.sim.T
	return serie[posmod(-roundi(tours), Series.N)] * _spot.hauteurs[ij] * exp(-pow(psi / TAU / 0.13, 2.0)) if L > 0.0 else 0.0
