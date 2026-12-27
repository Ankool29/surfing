## Pilote qui enchaîne les figures : virages en bas et en haut, puis un retour. « droit » : il file sans tourner.
## `reussies` compte ce qu'il a vraiment fait, pour le comparer à ce que Figures reconnaît.
extends RefCounted

const Pilote := preload("res://tools/pilote.gd")
var droit := false
var reussies := {"bas": 0, "haut": 0, "retour": 0}
var _base := Pilote.new(-0.9)
var _phase := "loin"
var _t := 0.0
var _tour := 0
var _recule := false

func _init(tout_droit := false) -> void:
	droit = tout_droit

func _aller(p: String) -> void:
	_phase = p
	_t = 0.0

func piloter(s: Surfeur) -> void:
	if s.etat == Surfeur.RAME or s.t_ride < 0.9:
		_base.piloter(s)
		_aller("loin")
		return
	_t += 1.0 / 60.0
	var f := s.vague
	var h := s.p.y / maxf(f._h, 0.2)
	var vy := s.v.dot(s.tu)
	var tenir := clampf((0.55 - h) * 1.5 - vy * 0.3, -0.6, 0.6)
	if droit:
		s.commande = Vector2(clampf((f.a + 1.6) * f.tf * f.v_en(s.z) * 0.5 + (f.v_en(s.z) - s.v.z) * 0.35, -0.3, 1.0), clampf(tenir, -0.34, 0.34))
		return
	match _phase:
		"loin":                              # il file pour prendre de l'avance
			s.commande = Vector2(1, tenir)
			if f.a < -1.6:
				_tour += 1
				_recule = false
				_aller("retour" if _tour % 2 == 0 else "descend")
		"descend":
			s.commande = Vector2(0.6, -0.9)
			if h < 0.3 or _t > 1.0:
				_aller("monte")
		"monte":
			s.commande = Vector2(0.6, 1.0)
			if h > 0.6:
				reussies.bas += 1
				_aller("replonge")
			elif _t > 1.6:
				_aller("loin")
		"replonge":
			s.commande = Vector2(0.6, -0.9)
			if vy < -1.5 and _t > 0.3:
				reussies.haut += 1
				_aller("loin")
			elif _t > 1.2:
				_aller("loin")
		"retour":
			s.commande = Vector2(-1, 0.4)
			_recule = _recule or s.v.z < -1.0
			if (_recule and f.a > -1.2) or _t > 1.5:
				reussies.retour += int(_recule)
				_aller("loin")
