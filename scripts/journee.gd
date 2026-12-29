## Une journée : une météo et une marée sur toute la côte, chaque spot et sa note, le score des vagues. Aucun nœud.
class_name Journee
extends RefCounted

var fj: Dictionary
var fp: Dictionary                   # data/plage.json, pour préparer les champs de la vue de la plage
var tempete := {}
var region := "finistere"
var _graine := 0
var niveau := 1                      # difficulté du jour au spot surfé, de 1 à 5 : elle multiplie les points
var houle := Vector2.ZERO            # hauteur, période au large (la plus grosse du jour)
var houles: Array[Vector3] = []      # toutes : hauteur, période, d'où elle vient (degrés au nord de l'ouest)
var vent := VentSim.new()            # vent du jour, rapporté à la côte moyenne
var spots: Array[SpotSim] = []
var orientations := PackedFloat32Array()
var noms: PackedStringArray = []
var champs: Array = []               # textures de la vue de la plage, préparées en tâche de fond
var notes: Array[Dictionary] = []
var cote: Cote                       # vrais fonds et marée du jour
var cles: PackedStringArray = []     # par spot : sa clé dans data/cote.json
var tailles: Array = []              # par spot : le même avec une petite, une normale et une grosse houle
var serie := Series.unie()           # taille de chaque vague du jour, dans l'ordre d'arrivée
var ambiance := "couchant"
var arret := false                   # journée abandonnée : inutile de finir le calcul
var faits := PackedByteArray()       # par spot : 1 quand il est calculé
var seul := -1                       # tournoi : un seul spot à calculer
var urgent := -1                     # spot que le joueur attend

func _init(ou := "finistere") -> void:
	region = ou
	cote = Cote.new(region)
	fj = JSON.parse_string(FileAccess.get_file_as_string("res://data/journee.json"))
	fp = JSON.parse_string(FileAccess.get_file_as_string("res://data/plage.json"))

## Tire la météo et prépare les places ; calculer() remplit ensuite les spots, un par un.
func tirer(graine: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = graine
	_graine = graine
	cote.tirer(graine)
	if cote.fc.has("saisons"):
		var s: Array = cote.fc.saisons[r.randi() % cote.fc.saisons.size()]
		for h: Dictionary in s:
			var t := vent.tirer(r, h.merged({"vent": cote.fc.vent}))
			var v := vent.houle(t.force, t.taille, t.duree, t.distance)
			if houles.is_empty() or v.x > houle.x:
				tempete = t
				houle = v
				cote.direction = roundf(r.randfn(h.direction_houle[0], h.direction_houle[1]))
				houles.push_front(Vector3(v.x, v.y, cote.direction))
			else:
				houles.append(Vector3(v.x, v.y, roundf(r.randfn(h.direction_houle[0], h.direction_houle[1]))))
	else:
		tempete = vent.tirer(r)
		houle = vent.houle(tempete.force, tempete.taille, tempete.duree, tempete.distance)
		houles.append(Vector3(houle.x, houle.y, cote.direction))
	ambiance = _ciel(graine)
	serie = Series.tirer(graine, tempete.distance, fj.series)
	for cle: String in cote.fc.spots:
		spots.append(SpotSim.new(HouleSim.new(HouleSim.charger_constantes(), 8)))
		cles.append(cle)
		noms.append(cote.fc.spots[cle].nom)
		orientations.append(cote.fc.spots[cle].orientation)
		champs.append([])
		tailles.append([])
		notes.append({})
		faits.append(0)

func pret(i: int) -> bool:
	return faits[i] == 1

## À lancer en tâche de fond. Le spot demandé (`urgent`) d'abord, avec ses grosses et petites vagues ; puis les autres.
func calculer() -> void:
	if seul >= 0:
		preparer(seul)
		_varier(seul)
		return
	while not arret:
		var u := urgent
		if u >= 0 and faits[u] == 1 and tailles[u].is_empty():
			_varier(u)
		elif u >= 0 and faits[u] == 0:
			preparer(u)
		elif faits.has(0):
			preparer(faits.find(0))
		else:
			break
	for i in spots.size():
		if tailles[i].is_empty() and not arret:
			_varier(i)

func _varier(i: int) -> void:
	var t := []
	for f: float in fj.series.calculees:
		if arret:
			return
		t.append(spots[i] if f == 1.0 else spots[i].variante(f))
	tailles[i] = t

## Le vrai fond d'abord : on cherche les meilleurs pics du jour le long de la plage. Si la vague n'y tient pas la durée
## qui fait le caractère du spot (tirée au sort chaque jour), on met ce même fond en pointe, juste ce qu'il faut.
func preparer(i: int) -> void:
	var s := spots[i]
	var f := cote.lire(cles[i])
	var k: Dictionary = f.caractere
	var r := RandomNumberGenerator.new()
	r.seed = hash([_graine, cles[i]])
	var duree: float = r.randf_range(k.duree[0], k.duree[1])
	if r.randf() < fj.caractere.mauvais_jour:
		duree *= 0.45
	# La houle qui compte ici est celle qui arrive la plus haute, une fois l'abri compté.
	var ici := Vector3(0.0, houle.y, cote.direction)
	for h in houles:
		var reste := h.x * cote.abri(cles[i], h.z)
		if reste > ici.x:
			ici = Vector3(reste, h.y, h.z)
	# Petite ou grosse pour la région, elle reste dans ce que le spot sait donner.
	s.sim.H0 = lerpf(k.houle[0], k.houle[1], 1.0 - exp(-ici.x / fj.caractere.houle_m))
	s.sim.T = ici.y
	s.direction = clampf(ici.z - orientations[i], -fj.caractere.oblique, fj.caractere.oblique)
	s.vent.force = vent.force
	s.vent.direction = rad_to_deg(angle_difference(deg_to_rad(orientations[i]), deg_to_rad(vent.direction)))
	var essais: Array[Vector2] = []           # place, accord avec le caractère
	var ou: float = f.places[0]
	while ou <= f.places[1] and not arret:
		cote.poser(s, f, ou)
		if cote.sable(s, f) > 0.4:
			s.propager()
			essais.append(Vector2(ou, _accord(s, duree, k)))
		ou += f.places[2]
	essais.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y > b.y)
	if essais.is_empty():
		essais.append(Vector2(0.5 * (f.places[0] + f.places[1]), 0.0))
	var mieux: float = essais[0].y
	var garde := Vector3(essais[0].x, 0.0, 0.0)      # place, angle de la pointe (0 : fond d'origine), pic
	var c: Dictionary = fj.caractere
	var sens: int = k.sens if k.sens != 0 else (1 if r.randf() < 0.5 else -1)
	for e in essais.slice(0, int(c.places)):
		for ecart: float in c.ecarts:
			var angle := _angle_voulu(k) + ecart
			for part: float in c.pics:
				if arret or mieux > c.assez:
					break
				var pic := (0.5 - sens * part) * s.nz * s.dz
				cote.poser(s, f, e.x)
				_pointe(s, sens, angle, pic, duree)
				s.propager()
				var a := _accord(s, duree, k)
				if a > mieux:
					mieux = a
					garde = Vector3(e.x, angle, pic)
	cote.poser(s, f, garde.x)
	if garde.y > 0.0:
		_pointe(s, sens, garde.y, garde.z, duree)
	s.propager()
	notes[i] = noter(s)
	champs[i] = VuePlage.champs(s, fp)
	faits[i] = 1

func _pointe(s: SpotSim, sens: int, angle: float, pic: float, duree: float) -> void:
	var c: Dictionary = fj.caractere
	var angles := Vector2(c.autre_cote, angle) if sens > 0 else Vector2(angle, c.autre_cote)
	Cote.modeler(s, pic, angles, clampf(duree * c.avance_m_s, c.longueur[0], c.longueur[1]))

## Angle de déroulement voulu : lent pour débuter, rapide pour les experts.
func _angle_voulu(k: Dictionary) -> float:
	return fj.caractere.deroule[int(k.niveau) - 1]

## 1 : la vague dure ce que le jour demande, dans le sens du spot ; moins si elle est plus courte, plus longue, ou de l'autre côté.
func _accord(s: SpotSim, duree: float, k: Dictionary) -> float:
	var a := 0.0
	var sens: int = k.sens
	var cible := _angle_voulu(k)
	for r in s.rides:
		a = maxf(a, minf(r.duree / duree, sqrt(duree / r.duree)) * smoothstep(0.3, 0.8, r.H) * (1.0 if sens == 0 or r.sens == sens else 0.55)
			* (1.0 - fj.caractere.allure * minf(absf(r.angle - cible) / 20.0, 1.0)))
	return a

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

## Note sur 100 et raison, d'après la meilleure vague du spot.
func noter(s: SpotSim) -> Dictionary:
	var n := _qualite(s)
	n.niveau = 1
	for r in s.rides if s.rides.size() > 0 else [s.secours()]:      # la plus dure des deux vagues du spot
		n.niveau = maxi(n.niveau, difficulte(r))
	return n

## De 1 à 5 : hauteur, creux, vitesse de déroulement, et peu d'eau là où la lèvre retombe.
func difficulte(r: Dictionary) -> int:
	var d: Dictionary = fj.difficulte
	var x: float = d.hauteur[0] * r.H + d.hauteur[1] * r.H * r.H + d.creux * r.creux + d.vitesse * r.longueur / maxf(r.duree, 1.0)
	x += d.fond * smoothstep(d.fond_bornes[0], d.fond_bornes[1], r.H / maxf(r.get("fond", 99.0), 0.15))
	return 1 + d.seuils.filter(func(s: float) -> bool: return x >= s).size()

func _qualite(s: SpotSim) -> Dictionary:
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

## Une grosse vague rapporte plus : c'est ce qui récompense d'attendre la série.
func _prime(s: Surfeur) -> float:
	var t: Dictionary = fj.score.taille
	return clampf(t.base + t.par_metre * s.vague.H, t.limites[0], t.limites[1])

func score(s: Surfeur) -> int:
	return roundi(_brut(s) * _prime(s) * float(fj.score.niveaux[niveau - 1]))

func _brut(s: Surfeur) -> int:
	var b: Dictionary = fj.score
	if s.t_ride <= 0.0:
		return 0
	return roundi(s.t_ride * b.seconde + s.t_tube * b.tube + s.figures.points() + maxf(s.v_max * 3.6 - b.vitesse_min, 0.0) * b.vitesse)

## La note des juges, sur 10 : les points de la vague, rapportés à ce que le spot permet ce jour-là. Réglages : « note » de data/circuit.json.
func note(s: Surfeur, i: int, sens: int, n: Dictionary) -> float:
	if s.t_ride <= 0.0:
		return 0.0
	var r := spots[i].vague_vers(sens, spots[i].nz / 2)
	var permis: float = n.base + n.par_seconde * minf(r.duree, n.duree_max) + n.creux * maxf(r.creux - 1.0, 0.0)
	var t: Dictionary = fj.score.taille
	var normale := clampf(t.base + t.par_metre * r.H, t.limites[0], t.limites[1])
	var vues := {}
	for x in s.figures.faites:
		vues[x.genre] = true
	var q: float = _brut(s) * _prime(s) / normale / permis * (1.0 + minf(n.variete * maxi(vues.size() - 1, 0), n.variete_max))
	return snappedf(10.0 * (1.0 - exp(-n.force * q)), 0.1)

## Le jour du tournoi : on tire la météo jusqu'à une vraie vague au spot. Long : à lancer en tâche de fond.
static func de_tournoi(ou: String, cle: String, graine: int) -> Journee:
	var garde: Journee = null
	var mieux := -1.0
	for k in 6:
		var j := Journee.new(ou)
		j.tirer(hash([graine, k]))
		j.seul = j.cles.find(cle)
		j.preparer(j.seul)
		if j.spots[j.seul].rides.is_empty():
			continue
		var voulue: float = j.cote.lire(cle).caractere.duree[0]
		var bien: float = j.spots[j.seul].rides[0].duree / voulue
		if bien > mieux:
			mieux = bien
			garde = j
		if bien > 0.9:
			break
	if garde != null:
		garde._varier(garde.seul)
	return garde

## D'où viennent les points d'une vague, en une ligne.
func detail(s: Surfeur) -> String:
	var parts: PackedStringArray = []
	var reste := _brut(s)
	for genre: String in ["aerien360", "aerien", "rebond", "floater", "derapage", "retour", "haut", "bas"]:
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
	parts.append(("Vague de %.1f m : ×%.2f" % [s.vague.H, _prime(s)]).replace(".", ","))
	if niveau > 1:
		parts.append(("%s : ×%.2f" % [CarteCote.NIVEAUX[niveau - 1], fj.score.niveaux[niveau - 1]]).replace(".", ","))
	return "     ".join(parts)

## Indices des spots, du meilleur au moins bon.
func classement() -> Array[int]:
	var c: Array[int] = []
	for i in spots.size():
		c.append(i)
	c.sort_custom(func(a: int, b: int) -> bool: return notes[a].note > notes[b].note)
	return c
