## Le moniteur : il sait faire chaque figure, étape par étape, d'après l'état du surfeur. Aucun nœud.
## `suivre` donne le geste du moment ; l'école s'en sert pour la démonstration, puis pour guider le joueur, les bancs pour vérifier.
class_name Moniteur
extends RefCounted

const Pilote := preload("res://tools/pilote.gd")
const LECONS := ["bas", "haut", "derapage", "retour", "rebond", "floater", "aerien", "aerien360", "pompe"]
const RESUMES := {
	"bas": "Descendre, puis remonter d'un coup : tout part de là",
	"haut": "Remonter, puis replonger juste sous la crête",
	"derapage": "En haut, l'arrière de la planche décroche",
	"retour": "Loin devant, revenir vers la mousse, puis repartir",
	"rebond": "Revenir jusqu'à la mousse, elle te renvoie",
	"floater": "Passer par-dessus une partie qui casse",
	"aerien": "Décoller de la crête et retomber sur la face",
	"aerien360": "Un tour complet en l'air avant de retomber",
	"pompe": "Gagner de la vitesse quand la vague va trop vite",
}
const GESTES := {
	"file": "File devant : pouce vers l'avant",
	"descend": "Descends : pouce en bas",
	"monte": "Remonte : pouce tout en haut",
	"replonge": "Replonge : pouce en bas",
	"renverse": "D'un coup : pouce en bas et en arrière",
	"reprise": "Relâche : pouce vers l'avant",
	"reviens": "Reviens : pouce en arrière",
	"tape": "La mousse est là : pouce tout en haut",
	"attends": "Longe la crête : pouce en haut et vers l'avant",
	"flotte": "Sur la lèvre : garde le pouce en haut",
	"quitte": "Redescends avec elle : pouce en bas",
	"saute": "Tout en haut, bien droit, et garde",
	"vole": "Reviens vers l'avant pour te poser",
	"tourne": "Tourne : pouce en arrière, garde",
	"flechis": "Vers l'avant et en bas : fléchis",
	"redresse": "Vers l'avant et en haut : pousse !",
	"repars": "Repars : pouce vers l'avant",
}

var figure := ""
var phase := "file"
var tenue := 0.38            # dérapage : temps pouce renversé
var loin := -1.3             # avance à prendre avant de commencer (âge du déferlement)
var age_tape := 0.8          # rebond : où il remonte vers la mousse
var avant := 0.7            # floater : pouce vers l'avant en attendant la mousse
var tour_fini := 300.0       # 360 : où relâcher
var tenue_levre := 0.9       # floater : temps passé sur la partie qui casse
var _casse := 0.0
var essais := 0
var _base := Pilote.new(-0.9)
var _t := 0.0
# Ce qu'on a vu passer, pour expliquer un échec.
var _bas := 1.0
var _haut := 0.0
var _haut_pouce := 9.0       # temps depuis que le pouce était en haut, une fois la crête proche
var _coup := false           # pouce renversé en haut de la vague
var _lent := false
var _travers := 0.0
var _recul := 0.0
var _mousse := false
var _vole := 0.0
var _leve := 0.0             # temps passé sur la lèvre

func _init(quoi: String) -> void:
	figure = quoi
	loin = {"rebond": -1.0, "pompe": 9.0, "floater": -0.9, "retour": -2.0}.get(quoi, -1.3)

func _aller(p: String) -> void:
	phase = p
	_t = 0.0

func suivre(s: Surfeur, dt: float) -> Vector2:
	_t += dt
	var f := s.vague
	var h := s.p.y / maxf(f._h, 0.2)
	var tenir := clampf((0.55 - h) * 1.5 - s.v.dot(s.tu) * 0.3, -0.6, 0.6)
	var fuite := 0.0 if f.a < 0.2 else 0.4       # rattrapé : on file davantage
	match phase:
		"file":
			var place := h > 0.45 or figure in ["retour", "rebond"]      # partir d'en haut, pour avoir où descendre
			if (f.a < loin and place) or (_t > 4.0 and (figure == "rebond" or f.a < -0.7)):
				_aller("reviens" if figure in ["retour", "rebond"] else ("flechis" if figure == "pompe" else "descend"))
			return Vector2(1, tenir)
		"descend":
			if h < 0.3 or _t > 2.5:
				_aller("monte")
			return Vector2(0.6 + fuite, -0.9)
		"monte":
			if figure == "bas":
				if h > 0.65:
					essais += 1
					_aller("repars")
			elif figure == "floater":
				if h > 0.55:
					_aller("attends")
			elif figure.begins_with("aerien"):
				if h > 0.5:
					_aller("saute")
			elif h > 0.62 and s.v.dot(s.tu) > 0.5:
				essais += 1
				_aller("renverse" if figure == "derapage" else "replonge")
			elif _t > 2.5:
				_aller("file")
			return Vector2(0.1 if figure.begins_with("aerien") else 0.5, 1.0)
		"saute":
			if s.vol > 0.0:
				essais += 1
				_aller("vole" if figure == "aerien" else "tourne")
			elif _t > 1.2:
				_aller("file")
			return Vector2(0.1, 1.0)
		"flechis":
			if _t > 0.42:
				_aller("redresse")
			return Vector2(0.8, -0.6)
		"redresse":
			if _t > 0.42:
				essais += 1
				_aller("flechis")
			return Vector2(0.8, 0.6)
		"tourne":
			if s.tour > tour_fini or s.vol <= 0.0:
				_aller("vole")
			return Vector2(-1.0, 0.0)
		"vole":
			if s.vol <= 0.0:
				_aller("repars")
			return Vector2(0.8, 0.0)
		"attends":
			if s.flotte > 0.0:
				essais += 1
				_casse = 0.0
				_aller("flotte")
			elif _t > 3.0:
				_aller("descend")
			return Vector2(avant if f.a > -0.7 else 0.4, 0.75)
		"flotte":
			_casse += dt if f.a > 0.1 else 0.0
			if s.flotte <= 0.0:
				_aller("repars")
			elif _casse > tenue_levre or s.flotte > 3.5:
				_aller("quitte")
			return Vector2(0.7, 0.75)
		"quitte":
			if s.flotte <= 0.0:
				_aller("repars")
			return Vector2(0.7, -0.8)
		"replonge":
			if (s.v.dot(s.tu) < -1.5 and _t > 0.3) or _t > 1.2:
				_aller("repars")
			return Vector2(0.6, -0.9)
		"renverse":
			if s.glisse > tenue or _t > tenue + 0.5 or (_t > tenue and s.glisse <= 0.0):
				_aller("reprise")
			return Vector2(-0.7, -0.8)
		"reviens":
			if figure == "retour":
				if s.v.z < -1.0 and f.a > -1.2:
					essais += 1
					_aller("repars")
			elif s.v.z < -1.0 and f.a > age_tape:
				essais += 1
				_aller("tape")
			if _t > 3.5:
				_aller("file")
			return Vector2(-1, 0.3)
		"tape":
			if _t > 0.9 or s.v.z > 3.0:
				_aller("repars")
			return Vector2(0.4, 0.9)
	if _t > 0.8:                             # reprise, repars
		_aller("file")
	return Vector2(0.9, tenir)

func piloter(s: Surfeur) -> void:
	if s.etat == Surfeur.RAME or s.t_ride < 0.9:
		_base.piloter(s)
		_aller("file")
		return
	s.commande = suivre(s, 1.0 / 60.0)

static func nom(quoi: String) -> String:
	return "Pomper" if quoi == "pompe" else Figures.NOMS[quoi]

func reussie(s: Surfeur) -> Dictionary:
	if figure == "pompe":
		return {"qualite": 1.0} if s.pompes >= 3 else {}
	for x in s.figures.faites:
		if x.genre == figure:
			return x
	return {}

## À chaque pas de l'essai du joueur : ce qu'il fait vraiment.
func observer(s: Surfeur, dt: float) -> void:
	var h := s.p.y / maxf(s.vague._h, 0.2)
	_bas = minf(_bas, h)
	_haut = maxf(_haut, h if _bas < 0.4 else 0.0)
	_recul = minf(_recul, s.v.z)
	_mousse = _mousse or s.vague.ecume(s.u) > 0.1 or s.appui_mousse
	_vole = maxf(_vole, s.vol)
	_leve = maxf(_leve, s.flotte)
	_travers = maxf(_travers, s.travers if s.glisse > 0.0 else 0.0)
	_haut_pouce = 0.0 if s.commande.y > s.fs.derapage.haut_pouce else _haut_pouce + dt
	if s.commande.y < -s.fs.derapage.bas_pouce and h > 0.5:
		_coup = _coup or s.commande.x < -s.fs.derapage.bas_pouce
		_lent = _lent or _haut_pouce > s.fs.derapage.coup_sec_s

## Pourquoi ça n'a pas marché, en une phrase.
func diagnostic(s: Surfeur) -> String:
	if s.etat != Surfeur.DEBOUT and s.message != "" and not (figure == "derapage" and s.message.contains("travers")):
		return s.message + (" : file plus loin devant d'abord" if s.message.contains("lèvre") or s.message.contains("mousse") else "")
	match figure:
		"bas":
			return "Descends plus bas avant de remonter" if _bas > 0.35 else "Remonte plus fort : pouce tout en haut"
		"haut":
			if _bas > 0.4:
				return "Commence par descendre pour prendre de la vitesse"
			return "Monte plus haut avant de replonger" if _haut < 0.55 else "Replonge plus franchement : pouce tout en bas"
		"derapage":
			if s.etat == Surfeur.CHUTE:
				return "Tenu trop longtemps : relâche plus tôt vers l'avant"
			if _travers > 0.0:
				return "Presque : garde le pouce en bas et en arrière un peu plus longtemps"
			if _haut < 0.55:
				return "Attends d'être tout en haut de la vague"
			if not _coup:
				return "En haut, le pouce va en bas ET en arrière"
			return "Trop lent : passe du haut au bas d'un seul coup" if _lent else "Prends plus de vitesse en bas avant de monter"
		"retour":
			return "Garde le pouce en arrière jusqu'à faire demi-tour" if _recul > -0.8 else "File plus loin devant avant de revenir"
	if figure == "pompe":
		return "Presque : continue, du bas vers le haut, une fois par seconde" if s.pompes > 0 else "Garde le pouce vers l'avant, et passe franchement du bas vers le haut"
	if figure.begins_with("aerien"):
		if _vole <= 0.0:
			return "Prends plus de vitesse en bas" if _haut > 0.7 else "Garde le pouce tout en haut, droit, jusqu'à décoller"
		return "Pas fini : pouce en arrière dès le décollage" if figure == "aerien360" else "Presque : reste debout après la réception"
	if figure == "floater":
		if _leve > 0.0:
			return "Presque : reste plus longtemps sur la lèvre, pouce en haut"
		return "Monte plus haut : pouce en haut et vers l'avant" if _haut < 0.65 else "Pousse le pouce en haut ET vers l'avant, jusqu'à passer sur la lèvre"
	if _recul > -0.3:
		return "Garde le pouce en arrière jusqu'à faire demi-tour"
	return "Mets le pouce tout en haut dès que la mousse te touche" if _mousse else "Reviens plus loin, jusqu'à toucher la mousse"
