## Affichage du surfeur : corps sculpté (tools/generer_surfeur.py) plié par un squelette, et planche.
## Les postures sont calculées d'après la physique (Surfeur) : genoux et coudes par cinématique inverse,
## corps aligné sur la force ressentie, bras d'équilibre.
class_name CorpsSurfeur
extends Node3D

const CUISSE := 0.43
const TIBIA := 0.42
const BRAS := 0.28
const AVANT_BRAS := 0.27
const DEPARTS := 32          # instants gardés pour la gerbe (gerbe3d.gdshader)
const PAS_GERBE := 0.02

var surfeur: Surfeur
var mats: Array[ShaderMaterial] = []
var planche: MeshInstance3D
var gerbe: CPUParticles3D   # gouttes
var eventail: ShaderMaterial # nappe d'eau lancée par le rail
var _departs := PackedVector4Array()
var _elans := PackedVector4Array()
var _depuis := 0.0
var _cote := 1.0
var _jet := 0.0
var _squelette := Skeleton3D.new()
var _os: Array = []         # [nom, articulation de départ, d'arrivée], dans l'ordre du fichier
var _axe := Vector3.UP
var _air := 0.0              # aérien : 1, ramassé, main sur la planche
var _plane := 0.0            # floater : 1, à plat sur la lèvre, bras ouverts
var _tord := 0.0             # 1 : en plein dérapage
var _leve := 0.0            # 0 couché, 1 debout
var _p_chute := Vector3.ZERO
var _v_chute := Vector3.ZERO
var _temps := 0.0

func _init(s: Surfeur) -> void:
	surfeur = s
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/surfeur3d.json"))
	_os = d.os
	var repos := {}
	for nom in d.repos:
		repos[nom] = Vector3(d.repos[nom][0], d.repos[nom][1], d.repos[nom][2])
	var peau := Skin.new()
	for k in _os.size():
		_squelette.add_bone(_os[k][0])
		peau.add_bind(k, _repere(repos[_os[k][1]], repos[_os[k][2]], _face_repos(_os[k][0])).affine_inverse())
	add_child(_squelette)
	var f := FileAccess.open("res://data/surfeur3d.bin", FileAccess.READ)
	var corps := _piece(_maillage(f, true), false)
	corps.skin = peau
	_squelette.add_child(corps)
	corps.skeleton = NodePath("..")
	planche = _piece(_maillage(f, false), true)
	add_child(planche)
	habiller(0, 0)

	gerbe = CPUParticles3D.new()
	gerbe.amount = 220
	gerbe.lifetime = 0.5
	gerbe.emitting = false
	gerbe.local_coords = false
	gerbe.spread = 24.0
	gerbe.gravity = Vector3(0, -9.8, 0)
	gerbe.scale_amount_min = 0.35
	gerbe.scale_amount_max = 1.0
	gerbe.scale_amount_curve = Curve.new()
	gerbe.scale_amount_curve.add_point(Vector2(0.0, 1.0))
	gerbe.scale_amount_curve.add_point(Vector2(1.0, 0.25))
	var goutte := QuadMesh.new()
	goutte.size = Vector2.ONE * 0.030
	var mg := StandardMaterial3D.new()
	mg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mg.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mg.vertex_color_use_as_albedo = true     # trois tons, donnés par eclairer()
	mg.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER      # pas de gros carrés devant la caméra
	mg.distance_fade_min_distance = 2.2
	mg.distance_fade_max_distance = 3.2
	goutte.material = mg
	gerbe.mesh = goutte
	gerbe.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	add_child(gerbe)
	_departs.resize(DEPARTS)
	_elans.resize(DEPARTS)
	var toile := PlaneMesh.new()
	toile.subdivide_width = DEPARTS - 2
	toile.subdivide_depth = 7
	eventail = ShaderMaterial.new()
	eventail.shader = load("res://shaders/gerbe3d.gdshader")
	var nappe := MeshInstance3D.new()
	nappe.mesh = toile
	nappe.material_override = eventail
	nappe.top_level = true
	nappe.custom_aabb = gerbe.custom_aabb
	add_child(nappe)

## Tenue : 0 short, 1 combinaison. Décor de planche : 0 à 3.
func habiller(tenue: int, decor: int) -> void:
	for m in mats:
		m.set_shader_parameter("tenue", tenue)
		m.set_shader_parameter("decor", decor)

func _piece(mesh: Mesh, est_planche: bool) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/surfeur3d.gdshader")
	mat.set_shader_parameter("planche", est_planche)
	var contour := ShaderMaterial.new()
	contour.shader = load("res://shaders/contour3d.gdshader")
	mat.next_pass = contour
	mats.append(mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.extra_cull_margin = 3.0
	return mi

## Un maillage du fichier : position, normale, os et poids. La position de repos suit dans CUSTOM0 : elle dit où est
## la peau, le short, les yeux… quelle que soit la posture.
func _maillage(f: FileAccess, os: bool) -> ArrayMesh:
	var n := f.get_32()
	var ni := f.get_32()
	var v := f.get_buffer(n * 56).to_float32_array()
	var ordre := f.get_buffer(ni * 4).to_int32_array()
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var repos := PackedFloat32Array()
	var quels := PackedInt32Array()
	var poids := PackedFloat32Array()
	for i in n:
		var p := Vector3(v[i * 14], v[i * 14 + 1], v[i * 14 + 2])
		var cheveux := p.y > 5.0
		if cheveux:
			p.y -= 10.0
		pos.append(p)
		nor.append(Vector3(v[i * 14 + 3], v[i * 14 + 4], v[i * 14 + 5]))
		repos.append_array([p.x, p.y, p.z, 1.0 if cheveux else 0.0])
		for k in 4:
			quels.append(int(v[i * 14 + 6 + k]))
			poids.append(v[i * 14 + 10 + k])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_NORMAL] = nor
	a[Mesh.ARRAY_CUSTOM0] = repos
	a[Mesh.ARRAY_INDEX] = ordre
	if os:
		a[Mesh.ARRAY_BONES] = quels
		a[Mesh.ARRAY_WEIGHTS] = poids
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m

## Repère d'un os : y le long de l'os, z au plus près de `face`.
func _repere(a: Vector3, b: Vector3, face: Vector3) -> Transform3D:
	var y := (b - a).normalized()
	var z := face - y * face.dot(y)
	z = z.normalized() if z.length() > 0.05 else y.cross(Vector3.RIGHT).normalized()
	return Transform3D(Basis(y.cross(z), y, z), a)

func _face_repos(nom: String) -> Vector3:
	return Vector3.UP if nom.begins_with("pied") else Vector3.BACK      # BACK = +z : devant

## Articulation intermédiaire (genou, coude) entre a et b, pliée vers `cote`.
func _plier(a: Vector3, b: Vector3, l1: float, l2: float, cote: Vector3) -> Vector3:
	var ab := b - a
	var d := clampf(ab.length(), 0.05, l1 + l2 - 0.005)
	var e := ab.normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var perp := (cote - e * cote.dot(e)).normalized()
	return a + e * x + perp * sqrt(maxf(l1 * l1 - x * x, 0.0))

func actualiser(delta: float) -> void:
	var s := surfeur
	_tord = move_toward(_tord, 1.0 if s.glisse > 0.0 else 0.0, delta * (9.0 if s.glisse > 0.0 else 4.0))
	_air = move_toward(_air, 1.0 if s.vol > 0.0 else 0.0, delta * 7.0)
	_plane = move_toward(_plane, 1.0 if s.flotte > 0.0 else 0.0, delta * 6.0)
	_temps += delta
	var avant := s.cap
	# Planche inclinée sur le rail dans les virages.
	var droite := avant.cross(s.n).normalized()
	var roulis := clampf(s.virage / 26.0, -0.65, 0.65) if s.etat == Surfeur.DEBOUT else 0.0
	roulis = lerpf(roulis, -0.30 * signf(s.v.dot(droite)), _tord)      # dérapage : le rail du dessous se lève
	var haut := s.n.rotated(avant, roulis)
	droite = avant.cross(haut).normalized()
	var o := s.p + s.n * 0.05
	if s.etat == Surfeur.CHUTE:
		_lancer(delta, s.p, Vector3.ZERO, 0.0)
		_chute(delta)
		return
	_p_chute = s.p + s.n * 0.6
	_v_chute = s.v * 0.55 + Vector3(0.6, 1.6, 0.0)
	planche.transform = Transform3D(Basis(droite, haut, -avant), o)

	# Le corps s'aligne sur la force ressentie : appui de la planche = accélération + poids.
	var appui := (s.acc + Vector3(0, 9.81, 0)).normalized()
	var ecart := s.n.angle_to(appui)
	if ecart > 0.75:
		appui = s.n.slerp(appui, 0.75 / ecart)
	_axe = _axe.slerp(_redresse(appui, 0.5), 1.0 - exp(-9.0 * delta)).normalized()
	_leve = move_toward(_leve, 1.0 if s.etat == Surfeur.DEBOUT else 0.0, delta / 0.38)
	var debout := _debout(o, avant, droite, haut, lerpf(s.baisse, 0.72, _tord))
	var j := debout
	if _leve < 1.0:
		var couche := _couche(o, avant, droite, haut)
		var k := smoothstep(0.0, 1.0, _leve)
		for nom in debout:
			j[nom] = (couche[nom] as Vector3).lerp(debout[nom], k)
		_carrure(j)
	_poser(j)
	for m in mats:
		m.set_shader_parameter("ombre", 1.0 if s.dans_tube else 0.0)

	var fort := minf(absf(s.virage), 30.0)
	if s.appui_mousse or s._pose < 0.25 or (s.vol > 0.0 and s.vol < 0.12):       # envol, réception : grande gerbe
		fort = maxf(fort, 22.0)
	elif s.flotte > 0.0 and s.vague.a > 0.1:
		fort = 13.0
	fort = lerpf(fort, 26.0, _tord)
	gerbe.emitting = s.etat == Surfeur.DEBOUT and (s.vol <= 0.0 or s.vol < 0.12) and fort > 10.5 and s.v.length() > 2.0
	var cote := -1.0 if s.virage > 0.0 else 1.0
	if s.glisse > 0.0:
		cote = signf(s.v.dot(droite))        # la planche en travers pousse l'eau devant elle
	if cote != _cote and _jet < 0.02:
		_cote = cote              # l'eau s'éteint d'un côté avant de partir de l'autre
	var vise := smoothstep(6.0, 17.0, fort) if cote == _cote and (s.vol <= 0.0 or s.vol < 0.12) and s.etat == Surfeur.DEBOUT and s.v.length() > 2.0 else 0.0
	_jet = move_toward(_jet, vise, delta * 7.0)
	var dehors := _cote * droite
	if gerbe.emitting:
		gerbe.global_position = s.p - avant * 0.55 + dehors * 0.18 + s.n * 0.08
		gerbe.direction = (dehors + s.n * 0.8 - avant * 0.35).normalized()
		if s.vol > 0.0:                      # décollage : l'eau suit la planche vers le haut
			gerbe.global_position = s.p - avant * 0.7
			gerbe.direction = Vector3(0.3, 1.0, -0.4).normalized()
		gerbe.initial_velocity_min = fort * 0.10
		gerbe.initial_velocity_max = fort * 0.27
	# Toujours au rail, même sans force : la nappe ne s'étire pas depuis un ancien départ.
	_lancer(delta, s.p - avant * 0.35 + dehors * 0.20 + s.n * 0.02, (dehors + s.n * 1.0 - avant * 0.35).normalized() * fort * 0.25, _jet)

## Un départ d'eau toutes les PAS_GERBE secondes ; les anciens vieillissent.
func _lancer(delta: float, ou: Vector3, elan: Vector3, force: float) -> void:
	_depuis += delta
	for i in DEPARTS:
		_elans[i].w += delta
	while _depuis >= PAS_GERBE:
		_depuis -= PAS_GERBE
		for i in range(DEPARTS - 1, 0, -1):
			_departs[i] = _departs[i - 1]
			_elans[i] = _elans[i - 1]
		_departs[0] = Vector4(ou.x, ou.y, ou.z, force)
		_elans[0] = Vector4(elan.x, elan.y, elan.z, _depuis)
	eventail.set_shader_parameter("depart", _departs)
	eventail.set_shader_parameter("elan", _elans)
	eventail.set_shader_parameter("tete", _temps)

## Membre complet : milieu (genou, coude) et sens du pli.
func _membre(j: Dictionary, milieu: String, bout: String, racine: Vector3, l1: float, l2: float, cote: Vector3) -> void:
	j[milieu] = _plier(racine, j[bout], l1, l2, cote)
	# Un bout trop loin est ramené à portée : le membre ne s'étire jamais.
	j[bout] = j[milieu] + ((j[bout] as Vector3) - j[milieu]).normalized() * l2

## Épaules et hanches, d'après le buste et la direction de la poitrine.
func _carrure(j: Dictionary) -> void:
	var y: Vector3 = (j.cou - j.taille).normalized()
	var g := y.cross(j.poitrine).normalized()
	j.poitrine = g.cross(y)
	j.epaule_av = j.cou - y * 0.055 + g * 0.185
	j.epaule_ar = j.cou - y * 0.055 - g * 0.185
	var gb := y.cross(j.ventre).normalized()
	j.ventre = gb.cross(y)
	j.cuisse_av = j.hanche - y * 0.02 + gb * 0.095
	j.cuisse_ar = j.hanche - y * 0.02 - gb * 0.095

func _debout(o: Vector3, avant: Vector3, droite: Vector3, haut: Vector3, baisse: float) -> Dictionary:
	var j := {}
	var souffle := 0.012 * sin(_temps * 3.2)
	var ouvert := lerpf(clampf(surfeur.virage / 24.0, -1.0, 1.0), -1.0, _tord)      # dérapage : épaules et regard déjà vers la sortie
	# Appuis plus larges que les hanches, pieds en travers ; le bassin recule quand on se baisse.
	j.pied_av = o + avant * 0.34 + haut * 0.105 - droite * 0.03
	j.pied_ar = o - avant * 0.44 + haut * 0.105 - droite * 0.03
	j.orteils_av = j.pied_av + (droite * 0.85 + avant * 0.5).normalized() * 0.19 - haut * 0.05
	j.orteils_ar = j.pied_ar + (droite * 0.98 + avant * 0.1).normalized() * 0.19 - haut * 0.05
	j.hanche = o - avant * lerpf(0.03, 0.10, baisse) + _axe * (lerpf(lerpf(0.76, 0.42, baisse), 0.40, _air) + souffle) - droite * lerpf(0.05, 0.17, baisse)
	# Buste penché sur la cuisse avant ; épaules et regard partent les premiers vers la sortie du virage.
	var penche := lerpf(lerpf(0.30, 0.78, baisse), 1.15, _air)
	var buste := _redresse((_axe * cos(penche) + (droite * 0.65 + avant * 0.75).normalized() * sin(penche)).normalized(), 0.45)
	j.taille = j.hanche + buste * 0.16
	j.cou = j.hanche + (buste + droite * 0.12 * ouvert).normalized() * 0.54
	j.ventre = droite * 0.85 + avant * 0.55
	j.poitrine = droite * (0.62 + 0.45 * ouvert) + avant * 0.80
	j.regard = avant * 0.95 + droite * (0.25 + 0.75 * ouvert) - _axe * 0.12
	j.tete = j.cou + (buste * 0.45 + _axe * 0.55).normalized() * 0.19 + avant * 0.025
	_carrure(j)
	_membre(j, "genou_av", "pied_av", j.cuisse_av, CUISSE, TIBIA, droite * 0.75 + avant * 0.55)
	_membre(j, "genou_ar", "pied_ar", j.cuisse_ar, CUISSE, TIBIA, droite * 0.80 + avant * 0.50)      # genou arrière rentré
	# Bras : l'avant montre la direction, l'arrière équilibre ; dans un virage appuyé, celui du dedans descend vers l'eau.
	var av := (avant * 0.80 + droite * (0.38 + 0.5 * ouvert) + _axe * (-0.38 - 0.45 * maxf(ouvert, 0.0))).normalized()
	var ar := (-avant * 0.62 + droite * (0.30 - 0.35 * ouvert) + _axe * (-0.12 + 0.45 * absf(ouvert) - 0.7 * maxf(-ouvert, 0.0))).normalized()
	if _plane > 0.0:                         # sur la lèvre : bras écartés, presque à l'horizontale
		av = av.lerp((avant * 0.75 + droite * 0.55 + _axe * 0.15).normalized(), _plane).normalized()
		ar = ar.lerp((-avant * 0.80 - droite * 0.30 + _axe * 0.35).normalized(), _plane).normalized()
	if _air > 0.0:                           # en l'air : la main arrière tient le bord, l'autre s'ouvre
		var prise := o + droite * 0.23 + avant * 0.06 + haut * 0.05
		ar = ar.lerp((prise - j.epaule_ar) / 0.51, _air)
		av = av.lerp((avant * 0.45 - droite * 0.55 + _axe * 0.55).normalized(), _air).normalized()
	if surfeur.dans_tube:                    # la main arrière caresse la paroi, l'avant vise la sortie
		ar = (-avant * 0.45 + surfeur.tu * 0.75 - surfeur.n * 0.35).normalized()
		av = (avant * 0.95 + droite * 0.15 - _axe * 0.10).normalized()
	j.main_av = j.epaule_av + av * 0.515
	j.main_ar = j.epaule_ar + ar * 0.51
	_membre(j, "coude_av", "main_av", j.epaule_av, BRAS, AVANT_BRAS, -_axe * 0.8 - droite * 0.6)
	_membre(j, "coude_ar", "main_ar", j.epaule_ar, BRAS, AVANT_BRAS, -_axe * 0.7 - droite * 0.7)
	return j

func _couche(o: Vector3, avant: Vector3, droite: Vector3, haut: Vector3) -> Dictionary:
	var j := {}
	var h := o + haut * 0.17
	j.hanche = h - avant * 0.18
	j.taille = h - avant * 0.02 + haut * 0.02
	j.cou = h + avant * 0.34 + haut * 0.15
	j.tete = j.cou + avant * 0.13 + haut * 0.15
	j.ventre = -haut
	j.poitrine = -haut + avant * 0.3
	j.regard = avant
	_carrure(j)                              # couché sur le ventre : la gauche du corps passe à gauche de la planche
	for cote in [["av", 1.0], ["ar", -1.0]]:
		var g: Vector3 = (j["cuisse_" + cote[0]] - j.hanche).normalized()
		j["genou_" + cote[0]] = j["cuisse_" + cote[0]] - avant * 0.42 - haut * 0.02
		j["pied_" + cote[0]] = j["genou_" + cote[0]] - avant * 0.40 + haut * 0.07
		j["orteils_" + cote[0]] = j["pied_" + cote[0]] - avant * 0.17 + haut * 0.02
		# Rame alternée, tant que la vague n'est pas prise.
		var ph: float = _temps * 6.5 + (0.0 if cote[1] > 0.0 else PI)
		var main: Vector3 = j["epaule_" + cote[0]] + g * 0.16 + avant * 0.42 * cos(ph) + haut * (0.20 * sin(ph) - 0.10)
		if surfeur.etat != Surfeur.RAME or surfeur.pret:
			main = j["epaule_" + cote[0]] + g * 0.06 - avant * 0.14 - haut * 0.26
		j["main_" + cote[0]] = main
		_membre(j, "coude_" + cote[0], "main_" + cote[0], j["epaule_" + cote[0]], BRAS, AVANT_BRAS, g + haut * 0.7)
	return j

## Chute : le corps part en vrille avec son élan, puis disparaît dans la mousse ; la planche saute.
func _chute(delta: float) -> void:
	gerbe.emitting = false
	var t := surfeur.t_etat
	_v_chute += Vector3(0, -9.81, 0) * delta
	_v_chute *= exp(-1.2 * delta)
	_p_chute += _v_chute * delta
	surfeur.vague.viser(_p_chute.z)
	if _p_chute.y < 0.05:
		_p_chute.y = lerpf(_p_chute.y, -0.7, delta * 2.0)
		_v_chute *= exp(-4.0 * delta)
	var base := Basis(Vector3(0.6, 0.3, 0.74).normalized(), t * 7.0)
	var j := {}
	for q in _VRILLE:
		j[q] = _p_chute + base * (_VRILLE[q] as Vector3)
	j.poitrine = base * Vector3(0, 0, 1)
	j.ventre = j.poitrine
	j.regard = base * Vector3(0.3, 0, 1)
	_carrure(j)
	for c in ["av", "ar"]:
		_membre(j, "genou_" + c, "pied_" + c, j["cuisse_" + c], CUISSE, TIBIA, base * Vector3(0, 0, 1))
		_membre(j, "coude_" + c, "main_" + c, j["epaule_" + c], BRAS, AVANT_BRAS, base * Vector3(0, -0.4, -1))
	_poser(j)
	planche.position = _p_chute + Vector3(0.5, 0.5 + 1.6 * t - 2.6 * t * t, 0.3)
	planche.basis = Basis(Vector3(0.9, 0.1, 0.4).normalized(), 1.2 + t * 5.0)
	visible = t < 1.1

const _VRILLE := {"hanche": Vector3(0, 0, 0), "taille": Vector3(0, 0.16, 0.03), "cou": Vector3(0, 0.52, 0.12), "tete": Vector3(0, 0.70, 0.18),
	"pied_av": Vector3(0.34, -0.62, 0.10), "pied_ar": Vector3(-0.42, -0.58, -0.18), "main_av": Vector3(0.52, 0.82, 0.16), "main_ar": Vector3(-0.56, 0.62, -0.05)}

## Accroche le squelette aux articulations.
func _poser(j: Dictionary) -> void:
	var faces := {"bassin": j.ventre, "torse": j.poitrine, "tete": j.regard}
	for c in ["av", "ar"]:
		var genou: Vector3 = j["genou_" + c]
		var pli: Vector3 = genou - (j["cuisse_" + c] + j["pied_" + c]) * 0.5       # le genou regarde du côté où il plie
		faces["cuisse_" + c] = pli if pli.length() > 0.04 else j.ventre
		faces["tibia_" + c] = faces["cuisse_" + c]
		if not j.has("orteils_" + c):
			j["orteils_" + c] = j["pied_" + c] + ((j["pied_" + c] - genou).normalized() * 0.5 + faces["cuisse_" + c].normalized()).normalized() * 0.18
		faces["pied_" + c] = genou - j["pied_" + c]
		var coude: Vector3 = j["coude_" + c]
		var creux: Vector3 = (j["epaule_" + c] + j["main_" + c]) * 0.5 - coude      # le creux du coude est devant
		for os in ["bras_", "avant_", "main_"]:
			faces[os + c] = creux if creux.length() > 0.03 else j.poitrine
		j["doigts_" + c] = j["main_" + c] + ((j["main_" + c] - coude).normalized() + creux.normalized() * 0.15) * 0.16
	for k in _os.size():
		var t := _repere(j[_os[k][1]], j[_os[k][2]], faces[_os[k][0]])
		_squelette.set_bone_pose_position(k, t.origin)
		_squelette.set_bone_pose_rotation(k, t.basis.get_rotation_quaternion())

func recommencer() -> void:
	visible = true
	_leve = 0.0
	_axe = Vector3.UP

## Sur une paroi verticale, le corps garde la tête plus haute que la planche : montée minimale de la direction.
func _redresse(dir: Vector3, mini: float) -> Vector3:
	if dir.y >= mini:
		return dir
	var plat := Vector3(dir.x, 0.0, dir.z)
	return plat.normalized() * sqrt(1.0 - mini * mini) + Vector3.UP * mini if plat.length() > 0.01 else Vector3.UP
