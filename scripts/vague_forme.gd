## La vague vue par le jeu : même forme et même horloge que shaders/vague3d.gdshader, calculées sur le CPU.
## Aucun nœud. Repère : x vers la plage (la crête est à x ≈ 0), y haut, z le long de la crête, en mètres.
## Un point de la nappe = (u, z), u étant l'indice le long de la coupe (voir tools/generer_vague3d.py).
class_name VagueForme
extends RefCounted

const U_PIED := 36.0      # début de la face
const U_LEVRE := 80.0     # fin de la face, racine de la lèvre
const U_BOUT := 103.0     # bout de la lèvre (dessous)

var fv: Dictionary
var H := 2.2              # hauteur au déferlement (m)
var c := 5.0              # vitesse de l'onde (m/s)
var v_deroule := 4.0
var tf := 0.7
var creux_max := 1.0
var casse := 1.0
var periode := 10.0
# État à l'instant présent
var t := 0.0              # secondes depuis le début de la cassure
var temps := 0.0
var vie := 1.0
var creux := 1.0
var reste := 1.0
var z_monde := 0.0

var _d: PackedFloat32Array
var _bruit := PackedFloat32Array()   # ligne de la texture d'eau qui irrégularise la cassure
var _nu: int
var _na: int
# Coupe visée par viser()
var a := 0.0
var _i := 0
var _f := 0.0
var _l := 1.0
var _h := 1.0
var _o := Vector2.ZERO
var _z := 0.0

func _init(config: Dictionary, donnees: PackedFloat32Array, eau: Image) -> void:
	fv = config
	_d = donnees
	_nu = fv.points
	_na = fv.ages
	var n := eau.get_width()
	var y := 0.37 * n - 0.5
	for x in n:
		_bruit.append(lerpf(eau.get_pixel(x, int(y)).a, eau.get_pixel(x, int(y) + 1).a, fposmod(y, 1.0)))
	t = -fv.montee_s

func regler(sim: HouleSim, v: float, vitesse_onde: float) -> void:
	H = maxf(sim.H_casse if sim.i_casse >= 0 else sim.H0, 0.3)
	periode = sim.T
	v_deroule = v
	c = vitesse_onde
	tf = sqrt(2.0 * H / 9.81)
	creux_max = smoothstep(0.3, 0.65, sim.iribarren)   # du glissant au tube bien formé
	casse = 0.0 if sim.type_deferlement == 2 else 1.0
	avancer(0.0)

func duree() -> float:
	return fv.ride_periodes * periode

func nouvelle_vague(depuis: float) -> void:
	z_monde += v_deroule * maxf(t, 0.0) + 37.0
	t = depuis
	avancer(0.0)

func avancer(dt: float) -> void:
	temps += dt
	t += dt
	var fin := duree()
	var fin_s: float = fv.fin_s
	vie = lerpf(0.3, 1.0, smoothstep(-fv.montee_s, 0.0, t)) * lerpf(1.0, 0.3, smoothstep(fin, fin + fin_s, t))
	creux = creux_max * (1.0 - smoothstep(fin - 1.0, fin + 1.5, t))   # le tube se referme à la fin
	reste = 1.0 - smoothstep(fin + 0.3 * fin_s, fin + fin_s, t)

## Position de la cassure le long de la crête.
func z_cassure() -> float:
	return v_deroule * maxf(t, 0.0)

func age_en(z: float) -> float:
	var age := (t - absf(z) / v_deroule) / tf
	var x := (z + z_monde) * 0.045 * _bruit.size() - 0.5
	var i := int(floorf(x))
	var n := _bruit.size()
	var g := lerpf(_bruit[posmod(i, n)], _bruit[posmod(i + 1, n)], x - i) - 0.5
	age += g * 1.6 * smoothstep(-3.0, 0.5, age)
	return lerpf(minf(age, -3.5), age, casse)

## Choisit la coupe à l'abscisse z ; pt() et attribut() la lisent ensuite.
func viser(z: float) -> void:
	_z = z
	a = age_en(z)
	var q := clampf((a - fv.age_min) / (fv.age_max - fv.age_min), 0.0, 1.0) * (_na - 1)
	_i = mini(int(q), _na - 2)
	_f = q - _i
	_h = H * vie * lerpf(0.30, 1.0, exp(minf(a + 1.5, 0.0) / 9.0))
	_l = H * lerpf(1.25, 1.0, vie)
	var s := (z + z_monde) / H
	_o = Vector2(0.16 * sin(s * 0.47 + temps * 0.21 + 1.3) + 0.07 * sin(s * 1.31 - temps * 0.33),
		0.085 * sin(s * 0.62 + temps * 0.17) + 0.055 * sin(s * 1.43 - temps * 0.29 + 0.7) + 0.028 * sin(s * 3.10 + temps * 0.55 + 2.1))
	_o *= lerpf(1.0, 0.55, smoothstep(-2.0, 1.0, a))

func _brut(plan: int, u: int, canal: int) -> float:
	var k := (_i * _nu + u) * 4 + canal
	var bloc := _nu * _na * 4
	var p := lerpf(_d[plan * bloc + k], _d[plan * bloc + k + _nu * 4], _f)
	var s := lerpf(_d[(plan + 2) * bloc + k], _d[(plan + 2) * bloc + k + _nu * 4], _f)
	return lerpf(s, p, creux)

func _lu(plan: int, u: float, canal: int) -> float:
	u = clampf(u, 0.0, _nu - 1.001)
	var i := int(u)
	return lerpf(_brut(plan, i, canal), _brut(plan, i + 1, canal), u - i)

func pt(u: float) -> Vector3:
	var y := _lu(0, u, 1)
	return Vector3(_lu(0, u, 0) * _l + _o.x * H * vie * smoothstep(0.0, 1.0, y), y * _h * (1.0 + _o.y), _z)

func ecume(u: float) -> float:
	return _lu(0, u, 2) * reste

func arc(u: float) -> float:
	return _lu(1, u, 1) * H
