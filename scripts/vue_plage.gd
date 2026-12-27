## Vue de la plage : on observe un spot depuis la dune. Les vagues viennent des champs de SpotSim.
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
var temps := 0.0
var regard := 0.0            # −1 à 1, de gauche à droite : on marche au bord de l'eau en tournant la tête
var zoom := 0.0              # −1 en haut de la dune, 0 au bord de l'eau, 1 aux jumelles
var _surfeurs: Array[Node3D] = []
var _spot: SpotSim
var _bornes := Vector2(-1, 1) # jusqu'où l'on peut marcher
var cote := 0.0              # −1 à 1 : sens et force demandés par le pouce
var allure := 0.0            # m/s, > 0 vers la droite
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
	var mer := PlaneMesh.new()
	mer.subdivide_width = 110
	mer.subdivide_depth = 400
	_ajouter(mer, "res://shaders/plage_mer.gdshader")
	var terre := PlaneMesh.new()
	terre.subdivide_width = 260
	terre.subdivide_depth = 130
	_ajouter(terre, "res://shaders/plage_terre.gdshader")
	_ajouter(_herbes(int(fp.herbes)), "res://shaders/plage_herbe.gdshader")
	_ajouter(VueVague._gouttes(int(fp.gouttes)), "res://shaders/plage_embruns.gdshader")
	_embruns = get_child(-1)
	_creer_vagues()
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
	return [a.to_byte_array(), b.to_byte_array(), nz, nl, rivage, crete.to_byte_array(), ligne.to_byte_array(), NP, Vector2(p_min, p_max), Vector2(c_min, c_max)]

## Donne à voir un spot. orientation : angle de la côte (°), qui déplace le soleil.
func regler(spot: SpotSim, c: Array, orientation := 0.0, tailles := Series.unie()) -> void:
	serie = tailles
	_spot = spot
	ligne = c[6] if c[6] is PackedFloat32Array else (c[6] as PackedByteArray).to_float32_array()
	periode = spot.sim.T
	var ta := ImageTexture.create_from_image(Image.create_from_data(c[2], c[3], false, Image.FORMAT_RGBAF, c[0]))
	var tb := ImageTexture.create_from_image(Image.create_from_data(c[2], c[3], false, Image.FORMAT_RGBAF, c[1]))
	var soleil := Ambiance.soleil(fp.soleil).rotated(Vector3.UP, deg_to_rad(orientation))
	zoom = 0.0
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
	regard = clampf(-(place - 0.5 * (nz - 1)) * spot.dz * fp.serre_z / fp.marche_m, -1.0, 1.0)
	_bornes = _promenade(c[1])
	cote = 0.0
	allure = 0.0
	# Vague lointaine : on arrive en regardant déjà d'un peu plus près.
	if spot.rides.size() > 0:
		var loin := Vector2(fp.vues.eau.oeil[0], -regard * fp.marche_m).distance_to(_cible)
		while zoom < 0.8:
			var champ := lerpf(fp.vues.eau.champ, fp.vues.jumelles.champ, smoothstep(0.0, 1.0, zoom))
			if spot.rides[0].H * fp.relief / loin * 0.5 * fp.hauteur_px / tan(deg_to_rad(champ * 0.5)) >= fp.taille_mini_px:
				break
			zoom += 0.05
	var v := Vector2.from_angle(deg_to_rad(spot.vent.direction)) * spot.vent.force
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

## Toute la plage, jusqu'au pied des rochers : on part de la place d'arrivée et on s'arrête à la première roche.
func _promenade(fond: PackedByteArray) -> Vector2:
	var f := fond.to_float32_array()
	var nz := _spot.nz
	var rang := f.size() - nz * 4             # la rangée du sable, sous nos pieds
	var par_rangee: float = _spot.dz * fp.serre_z / fp.marche_m
	var marge: float = fp.pas.marge_m * fp.serre_z / fp.marche_m
	var bornes := Vector2(-1.0, 1.0)
	for sens in [-1, 1]:
		var j := clampi(roundi(0.5 * (nz - 1) - regard / par_rangee), 0, nz - 1)
		while j >= 0 and j < nz:
			if f[rang + j * 4 + 1] > fp.pas.roche_m:
				var ici := -(j - 0.5 * (nz - 1)) * par_rangee
				if sens > 0:                  # les rangées montent vers la gauche
					bornes.x = clampf(ici + marge, -1.0, regard)
				else:
					bornes.y = clampf(ici - marge, regard, 1.0)
				break
			j += sens
	return bornes

## Jumelles (vers 1) ou dune (vers −1), d'un geste vertical du doigt.
func lever(montee: float) -> void:
	zoom = clampf(zoom + montee, -1.0, 1.0)

## Un pas le long du rivage. cote : −1 à 1, la force et le sens demandés par le pouce.
func _marcher(delta: float) -> void:
	var p: Dictionary = fp.pas
	var voulue := signf(cote) * lerpf(p.marche, p.course, absf(cote)) if cote != 0.0 else 0.0
	allure = lerpf(allure, voulue, 1.0 - exp(-p.elan * delta))
	if absf(allure) < 0.05:
		allure = 0.0
	var avant := regard
	regard = clampf(regard + allure * delta * fp.serre_z / fp.marche_m, _bornes.x, _bornes.y)
	if regard == avant:                      # arrêté, ou au bout de la plage
		allure = 0.0
	if allure != 0.0 and zoom < 0.0:         # en marchant, on redescend de la dune
		zoom = minf(zoom + 1.2 * delta, 0.0)
	var course := clampf((absf(allure) - p.marche) / (p.course - p.marche), 0.0, 1.0)
	_balance = lerpf(_balance, lerpf(p.balance_m[0], p.balance_m[1], course) if allure != 0.0 else 0.0, 1.0 - exp(-8.0 * delta))
	if allure != 0.0:
		var n := int(_foulee)
		_foulee += lerpf(p.cadence[0], p.cadence[1], course) * delta
		if int(_foulee) != n:
			pas_fait.emit()

func avancer(delta: float) -> void:
	temps += delta
	_marcher(delta)
	for m in mats:
		m.set_shader_parameter("temps", temps)
	var a: Dictionary = fp.vues.eau
	var b: Dictionary = fp.vues.jumelles if zoom > 0.0 else fp.vues.dune
	var k := smoothstep(0.0, 1.0, absf(zoom))
	camera.fov = lerpf(a.champ, b.champ, k)
	mats[3].set_shader_parameter("grain", lerpf(0.22, 0.12, maxf(zoom, 0.0)))
	camera.position = Vector3(lerpf(a.oeil[0], b.oeil[0], k), lerpf(a.oeil[1], b.oeil[1], k), -regard * fp.marche_m * (1.0 if zoom > 0.0 else 1.0 - k))
	if zoom < 0.0:                           # on gravit la dune, on ne la traverse pas
		camera.position.y = maxf(camera.position.y, _dune(camera.position.x, camera.position.z) + 2.4)
	camera.position.y += _balance * absf(sin(PI * _foulee)) * (1.0 - 0.7 * maxf(zoom, 0.0))      # on tient mieux les jumelles
	# On marche le long de l'eau en gardant la vague des yeux.
	var cap := atan2(camera.position.z - _cible.y, camera.position.x - _cible.x)
	cap = clampf(cap, -deg_to_rad(fp.cap_max_deg), deg_to_rad(fp.cap_max_deg)) * (1.0 if zoom > 0.0 else 1.0 - 0.6 * k)
	camera.rotation = Vector3(-deg_to_rad(lerpf(a.plongee, b.plongee, k)), PI / 2.0 - cap, 0.0)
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
