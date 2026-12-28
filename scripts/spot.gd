## Un spot : fond marin généré, réfraction de la houle dessus, ligne de cassure et vagues surfables.
## Aucun nœud. Grille : x vers la plage (i), z le long de la plage (j) ; z croissant = une droite.
class_name SpotSim
extends RefCounted

const REEL := 3                      # famille des vrais fonds, après pointe, récif et bancs
const G := 9.81
const PAS_PROF := 0.05
const Z0 := -100             # la table d'une vague va de Z0 à Z0 + N_TABLE mètres, 0 = départ du ride
const N_TABLE := 512

var fs: Dictionary
var sim: HouleSim            # houle (H0, T) et formules communes
var vent := VentSim.new()    # vent local, nul au départ
var direction := 0.0         # d'où vient la houle, en degrés
var famille := 0
var reel := {}                       # fond relevé (Cote.poser) : le relevé, et sa place
var graine := 0
var cote := 1.0             # pointe : 1 si la vague part vers z croissant
var nx: int
var nz: int
var dx: float
var dz: float
var h := PackedFloat32Array()        # profondeur (m)
var phase := PackedFloat32Array()
var hauteurs := PackedFloat32Array()
var x_casse := PackedFloat32Array()  # par rangée, −1 si la vague n'y casse pas
var H_casse := PackedFloat32Array()
var h_casse := PackedFloat32Array()
var theta := PackedFloat32Array()    # direction de la vague à la cassure
var pente := PackedFloat32Array()    # pente du fond dans le sens de la vague
var flux := PackedFloat32Array()     # énergie totale par ligne, pour le banc d'essai
var kz := PackedFloat32Array()       # dernière rangée calculée, idem
var rides: Array[Dictionary] = []    # la meilleure vague de chaque sens, la meilleure d'abord

func _init(houle: HouleSim, config := {}) -> void:
	fs = config if config.size() > 0 else JSON.parse_string(FileAccess.get_file_as_string("res://data/spots.json"))
	sim = houle
	nx = fs.nx
	nz = fs.nz
	dx = fs.dx
	dz = fs.dz

## Cherche, à partir de la graine, un fond qui donne une vraie vague avec la houle du moment.
func nouveau(fam: int, g: int) -> void:
	famille = fam
	var meilleure := -1.0
	var garde := g
	for essai in int(fs.essais):
		generer(fam, g + essai)
		propager()
		if surfable():
			return
		if rides.size() > 0 and rides[0].note > meilleure:
			meilleure = rides[0].note
			garde = g + essai
	generer(fam, garde)
	propager()

func surfable() -> bool:
	return rides.size() > 0 and rides[0].duree >= fs.ride_min_s * (0.7 if famille == 2 else 1.0)

func _entre(r: RandomNumberGenerator, plage: Array) -> float:
	return r.randf_range(plage[0], plage[1])

func generer(fam: int, g: int) -> void:
	famille = fam
	graine = g
	var r := RandomNumberGenerator.new()
	r.seed = hash([fam, g])
	var c: Dictionary = fs[["pointe", "recif", "bancs"][fam]]
	var bruit := FastNoiseLite.new()
	bruit.seed = g * 7 + fam
	bruit.frequency = 1.0 / 55.0
	bruit.fractal_octaves = 2
	var ampleur: float = c.bruit * 2.0
	h.resize(nx * nz)
	var large := nz * dz
	if fam == 2:
		var bancs: Array[Vector4] = []
		var n_bancs := r.randi_range(2, 3)
		for i in n_bancs:
			bancs.append(Vector4(nx * dx - 170.0 + r.randf_range(-25, 25), large * (i + 0.5) / n_bancs + r.randf_range(-45, 45), _entre(r, c.creux) * sim.H0, _entre(r, c.large) * 3.0 / n_bancs))
		for i in nx:
			var plan: float = maxf(((nx - 11) * dx - i * dx) * c.pente, 0.0) + 0.3
			for j in nz:
				var p := plan + ampleur * bruit.get_noise_2d(i * dx, j * dz)
				for b in bancs:
					var ex: float = (i * dx - b.x) / c.long
					var ez := absf(j * dz - b.y) / b.w
					# Banc en pointe, et chenal creusé par le courant de retour entre deux bancs.
					p -= exp(-ex * ex) * (b.z * exp(-ez) - c.chenal * sim.H0 * exp(-(ez - 2.0) * (ez - 2.0) * 3.0))
				h[i * nz + j] = maxf(p, 0.15)
		return
	# Rampe, plateau, puis marche oblique et raide : la houle n'a pas le temps de s'aligner sur le fond.
	var plateau: float = _entre(r, c.plateau) * sim.H0
	var a1 := deg_to_rad(_entre(r, c.angle))
	var a2 := deg_to_rad(_entre(r, c.angle))
	var m1: float = _entre(r, c.marche)
	var m2: float = _entre(r, c.marche)
	cote = 1.0 if r.randf() < 0.5 else -1.0
	var x0 := r.randf_range(130.0, 170.0) if fam == 0 else r.randf_range(230.0, 290.0)
	var z0 := (0.5 - cote * r.randf_range(0.28, 0.36)) * large if fam == 0 else large * r.randf_range(0.42, 0.58)
	for i in nx:
		var x := i * dx
		var fond := maxf(plateau, (x0 - 60.0 - x) * 0.05 + plateau)
		for j in nz:
			var z := (j * dz - z0) * (cote if fam == 0 else 1.0)
			var u: float
			var m := m1
			if z >= 0.0:
				u = (x0 - x) * cos(a1) + z * sin(a1)
			elif fam == 0:
				u = (x0 - x) * cos(a1) + z * 0.10      # derrière la pointe : presque à sec
			else:
				u = (x0 - x) * cos(a2) - z * sin(a2)
				m = m2
			u += 14.0 * bruit.get_noise_2d(900.0, z * 0.35)      # bord du récif jamais tout droit
			var marche := maxf(0.45 * sim.H0 + u * m, 0.4)
			var p := -0.25 * log(exp(-marche / 0.25) + exp(-fond / 0.25))
			h[i * nz + j] = maxf(p + ampleur * bruit.get_noise_2d(x, j * dz) * (0.4 if marche > fond else 1.0), 0.3)

## Avance la houle rangée par rangée, du large vers la plage : direction, hauteur, première cassure.
func propager() -> void:
	sim.recalculer()
	var w := sim.omega
	# k et vitesse de groupe tabulés selon la profondeur.
	var n_prof := 600
	var tk := PackedFloat32Array()
	var tcg := PackedFloat32Array()
	for q in n_prof:
		var prof := maxf(q * PAS_PROF, 0.05)
		var k := sim.nombre_onde(prof)
		tk.append(k)
		tcg.append(0.5 * (1.0 + 2.0 * k * prof / sinh(minf(2.0 * k * prof, 60.0))) * w / k)
	phase.resize(nx * nz)
	hauteurs.resize(nx * nz)
	flux.clear()
	for nom in ["x_casse", "H_casse", "h_casse", "theta", "pente"]:
		var vide := PackedFloat32Array()
		vide.resize(nz)
		vide.fill(-1.0 if nom == "x_casse" else 0.0)
		set(nom, vide)
	var sin0 := sin(deg_to_rad(direction))
	var kz0 := w * w / G * sin0
	kz = PackedFloat32Array()
	kz.resize(nz)
	kz.fill(kz0)
	var f := PackedFloat32Array()
	f.resize(nz)
	f.fill(sim.H0 * sim.H0 * G / (2.0 * w) * sqrt(1.0 - sin0 * sin0))
	var kx := PackedFloat32Array()
	kx.resize(nz)
	var ft := PackedFloat32Array()
	ft.resize(nz)
	var q_prec := PackedFloat32Array()
	q_prec.resize(nz)
	var haut := PackedFloat32Array()     # hauteur à la rangée précédente
	haut.resize(nz)
	haut.fill(sim.H0)
	var lis: float = fs.lissage
	var smax: float = fs.sin_max
	var recul := roundi(float(reel.get("pente_m", 8.0)) / dx)      # sur un récif bosselé, la vague ne sent que la pente d'ensemble
	var r := dx / (2.0 * dz)
	var der := nz - 1
	for i in nx:
		if i > 0:
			var kz2 := kz.duplicate()
			var f2 := f.duplicate()
			for j in nz:
				var g := maxi(j - 1, 0)
				var d := mini(j + 1, der)
				# Aux bords, le fond est prolongé à l'identique.
				kz2[j] = kz[j] + r * (kx[d] - kx[g]) + lis * (kz[d] - 2.0 * kz[j] + kz[g])
				f2[j] = maxf(f[j] - r * (ft[d] - ft[g]) + lis * (f[d] - 2.0 * f[j] + f[g]), 1e-6)
			kz = kz2
			f = f2
		var total := 0.0
		for j in nz:
			var ij := i * nz + j
			var prof := h[ij]
			var q := minf(prof / PAS_PROF, n_prof - 1.001)
			var iq := int(q)
			# Une vague haute court plus vite que la théorie linéaire : même loi √(g·(h + H)) que la vague du jeu.
			var qk := minf((prof + haut[j]) / PAS_PROF, n_prof - 1.001)
			var k := lerpf(tk[int(qk)], tk[int(qk) + 1], qk - int(qk))
			var s := clampf(kz[j] / k, -smax, smax)
			var cosinus := sqrt(1.0 - s * s)
			kz[j] = s * k
			kx[j] = cosinus * k
			phase[ij] = (phase[ij - nz] if i > 0 else kz0 * j * dz) + kx[j] * dx
			var cg := lerpf(tcg[iq], tcg[iq + 1], q - iq)
			var hauteur := sqrt(f[j] / (cg * cosinus))
			total += f[j]
			# Pente du fond dans le sens de la vague, sur 8 m (plus sur un récif).
			var m := 0.0
			if i >= recul:
				m = (h[ij - recul * nz] - prof) / (recul * dx) * cosinus - (h[i * nz + mini(j + 1, der)] - h[i * nz + maxi(j - 1, 0)]) / (2.0 * dz) * s
			var rapport := hauteur / (sim.gamma_weggel(hauteur, maxf(m, 0.0)) * prof * _tenue(asin(s), prof + hauteur))
			if rapport >= 1.0:
				if x_casse[j] < 0.0 and i > 0:
					var part := clampf((1.0 - q_prec[j]) / maxf(rapport - q_prec[j], 1e-4), 0.0, 1.0)
					x_casse[j] = (i - 1 + part) * dx
					H_casse[j] = hauteur
					h_casse[j] = lerpf(h[ij - nz], prof, part)
					theta[j] = asin(s)
					pente[j] = maxf(m, 0.0)
				hauteur = lerpf(hauteur, 0.6 * prof, 0.1)      # la mousse perd son énergie
				f[j] = hauteur * hauteur * cg * cosinus
			q_prec[j] = rapport
			haut[j] = hauteur
			hauteurs[ij] = hauteur
			ft[j] = f[j] * s / cosinus
		flux.append(total)
	_lisser_ligne()
	_chercher_rides()

func _suit(j: int, k: int) -> bool:
	return j >= 0 and k >= 0 and j < nz and k < nz and x_casse[j] >= 0.0 and x_casse[k] >= 0.0 and absf(x_casse[j] - x_casse[k]) <= fs.saut_max_m

func _lisser_ligne() -> void:
	var lie := PackedByteArray()
	for j in nz:
		lie.append(1 if _suit(j, j + 1) else 0)
	for nom in ["x_casse", "H_casse", "h_casse", "theta", "pente"]:
		var a: PackedFloat32Array = get(nom)
		for _p in 5:
			var b := a.duplicate()
			for j in range(1, nz - 1):
				if x_casse[j] >= 0.0:
					var g := a[j - 1] if lie[j - 1] else a[j]
					var d := a[j + 1] if lie[j] else a[j]
					b[j] = 0.25 * g + 0.5 * a[j] + 0.25 * d
			a = b
		set(nom, a)

## Entre deux rangées voisines, dans le sens donné : x = avance le long de la crête, y = retard (m de propagation).
func _pas(j: int, sens: int) -> Vector2:
	var ex := x_casse[j + sens] - x_casse[j]
	var th := 0.5 * (theta[j] + theta[j + sens])
	return Vector2(maxf(dz * cos(th) - sens * ex * sin(th), 0.5), ex * cos(th) + sens * dz * sin(th))

## Angle de déroulement signé à la rangée j, en degrés (0 : la vague ferme), pour la carte.
func angle_en(j: int, sens := 1) -> float:
	if not _suit(j, j + sens):
		return 90.0
	var p := _pas(j, sens)
	return rad_to_deg(atan2(p.y, p.x))

func _chercher_rides() -> void:
	rides.clear()
	for sens in [1, -1]:
		var j: int = 0 if sens == 1 else nz - 1
		var mieux := {}
		while j >= 0 and j < nz:
			if x_casse[j] < 0.0:
				j += sens
				continue
			# Section surfable à partir d'ici : la cassure avance, moins vite que le surfeur ne peut aller.
			var debut := j
			var fin := j
			var temps := 0.0
			var garde := 0.0
			var trou := 0.0
			var k := j
			while _suit(k, k + sens):
				var c := sqrt(G * (h_casse[k] + H_casse[k]))
				var v_max: float = fs.v_max_part * sqrt(c * c + 2.0 * G * H_casse[k])
				var p := _pas(k, sens)
				temps += p.y / c
				k += sens
				if p.y > 0.0 and c * p.x / p.y <= v_max:
					trou = 0.0
					fin = k
					garde = temps
				else:
					if fin == debut:
						break
					trou += p.x
					if trou > fs.trou_max_m:
						break
			if fin != debut:
				var note := minf(garde, 25.0)
				if mieux.is_empty() or note > mieux.note:
					mieux = {"sens": sens, "debut": debut, "fin": fin, "duree": minf(garde, fs.ride_max_s), "note": note}
				j = fin
			j += sens
		if not mieux.is_empty() and mieux.duree > 2.0:
			_completer(mieux)
			rides.append(mieux)
	rides.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.note > b.note)

## Le même spot avec une houle plus petite ou plus grosse : elle casse ailleurs, et peut fermer ou ne plus casser.
func variante(facteur: float) -> SpotSim:
	var s := SpotSim.new(HouleSim.new(HouleSim.charger_constantes(), 8), fs)
	s.famille = famille
	s.graine = graine
	s.cote = cote
	s.reel = reel
	s.direction = direction
	s.vent = vent
	s.h = h
	s.sim.H0 = sim.H0 * facteur
	s.sim.T = sim.T
	s.propager()
	return s

## La vague de ce sens ; à défaut, ce que la houle fait autour de la rangée j (elle ferme, ou ne casse pas).
func vague_vers(vers: int, j: int) -> Dictionary:
	for r in rides:
		if r.sens == vers:
			return r
	var fin := j
	while absi(fin - j) < 8 and _suit(fin, fin + vers):
		fin += vers
	if fin == j:
		var s := secours()
		s.sens = vers
		return s
	var r := {"sens": vers, "debut": j, "fin": fin, "duree": 4.0, "note": 0.0, "secours": true}
	_completer(r)
	return r

## Rien de surfable : la vague du milieu du spot telle quelle (elle ferme, ou ne casse pas).
func secours() -> Dictionary:
	var j := -1
	for d in nz / 2 - 1:
		for k in [nz / 2 + d, nz / 2 - d]:
			if j < 0 and _suit(k, k + 1):
				j = k
	var r := {"sens": 1, "debut": maxi(j, 0), "fin": maxi(j, 0) + int(j >= 0), "duree": 4.0, "note": 0.0, "secours": true}
	if j >= 0:
		_completer(r)
		return r
	var t := PackedFloat32Array()
	for i in N_TABLE:
		t.append_array([absf(i + Z0) / 5.0, 1.0, 0.0, 0.0])
	r.merge({"H": maxf(sim.H0, 0.3), "c": sqrt(G * (3.0 + sim.H0)), "longueur": 20.0, "angle": 90.0, "creux": 0.0, "table": t})
	return r

## Hauteur et vitesse moyennes du ride, puis la table lue par la vague : une ligne par mètre le long de la crête,
## (heure de cassure en s, hauteur relative, creux, casse 0 ou 1).
func _completer(r: Dictionary) -> void:
	var s: int = r.sens
	var n := 0
	var hm := 0.0
	var cm := 0.0
	var am := 0.0
	var long := 0.0
	var cr := 0.0
	var fond := 0.0
	var j: int = r.debut
	while j != r.fin:
		hm += H_casse[j]
		cm += sqrt(G * (h_casse[j] + H_casse[j]))
		cr += _creux(j)
		fond += h[clampi(int((x_casse[j] + H_casse[j]) / dx), 0, nx - 1) * nz + j]      # la lèvre retombe environ une hauteur plus loin
		var p := _pas(j, s)
		am += p.y
		long += p.x
		n += 1
		j += s
	r.H = maxf(hm / n, 0.3)
	r.c = cm / n
	r.angle = rad_to_deg(atan2(am, long))
	r.longueur = long
	r.creux = cr / n
	r.fond = fond / n
	var avant := _derouler(r, s)
	var arriere := _derouler(r, -s)
	var t := PackedFloat32Array()
	t.resize(N_TABLE * 4)
	for i in N_TABLE:
		var z := i + Z0
		var cote := avant if z >= 0 else arriere
		var v: Vector4 = cote[mini(absi(z), cote.size() - 1)]
		t[i * 4] = v.x
		t[i * 4 + 1] = v.y
		t[i * 4 + 2] = v.z
		t[i * 4 + 3] = v.w
	# Raccords doux d'une rangée à l'autre : aucun pli dans la nappe.
	for _p in 12:
		var b := t.duplicate()
		for i in range(4, t.size() - 4):
			b[i] = 0.25 * t[i - 4] + 0.5 * t[i] + 0.25 * t[i + 4]
		t = b
	var origine := t[-Z0 * 4]
	for i in N_TABLE:
		t[i * 4] -= origine
	r.table = t

## Suit la ligne de cassure depuis le départ, mètre par mètre ; au-delà (chenal), la vague ne casse plus.
func _derouler(r: Dictionary, s: int) -> Array[Vector4]:
	var sortie: Array[Vector4] = []
	var j: int = r.debut
	var t := 0.0
	var z := 0.0
	var ici := _valeur(j, r)
	sortie.append(Vector4(0.0, ici.x, ici.y, 1.0))
	while sortie.size() < N_TABLE:
		if _suit(j, j + s):
			var p := _pas(j, s)
			var p_t := minf(p.y / r.c, p.x / fs.v_min)      # au plus lent, la cassure avance encore
			var suite := _valeur(j + s, r)
			while sortie.size() <= z + p.x and sortie.size() < N_TABLE:
				var f := (sortie.size() - z) / p.x
				var v := ici.lerp(suite, f)
				sortie.append(Vector4(t + p_t * f, v.x, v.y, 1.0))
			z += p.x
			t += p_t
			ici = suite
			j += s
		else:
			var d := sortie.size() - z
			sortie.append(Vector4(t + d / fs.v_min, lerpf(ici.x * 0.6, ici.x, exp(-d / 40.0)), ici.y, 0.0))
	return sortie

func _valeur(j: int, r: Dictionary) -> Vector2:
	return Vector2(clampf(H_casse[j] / r.H, 0.55, 1.4), _creux(j))

func _creux(j: int) -> float:
	var c := vent.creux(pente[j] / sqrt(sim.H0 / sim.L0), vent.relatif(theta[j], sqrt(G * (h_casse[j] + H_casse[j]))))
	# Un vrai spot garde son caractère : le fond et le vent le font varier entre ses deux bornes.
	return lerpf(reel.creux[0], reel.creux[1], clampf(c / vent.fv.creux_terre_max, 0.0, 1.0)) if reel.has("creux") else c

func _tenue(th: float, prof: float) -> float:
	return 1.0 if vent.force == 0.0 else vent.facteur_cassure(vent.relatif(th, sqrt(G * prof)))
