## Un tournoi : demi-finale puis finale, à quatre. Les deux premiers passent. Deux meilleures vagues, chacune sur 10. Aucun nœud.
## Les adversaires ont un niveau et un style ; leurs notes sont tirées au hasard autour. Réglages : data/circuit.json.
class_name Tournoi
extends RefCounted

const MANCHES := ["Demi-finale", "Finale"]

var ft: Dictionary
var region: String
var manche := 0
var passage := 0                 # vagues arrivées dans la manche
var surfeurs: Array[Dictionary] = []      # le joueur en premier : nom, style, niveau, notes
var dernier := ""                # ce que les autres viennent de faire
var _r := RandomNumberGenerator.new()
var _base: float
var _creux: float
var _libres: Array

func _init(circuit: Dictionary, ou: String, graine: int, creux := 0.0) -> void:
	ft = circuit.tournoi
	region = ou
	_base = circuit.regions[ou].adversaires
	_creux = creux
	_r.seed = graine
	_libres = ft.prenoms.duplicate()
	surfeurs = [{"nom": "Toi", "style": "", "niveau": 0.0, "notes": []}, _adversaire(), _adversaire(), _adversaire()]

func _adversaire() -> Dictionary:
	var nom: String = _libres.pop_at(_r.randi() % _libres.size())
	return {"nom": nom, "style": ft.styles.keys()[_r.randi() % ft.styles.size()], "niveau": _base + ft.finale * manche + _r.randf_range(-0.3, 0.3), "notes": []}

static func total(s: Dictionary) -> float:
	var n: Array = s.notes.duplicate()
	n.sort()
	n.reverse()
	var t := 0.0
	for x: float in n.slice(0, 2):
		t += x
	return t

func classement() -> Array[Dictionary]:
	var c := surfeurs.duplicate()
	c.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return total(a) > total(b) or total(a) == total(b) and surfeurs.find(a) < surfeurs.find(b))
	return c

func rang() -> int:
	return classement().find(surfeurs[0]) + 1

## Une vague est passée : `note` si le joueur l'a surfée, −1 s'il l'a laissée. `grosse` : sa taille, 1 pour la normale.
func passer(note: float, taille: float) -> void:
	passage += 1
	if note >= 0.0:
		surfeurs[0].notes.append(note)
	# Un adversaire surfe la vague d'à côté ; celle que le joueur laisse est prise aussi, et une grosse rapporte.
	var phrases: PackedStringArray = []
	for laissee: bool in ([false] if note >= 0.0 else [true, false]):
		var qui := _a_qui()
		if qui.is_empty():
			continue
		var st: Dictionary = ft.styles[qui.style]
		var x: float = qui.niveau + st.niveau + st.tube * clampf(_creux, 0.0, 2.0) + _r.randfn(0.0, st.ecart)
		if laissee:
			x += (taille - 1.0) * ft.grosse
		x = snappedf(clampf(x, 0.3, 9.9), 0.1)
		qui.notes.append(x)
		phrases.append("%s %s : %s" % [qui.nom, "prend ta vague" if laissee else "surfe à côté", ecrire(x)])
	dernier = "\n".join(phrases)

## L'adversaire qui a le moins surfé, tant qu'il lui reste des vagues.
func _a_qui() -> Dictionary:
	var mieux := {}
	for s in surfeurs.slice(1):
		if s.notes.size() < ft.vagues and (mieux.is_empty() or s.notes.size() < mieux.notes.size()):
			mieux = s
	return mieux

func finie() -> bool:
	return surfeurs[0].notes.size() >= ft.vagues or passage >= ft.passages

## Le joueur a fini : les autres surfent ce qui reste.
func conclure() -> void:
	while passage < ft.passages:
		passer(-1.0, 1.0)

## Les deux premiers se retrouvent en finale, avec deux nouveaux.
func suivante() -> void:
	manche += 1
	passage = 0
	dernier = ""
	var autre: Dictionary = classement().slice(0, 2).filter(func(s: Dictionary) -> bool: return s != surfeurs[0])[0]
	autre.niveau += ft.finale
	surfeurs = [surfeurs[0], autre, _adversaire(), _adversaire()]
	for s in surfeurs:
		s.notes = []

## Où il en est, et la note qu'il faut pour passer.
func situation() -> String:
	var t := total(surfeurs[0])
	if rang() <= 2 and passage > 0 and t > 0.0:
		return "Tu es %s, tu passes pour l'instant" % ["1er", "2e"][rang() - 1]
	var autres := surfeurs.slice(1).map(total)
	autres.sort()
	autres.reverse()
	var n: Array = surfeurs[0].notes
	var il_faut: float = snappedf(autres[1] - (n.max() if n.size() > 0 else 0.0) + 0.1, 0.1)
	if autres[1] <= 0.0:
		return "Les deux premiers passent"
	return "Tu es %de, il te faut %s" % [rang(), ("un " + ecrire(il_faut)) if il_faut <= 10.0 else "deux bonnes vagues"]

static func ecrire(x: float) -> String:
	return ("%.1f" % x).replace(".", ",")
