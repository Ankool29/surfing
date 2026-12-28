## Pilote d'une seule figure à la fois : « derapage » ou « rebond ». `essais` compte ses tentatives.
extends RefCounted

const Pilote := preload("res://tools/pilote.gd")
var figure := ""
var age_tape := 0.8         # rebond : où il remonte vers la mousse
var tenue := 0.32            # dérapage : temps pouce renversé
var essais := 0
var _base := Pilote.new(-0.9)
var _phase := "loin"
var _t := 0.0

func _init(quoi: String) -> void:
	figure = quoi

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
	var tenir := clampf((0.55 - h) * 1.5 - s.v.dot(s.tu) * 0.3, -0.6, 0.6)
	match _phase:
		"loin":
			s.commande = Vector2(1, tenir)
			if f.a < -1.3 or (_t > 4.0 and (figure == "rebond" or f.a < -0.7)):
				_aller("descend" if figure == "derapage" else "retour")
		"descend":
			s.commande = Vector2(0.6, -0.9)
			if h < 0.3 or _t > 1.0:
				_aller("monte")
		"monte":
			s.commande = Vector2(0.5, 1.0)
			if h > 0.62 and s.v.dot(s.tu) > 0.5:
				essais += 1
				_aller("renverse")
			elif _t > 1.6:
				_aller("loin")
		"renverse":
			s.commande = Vector2(-0.6, -0.8)
			if _t > tenue:
				_aller("reprise")
		"reprise":
			s.commande = Vector2(0.8, tenir)
			if _t > 0.8:
				_aller("loin")
		"retour":                            # il revient jusqu'à la mousse
			s.commande = Vector2(-1, 0.3)
			if s.v.z < -1.0 and f.a > age_tape:
				essais += 1
				_aller("tape")
			elif _t > 2.5:
				_aller("loin")
		"tape":
			s.commande = Vector2(0.4, 0.9)
			if _t > 0.9 or s.v.z > 3.0:
				_aller("loin")
