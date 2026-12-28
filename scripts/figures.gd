## Reconnaît les figures d'après la trajectoire du surfeur (jamais d'après le geste) et leur donne des points. Aucun nœud.
## Repère de la vague : le long de la crête (vz, > 0 vers l'épaule) et le long de la face (vy, > 0 vers la crête).
## Réglages : data/surfeur.json, « figures ». Principe : docs/ETAPE10.md.
class_name Figures
extends RefCounted

const NOMS := {"bas": "Virage en bas", "haut": "Virage en haut", "retour": "Retour", "derapage": "Dérapage", "rebond": "Rebond", "floater": "Floater", "aerien": "Aérien", "aerien360": "Aérien 360"}

var f: Dictionary
var faites: Array[Dictionary] = []   # genre, qualite (0 à 1), points
var _t := 0.0
var _sens := 0               # 1 monte, −1 descend
var _pointe := 0.0           # pente la plus forte de la trajectoire dans ce sens (degrés)
var _v_max := 0.0            # vitesse la plus forte dans ce sens
var _virage := {}            # virage en cours de vérification
var _retour := {}            # retour en cours
var _tape := {}              # rebond en cours
var _vol := {}               # aérien en cours, puis à tenir
var _flotte := {}            # floater en cours, puis à tenir
var _glisse := {}            # dérapage en cours, puis à tenir
var _recul := 0.0            # secondes passées à repartir vers la cassure
var _loin := 0.0             # vitesse vers l'épaule juste avant
var _t_bas := -10.0          # fin du dernier virage en bas

func _init(config: Dictionary) -> void:
	f = config

func recommencer() -> void:
	faites.clear()
	_t = 0.0
	_sens = 0
	_pointe = 0.0
	_v_max = 0.0
	_virage = {}
	_retour = {}
	_glisse = {}
	_flotte = {}
	_vol = {}
	_tape = {}
	_recul = 0.0
	_loin = 0.0
	_t_bas = -10.0

func points() -> float:
	var p := 0.0
	for x in faites:
		p += x.points
	return p

## À chaque pas de la glisse, debout.
func suivre(s: Surfeur, dt: float) -> void:
	_t += dt
	if _t < f.debut_s:                       # il se lève et descend : pas encore une figure
		return
	# Aérien : il compte s'il est encore debout après la réception.
	if s.vol > 0.0:
		if _vol.is_empty():
			_vol = {"v": _v_max, "duree": 0.0, "t": _t, "tour": 0.0}
			_v_max = 0.0
		_vol.duree = s.vol
		_vol.tour = s.tour
		_vol.t = _t
		_sens = 0
		_virage = {}
		_retour = {}
		_glisse = {}
		_recul = 0.0
		return
	if not _vol.is_empty() and _t - _vol.t > f.tenue_s:
		if _vol.duree > f.vol_s:
			_gagner("aerien360" if _vol.tour > f.tour_360 else "aerien", smoothstep(0.0, 1.0, _vol.duree / f.vol_ref) * clampf(_vol.v / f.v_ref, 0.0, 1.0))
		_vol = {}
	# Floater : le temps passé sur la partie cassée ; il compte s'il est encore debout après.
	if s.flotte > 0.0:
		if _flotte.is_empty():
			_flotte = {"v": _v_max, "duree": 0.0, "t": _t}
			_v_max = 0.0
		if s.vague.a > f.floater_age:
			_flotte.duree += dt
		_flotte.t = _t
		_sens = 0
		_virage = {}
		_retour = {}
		_glisse = {}
		_recul = 0.0
		return
	if not _flotte.is_empty() and _t - _flotte.t > f.tenue_s:
		if _flotte.duree > f.floater_s:
			_gagner("floater", smoothstep(0.0, 1.0, _flotte.duree / f.floater_ref) * clampf(_flotte.v / f.v_ref, 0.0, 1.0))
		_flotte = {}
	var vz := s.v.z
	var vy := s.v.dot(s.tu)
	var haut: float = s.p.y / maxf(s.vague._h, 0.2)
	var a := s.vague.a
	var v := s.vitesse_sol()
	var pente := rad_to_deg(atan2(vy, maxf(vz, f.vz_mini)))
	var seuil: float = f.seuil_v * sqrt(maxf(s.vague.H, 0.5) / 2.0)
	# Virages en bas et en haut : la trajectoire change de sens sur la face.
	var sens := 1 if vy > seuil else (-1 if vy < -seuil else 0)
	if sens != 0 and sens != _sens:
		_clore_virage()
		if _sens != 0:
			_virage = {"genre": "bas" if sens > 0 else "haut", "de": _pointe, "vers": pente, "v": _v_max, "haut": haut, "a": a, "t": _t}
		_sens = sens
		_pointe = pente
		_v_max = v
	elif _sens != 0:
		_pointe = maxf(_pointe, pente) if _sens > 0 else minf(_pointe, pente)
		_v_max = maxf(_v_max * (1.0 - 0.5 * dt), v)
	if not _virage.is_empty():
		_virage.vers = maxf(_virage.vers, pente) if _virage.genre == "bas" else minf(_virage.vers, pente)
		_virage.a = maxf(_virage.a, a)
		if _t - _virage.t > f.tenue_s:
			_clore_virage()
	# Dérapage : il remplace le virage en haut ; il compte quand le rail a repris.
	if s.glisse > 0.0:
		if _glisse.is_empty():
			_glisse = {"angle": 0.0, "v": _v_max, "a": a, "t": _t}
		_glisse.angle = maxf(_glisse.angle, s.travers)
		_glisse.t = _t
		_virage = {}
		_recul = 0.0
	elif not _glisse.is_empty():
		_virage = {}
		_recul = 0.0
		if _t - _glisse.t > f.tenue_s:
			if _glisse.angle > f.derapage_angle:
				_gagner("derapage", smoothstep(0.2, 1.0, _glisse.angle / f.derapage_ref) * clampf(_glisse.v / f.v_ref, 0.0, 1.0) * lerpf(0.35, 1.0, smoothstep(f.place_loin, f.place_pres, _glisse.a)))
			_glisse = {}
	# Rebond : la mousse l'a renvoyé ; il remplace le retour qui y a mené.
	if s.rebond <= 0.0:
		_tape = {}
	elif s.rebond > f.rebond_elan:
		if _tape.is_empty():
			_tape = {"v": _v_max, "t": -1.0, "compte": false}
		if vz < f.reprise_v or s.mousse > 0.5:
			_tape.t = -1.0
		elif _tape.t < 0.0:
			_tape.t = _t
		if not _tape.compte:
			_retour = {}
			_recul = 0.0
			if _tape.t >= 0.0 and _t - _tape.t > f.tenue_s:
				_tape.compte = true
				_gagner("rebond", clampf(_tape.v / f.v_ref, 0.0, 1.0) * lerpf(0.5, 1.0, smoothstep(f.rebond_elan, f.rebond_ref, s.rebond)))
	# Retour : il repart vers la cassure depuis l'épaule, puis reprend sa route.
	_loin = maxf(_loin * (1.0 - 0.4 * dt), vz)
	_recul = _recul + dt if vz < -f.retour_v else 0.0
	if _retour.is_empty():
		if _recul > f.retour_s and a < f.retour_age and _loin > f.retour_elan:
			_retour = {"a": a, "v": _v_max, "t": -1.0}
			_virage = {}                     # le demi-tour fait partie du retour
	else:
		_retour.a = maxf(_retour.a, a)
		_virage = {}
		if _retour.t < 0.0 and vz > f.reprise_v:
			_retour.t = _t
		if _retour.t >= 0.0 and _t - _retour.t > f.tenue_s:
			var place := smoothstep(f.retour_loin, f.retour_pres, _retour.a)
			_gagner("retour", clampf(_retour.v / f.v_ref, 0.0, 1.0) * lerpf(0.35, 1.0, place))
			_retour = {}
			_loin = 0.0

func _clore_virage() -> void:
	var q := _virage
	_virage = {}
	if q.is_empty() or _t - q.t < 0.2:
		return
	var angle: float = absf(q.vers - q.de)
	var place := lerpf(0.35, 1.0, smoothstep(f.place_loin, f.place_pres, q.a))
	if q.genre == "bas":
		if angle < f.angle_bas or q.haut > f.haut_bas:
			return
		_t_bas = _t
	elif angle < f.angle_haut or q.haut < f.haut_haut:
		return
	_gagner(q.genre, smoothstep(0.3, 1.0, angle / f.angle_ref) * clampf(q.v / f.v_ref, 0.0, 1.0) * place)

func _gagner(genre: String, qualite: float) -> void:
	if qualite < f.qualite_mini:
		return
	var vol := genre.begins_with("aerien")      # les sauts se comptent ensemble : les enchaîner ne remplace pas un beau ride
	var n := 0
	for x in faites:
		n += int(x.genre == genre or vol and String(x.genre).begins_with("aerien"))
	var suite: Array = f.repetition_vol if vol else f.repetition
	var p: float = f.points[genre] * qualite * suite[mini(n, suite.size() - 1)]
	if genre != "bas" and _t - _t_bas < f.elan_s:
		p *= f.elan
	faites.append({"genre": genre, "qualite": qualite, "points": p})
