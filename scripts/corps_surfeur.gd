## Affichage du surfeur : corps articulé et planche. Les postures sont calculées d'après la physique
## (Surfeur) : genoux par cinématique inverse, corps aligné sur la force ressentie, bras d'équilibre.
class_name CorpsSurfeur
extends Node3D

const PEAU := Color("c47a58")
const SHORT := Color("cc5441")
const CHEVEUX := Color("251b38")
const PLANCHE := Color("fbe3b8")
const BANDE := Color("2d676d")
# Segments : nom, articulation de départ, d'arrivée, rayon, couleur.
const SEGMENTS := [
	["cuisse_av", "hanche", "genou_av", 0.085, SHORT], ["cuisse_ar", "hanche", "genou_ar", 0.085, SHORT],
	["tibia_av", "genou_av", "pied_av", 0.058, PEAU], ["tibia_ar", "genou_ar", "pied_ar", 0.058, PEAU],
	["bassin", "hanche", "taille", 0.125, SHORT], ["torse", "taille", "cou", 0.135, PEAU],
	["bras_av", "cou", "coude_av", 0.050, PEAU], ["bras_ar", "cou", "coude_ar", 0.050, PEAU],
	["avant_av", "coude_av", "main_av", 0.043, PEAU], ["avant_ar", "coude_ar", "main_ar", 0.043, PEAU],
]
const LONGUEUR := {"cuisse": 0.43, "tibia": 0.42}

var surfeur: Surfeur
var mats: Array[ShaderMaterial] = []
var planche: Node3D
var gerbe: CPUParticles3D
var _os := {}
var _tete: MeshInstance3D
var _axe := Vector3.UP
var _leve := 0.0            # 0 couché, 1 debout
var _p_chute := Vector3.ZERO
var _v_chute := Vector3.ZERO
var _temps := 0.0

func _init(s: Surfeur, soleil: Vector3) -> void:
	surfeur = s
	for seg in SEGMENTS:
		var m := CapsuleMesh.new()
		m.radius = seg[3]
		m.height = 1.0
		m.radial_segments = 10
		m.rings = 3
		_os[seg[0]] = _piece(m, seg[4], self)
	var tete := SphereMesh.new()
	tete.radius = 0.115
	tete.height = 0.27
	tete.radial_segments = 12
	tete.rings = 7
	_tete = _piece(tete, PEAU, self)
	var cheveux := SphereMesh.new()
	cheveux.radius = 0.125
	cheveux.height = 0.24
	cheveux.radial_segments = 12
	cheveux.rings = 7
	_piece(cheveux, CHEVEUX, _tete).position = Vector3(0, 0.035, 0.02)
	planche = Node3D.new()
	add_child(planche)
	_piece(_forme_planche(1.0, 0.0), PLANCHE, planche)
	_piece(_forme_planche(0.16, 0.012), BANDE, planche)
	for m in mats:
		m.set_shader_parameter("soleil", soleil)

	gerbe = CPUParticles3D.new()
	gerbe.amount = 170
	gerbe.lifetime = 0.65
	gerbe.emitting = false
	gerbe.local_coords = false
	gerbe.spread = 24.0
	gerbe.gravity = Vector3(0, -9.8, 0)
	gerbe.scale_amount_min = 0.5
	gerbe.scale_amount_max = 1.4
	var goutte := QuadMesh.new()
	goutte.size = Vector2.ONE * 0.055
	var mg := StandardMaterial3D.new()
	mg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mg.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mg.albedo_color = Color("fbe3b8")
	mg.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER      # pas de gros carrés devant la caméra
	mg.distance_fade_min_distance = 2.2
	mg.distance_fade_max_distance = 3.2
	goutte.material = mg
	gerbe.mesh = goutte
	gerbe.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	add_child(gerbe)

func _piece(mesh: Mesh, couleur: Color, parent: Node3D) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/surfeur3d.gdshader")
	mat.set_shader_parameter("couleur", Vector3(couleur.r, couleur.g, couleur.b))
	mats.append(mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	return mi

## Planche de 1,85 m : nez pointu relevé (vers −z local), arrière carré.
func _forme_planche(largeur: float, dessus: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	var bords: Array = []
	for i in n + 1:
		var q := float(i) / n                       # 0 nez, 1 arrière
		var l := 0.255 * largeur * pow(sin(PI * pow(clampf(q * 0.86, 0.0, 1.0), 0.72)), 0.75)
		var y := 0.17 * pow(maxf(0.42 - q, 0.0) / 0.42, 2.2) + dessus
		var e := 0.030 * minf(1.0, q * 6.0)
		var z := -1.02 + 1.85 * q
		bords.append([Vector3(-l, y, z), Vector3(0, y + e, z), Vector3(l, y, z), Vector3(0, y - e, z)])
	for i in n:
		for k in 4:
			var a: Vector3 = bords[i][k]
			var b: Vector3 = bords[i][(k + 1) % 4]
			var c: Vector3 = bords[i + 1][(k + 1) % 4]
			var d: Vector3 = bords[i + 1][k]
			for p in [a, b, c, a, c, d]:
				st.add_vertex(p)
	st.generate_normals()
	return st.commit()

func _tendre(os: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var y := b - a
	var l := maxf(y.length(), 0.01)
	y /= l
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var r: float = (os.mesh as CapsuleMesh).radius
	os.transform = Transform3D(Basis(x, y * (l + 1.4 * r), x.cross(y)), (a + b) * 0.5)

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
	_temps += delta
	var avant := s.cap
	# Planche inclinée sur le rail dans les virages.
	var droite := avant.cross(s.n).normalized()
	var roulis := clampf(s.virage / 26.0, -0.65, 0.65) if s.etat == Surfeur.DEBOUT else 0.0
	var haut := s.n.rotated(avant, roulis)
	droite = avant.cross(haut).normalized()
	var o := s.p + s.n * 0.05
	if s.etat == Surfeur.CHUTE:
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
	var debout := _debout(o, avant, droite, haut, s.baisse)
	var j := debout
	if _leve < 1.0:
		var couche := _couche(o, avant, droite, haut)
		var k := smoothstep(0.0, 1.0, _leve)
		for nom in debout:
			j[nom] = (couche[nom] as Vector3).lerp(debout[nom], k)
	_poser(j)
	for m in mats:
		m.set_shader_parameter("ombre", 1.0 if s.dans_tube else 0.0)

	var fort := minf(absf(s.virage), 30.0)
	gerbe.emitting = s.etat == Surfeur.DEBOUT and fort > 10.5 and s.v.length() > 2.0
	if gerbe.emitting:
		var dehors := -signf(s.virage) * droite
		gerbe.global_position = s.p - avant * 0.55 + dehors * 0.18 + s.n * 0.08
		gerbe.direction = (dehors + s.n * 0.8 - avant * 0.35).normalized()
		gerbe.initial_velocity_min = fort * 0.10
		gerbe.initial_velocity_max = fort * 0.27

func _debout(o: Vector3, avant: Vector3, droite: Vector3, haut: Vector3, baisse: float) -> Dictionary:
	var j := {}
	var souffle := 0.02 * sin(_temps * 5.0)
	j.pied_av = o + avant * 0.30 + haut * 0.075
	j.pied_ar = o - avant * 0.44 + haut * 0.075
	j.hanche = o - avant * 0.05 + _axe * (lerpf(0.76, 0.40, baisse) + souffle) - droite * lerpf(0.06, 0.20, baisse)
	var genoux := (droite * 0.8 + avant * 0.35).normalized()
	j.genou_av = _plier(j.hanche, j.pied_av, LONGUEUR.cuisse, LONGUEUR.tibia, genoux + avant * 0.4)
	j.genou_ar = _plier(j.hanche, j.pied_ar, LONGUEUR.cuisse, LONGUEUR.tibia, genoux - avant * 0.25)
	var penche := lerpf(0.28, 0.85, baisse)
	var buste := _redresse((_axe * cos(penche) + (droite * 0.75 + avant * 0.65).normalized() * sin(penche)).normalized(), 0.42)
	j.taille = j.hanche + buste * 0.16
	j.cou = j.hanche + buste * 0.54
	j.tete = j.cou + (buste * 0.6 + _axe * 0.4).normalized() * 0.20 + avant * 0.03
	# Bras : l'avant montre la direction, l'arrière équilibre et s'ouvre dans les virages.
	# Dans un virage appuyé, regard et épaules partent les premiers vers la sortie.
	var ouvert := clampf(surfeur.virage / 24.0, -1.0, 1.0)
	j.tete += droite * 0.10 * ouvert
	j.cou += droite * 0.06 * ouvert
	j.main_av = j.cou + (avant * 0.85 + _axe * (-0.18 - 0.35 * ouvert) + droite * (0.35 + 0.55 * ouvert)).normalized() * 0.50
	j.main_ar = j.cou + (-avant * 0.70 + _axe * (0.02 + 0.55 * ouvert) + droite * (0.15 - 0.3 * ouvert)).normalized() * 0.50
	j.coude_av = _plier(j.cou, j.main_av, 0.28, 0.27, -_axe)
	j.coude_ar = _plier(j.cou, j.main_ar, 0.28, 0.27, -_axe)
	return j

func _couche(o: Vector3, avant: Vector3, droite: Vector3, haut: Vector3) -> Dictionary:
	var j := {}
	var h := o + haut * 0.16
	j.hanche = h - avant * 0.18
	j.taille = h - avant * 0.02 + haut * 0.02
	j.cou = h + avant * 0.36 + haut * 0.13
	j.tete = j.cou + avant * 0.12 + haut * 0.15
	j.genou_av = j.hanche - avant * 0.42 + droite * 0.09
	j.genou_ar = j.hanche - avant * 0.42 - droite * 0.09
	j.pied_av = j.genou_av - avant * 0.38 + haut * 0.06
	j.pied_ar = j.genou_ar - avant * 0.38 + haut * 0.06
	# Rame alternée, tant que la vague n'est pas prise.
	for cote in [["av", 1.0, 0.0], ["ar", -1.0, PI]]:
		var ph: float = _temps * 6.5 + cote[2]
		var main: Vector3 = j.cou + droite * 0.36 * cote[1] + avant * 0.40 * cos(ph) + haut * (0.16 * sin(ph) - 0.12)
		if surfeur.etat != Surfeur.RAME or surfeur.pret:
			main = j.cou + droite * 0.24 * cote[1] - avant * 0.10 - haut * 0.22
		j["main_" + cote[0]] = main
		j["coude_" + cote[0]] = _plier(j.cou, main, 0.28, 0.27, droite * cote[1] + haut * 0.6)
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
	_poser(j)
	planche.position = _p_chute + Vector3(0.5, 0.5 + 1.6 * t - 2.6 * t * t, 0.3)
	planche.basis = Basis(Vector3(0.9, 0.1, 0.4).normalized(), 1.2 + t * 5.0)
	visible = t < 1.1

const _VRILLE := {"hanche": Vector3(0, 0, 0), "taille": Vector3(0, 0.16, 0.03), "cou": Vector3(0, 0.52, 0.12), "tete": Vector3(0, 0.70, 0.18),
	"genou_av": Vector3(0.18, -0.30, 0.26), "genou_ar": Vector3(-0.22, -0.36, 0.05), "pied_av": Vector3(0.30, -0.68, 0.08), "pied_ar": Vector3(-0.42, -0.66, -0.18),
	"coude_av": Vector3(0.27, 0.62, 0.10), "coude_ar": Vector3(-0.27, 0.50, 0.05), "main_av": Vector3(0.45, 0.82, 0.16), "main_ar": Vector3(-0.50, 0.66, -0.05)}

func _poser(j: Dictionary) -> void:
	for seg in SEGMENTS:
		_tendre(_os[seg[0]], j[seg[1]], j[seg[2]])
	var y: Vector3 = (j.tete - j.cou).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	_tete.transform = Transform3D(Basis(x, y, x.cross(y)), j.tete)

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
