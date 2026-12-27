## Une journée : une météo, plusieurs spots orientés différemment, leur note et le score des vagues. Aucun nœud.
class_name Journee
extends RefCounted

var fj: Dictionary
var fp: Dictionary                   # data/plage.json, pour préparer les champs de la vue de la plage
var tempete := {}
var houle := Vector2.ZERO            # hauteur, période au large
var vent := VentSim.new()            # vent du jour, rapporté à la côte moyenne
var spots: Array[SpotSim] = []
var orientations := PackedFloat32Array()
var noms: PackedStringArray = []
var champs: Array = []               # textures de la vue de la plage, préparées en tâche de fond
var notes: Array[Dictionary] = []
var cote := Cote.new()               # vrais fonds et marée du jour
var cles: PackedStringArray = []     # par spot : sa clé dans data/cote.json, vide si le fond est inventé
var tailles: Array = []              # par spot : le même avec une petite, une normale et une grosse houle
var serie := Series.unie()           # taille de chaque vague du jour, dans l'ordre d'arrivée
var ambiance := "couchant"
var arret := false                   # journée abandonnée : inutile de finir le calcul
var ordre: Array[int] = []           # ordre de calcul
var prets := 0

func _init(config := {}) -> void:
	fj = config if config.size() > 0 else JSON.parse_string(FileAccess.get_file_as_string("res://data/journee.json"))
	fp = JSON.parse_string(FileAccess.get_file_as_string("res://data/plage.json"))

## Tire la météo et prépare les places ; calculer() remplit ensuite les spots, un par un.
func tirer(graine: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = graine
	tempete = vent.tirer(r)
	houle = vent.houle(tempete.force, tempete.taille, tempete.duree, tempete.distance)
	ambiance = _ciel(graine)
	serie = Series.tirer(graine, tempete.distance, fj.series)
	cote.tirer(graine)
	var n: int = fj.spots
	var reels: Array = fj.reels.duplicate()
	var familles := [0, 1, 2, r.randi() % 3]
	var libres: Array = fj.noms.duplicate()
	for i in n:
		var k := r.randi() % familles.size()
		var s := SpotSim.new(HouleSim.new(HouleSim.charger_constantes(), 8))
		s.famille = familles.pop_at(k)
		s.graine = r.randi() % 1000000
		spots.append(s)
		orientations.append(r.randf_range(-1.0, 1.0) * fj.orientation_max)
		noms.append("%s %s" % [["Pointe", "Récif", "Plage"][s.famille], libres.pop_at(r.randi() % libres.size())])
		cles.append("")
		champs.append([])
		tailles.append([])
		notes.append({})
		ordre.insert(r.randi() % (i + 1), i)
	# Les vrais spots prennent la place des premiers calculés : le dernier peut être refait tant que rien n'est surfable.
	for k in mini(reels.size(), n - 1):
		var i := ordre[k]
		cles[i] = reels[k]
		noms[i] = cote.fc.spots[reels[k]].nom
		orientations[i] = cote.fc.spots[reels[k]].orientation

## À lancer en tâche de fond : `prets` avance à chaque spot terminé.
func calculer() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = spots[0].graine
	var meilleure := 0.0
	for rang in spots.size():
		var i := ordre[rang]
		var essais: int = fj.essais if rang == spots.size() - 1 else 1
		for e in essais:
			_faire(i, r, e > 0)
			# Au moins un spot vaut le déplacement : le dernier calculé est refait tant qu'il le faut.
			if maxf(meilleure, notes[i].note) >= fj.note_mini:
				break
			spots[i].graine += 1000
			orientations[i] = r.randf_range(-1.0, 1.0) * fj.orientation_max
		meilleure = maxf(meilleure, notes[i].note)
		champs[i] = VuePlage.champs(spots[i], fp)
		prets = rang + 1
	for i in ordre:
		var t := []
		for f: float in fj.series.calculees:
			if arret:
				return
			t.append(spots[i] if f == 1.0 else spots[i].variante(f))
		tailles[i] = t

## Le ciel va avec le temps : tempête proche et vent fort, grain ; l'un des deux, gris ; sinon, ciel clair à une heure au hasard.
func _ciel(graine: int) -> String:
	var c: Dictionary = fj.ambiances
	var r := RandomNumberGenerator.new()
	r.seed = hash([graine, "ciel"])
	var pres: bool = tempete.distance < c.pres_km
	if pres and vent.force > c.vent_fort:
		return "grain"
	if vent.force > c.vent_fort or (pres and vent.force > c.vent_frais):
		return "grain" if r.randf() < 0.35 else "gris"
	if pres and r.randf() < 0.35:
		return "gris"
	return c.claires[r.randi() % c.claires.size()]

## Une vague du spot i, dans un sens, à la taille donnée par la série.
func vague(i: int, sens: int, facteur: float) -> Dictionary:
	var f := 1.0
	var s := spots[i]
	if tailles[i].size() > 0:                # sinon le calcul n'est pas fini : la vague normale, à l'échelle
		for k in tailles[i].size():
			var g: float = fj.series.calculees[k]
			if absf(g - facteur) < absf(f - facteur):
				f = g
				s = tailles[i][k]
	var normale := spots[i].vague_vers(sens, spots[i].nz / 2)
	var r := s.vague_vers(sens, normale.debut).duplicate()
	r.H *= facteur / f
	return r

## Rang dans la série de la première des `passages` vagues à venir : on n'attend jamais dix vagues pour rien.
func premiere(depuis: int) -> int:
	for k in range(depuis, depuis + Series.N):
		for p in range(2, int(fj.passages)):
			if serie[posmod(k + p, Series.N)] >= fj.series.belle:
				return k
	return depuis

func _faire(i: int, r: RandomNumberGenerator, sur_mesure := false) -> void:
	var s := spots[i]
	if cles[i] != "":
		_faire_reel(i)
		return
	# Chaque fond a sa houle de prédilection : certains spots marchent petits, d'autres gros.
	s.sim.H0 = r.randf_range(fj.taille_habituelle[0], fj.taille_habituelle[1])
	s.sim.T = 11.0
	if sur_mesure:
		s.sim.H0 = houle.x
		s.sim.T = houle.y
	s.direction = 0.0
	s.vent.force = 0.0
	s.nouveau(s.famille, s.graine)
	_meteo(i)
	s.propager()
	notes[i] = noter(s)

func _meteo(i: int) -> void:
	var s := spots[i]
	s.sim.H0 = houle.x
	s.sim.T = houle.y
	s.direction = (tempete.direction if cles[i] == "" else cote.direction) - orientations[i]
	s.vent.force = vent.force
	s.vent.direction = rad_to_deg(angle_difference(deg_to_rad(orientations[i]), deg_to_rad(vent.direction)))

## Un vrai spot : le fond ne change pas, on cherche le pic du jour le long de la plage.
func _faire_reel(i: int) -> void:
	var s := spots[i]
	_meteo(i)
	var f := cote.lire(cles[i])
	var mieux := -1.0
	var garde: float = 0.5 * (f.places[0] + f.places[1])
	var ou: float = f.places[0]
	while ou <= f.places[1] and not arret:
		cote.poser(s, f, ou)
		if cote.sable(s, f) > 0.4:
			s.propager()
			var n: Dictionary = noter(s)
			if n.note > mieux:
				mieux = n.note
				garde = ou
		ou += f.places[2]
	cote.poser(s, f, garde)
	s.propager()
	notes[i] = noter(s)

## Note sur 100 et raison, d'après la meilleure vague du spot.
func noter(s: SpotSim) -> Dictionary:
	if s.rides.is_empty():
		var casse := 0
		for x in s.x_casse:
			casse += int(x >= 0.0)
		return {"note": 0.0, "raison": "la houle passe sans casser" if casse < s.nz / 5 else "la vague ferme d'un coup"}
	var q := s.rides[0]
	var v := Vector2.from_angle(deg_to_rad(s.vent.direction)) * s.vent.force
	var clapot := VueVague.clapot_de(v)
	var f := {
		"taille": lerpf(0.25, 1.0, smoothstep(0.5, 1.7, q.H)),
		"duree": 1.0 - exp(-q.duree / 11.0),
		"creux": 0.65 + 0.35 * minf(q.creux / 1.4, 1.0),
		"vent": 1.0 - 0.65 * clapot,
		"allure": lerpf(0.6, 1.0, smoothstep(36.0, 46.0, q.angle))}
	var note := 100.0
	var pire := "taille"
	for cle: String in f:
		note *= f[cle]
		if f[cle] < f[pire]:
			pire = cle
	var raison: String = {"taille": "vagues trop petites", "duree": "vagues trop courtes", "creux": "vague molle", "vent": "trop de vent de mer" if absf(v.y) < absf(v.x) else "vent de côté gênant", "allure": "vague trop rapide"}[pire]
	if f[pire] > 0.72:
		raison = "longue, " + ("creuse" if q.creux > 0.7 else "douce") + (" et lisse" if clapot < 0.15 else " mais un peu hachée")
	return {"note": note, "raison": raison}

func score(s: Surfeur) -> int:
	var b: Dictionary = fj.score
	if s.t_ride <= 0.0:
		return 0
	return roundi(s.t_ride * b.seconde + s.t_tube * b.tube + s.figures.points() + maxf(s.v_max * 3.6 - b.vitesse_min, 0.0) * b.vitesse)

## D'où viennent les points d'une vague, en une ligne.
func detail(s: Surfeur) -> String:
	var parts: PackedStringArray = []
	var reste := score(s)
	for genre: String in ["retour", "haut", "bas"]:
		var n := 0
		var p := 0.0
		for x in s.figures.faites:
			if x.genre == genre:
				n += 1
				p += x.points
		if n > 0:
			parts.append("%s%s : %d" % [Figures.NOMS[genre], " ×%d" % n if n > 1 else "", roundi(p)])
			reste -= roundi(p)
	if s.t_tube > 0.3:
		parts.append("Tube : %d" % roundi(s.t_tube * fj.score.tube))
		reste -= roundi(s.t_tube * fj.score.tube)
	parts.append("Temps et vitesse : %d" % reste)
	return "     ".join(parts)

## Indices des spots, du meilleur au moins bon.
func classement() -> Array[int]:
	var c: Array[int] = []
	for i in spots.size():
		c.append(i)
	c.sort_custom(func(a: int, b: int) -> bool: return notes[a].note > notes[b].note)
	return c
