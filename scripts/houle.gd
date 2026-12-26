## Physique de la houle en coupe (aucun nœud) : dispersion, shoaling, déferlement.
## Une valeur par colonne de pixels ; x croît du large (gauche) vers la plage (droite).
class_name HouleSim
extends RefCounted

var p: Dictionary          # constantes de data/physique.json
var H0 := 1.5              # hauteur de la houle au large (m)
var T := 10.0              # période (s)
var pente := 0.03          # pente du fond (tan α)
var n := 480               # nombre de colonnes

var omega := 0.0
var L0 := 0.0              # longueur d'onde au large (m)
var dx := 0.0              # mètres par colonne
var iribarren := 0.0
var type_deferlement := 0  # 0 glissant, 1 plongeant, 2 frontal
var i_casse := -1          # première colonne où la vague casse
var h_casse := 0.0         # profondeur, hauteur et indice γ au point de déferlement
var H_casse := 0.0
var gamma_casse := 0.0

var h := PackedFloat32Array()        # profondeur (négative = terre)
var k := PackedFloat32Array()        # nombre d'onde
var hauteur := PackedFloat32Array()  # hauteur locale H
var gamma := PackedFloat32Array()    # hauteur maximale / profondeur à cet endroit
var phase := PackedFloat32Array()    # θ(x) = ∫k dx
var pointe := PackedFloat32Array()   # exposant de forme (1 = sinusoïde, grand = crête étroite)
var moyenne := PackedFloat32Array()  # moyenne de la forme, pour garder le niveau moyen
var eta := PackedFloat32Array()      # surface à l'instant t (m)
var mousse := PackedFloat32Array()   # 0..1

static func charger_constantes(chemin := "res://data/physique.json") -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(chemin))

func _init(constantes: Dictionary, colonnes: int) -> void:
	p = constantes
	n = colonnes
	H0 = p.H0_defaut
	T = p.T_defaut
	pente = p.pente_defaut
	for nom in ["h", "k", "hauteur", "gamma", "phase", "pointe", "moyenne", "eta", "mousse"]:
		var a: PackedFloat32Array = get(nom)
		a.resize(n)
		set(nom, a)   # les Packed*Array se copient : il faut réaffecter

## Résout ω² = g·k·tanh(k·h) : départ de Fenton et McKee, puis Newton.
func nombre_onde(prof: float) -> float:
	var g: float = p.g
	var w2 := omega * omega
	var kk := w2 / g / pow(tanh(pow(omega * sqrt(prof / g), 1.5)), 2.0 / 3.0)
	for _i in 4:
		var th := tanh(kk * prof)
		kk -= (g * kk * th - w2) / (g * (th + kk * prof * (1.0 - th * th)))
	return kk

## Indice de déferlement de Weggel (1972) : γ = b − a·H/(gT²), plus haut sur fond raide.
func gamma_weggel(H: float, pente_locale := pente) -> float:
	var m := minf(pente_locale, p.pente_max_weggel)
	var a := 43.8 * (1.0 - exp(-19.0 * m))
	var b := 1.56 / (1.0 + exp(-19.5 * m))
	return b - a * H / (p.g * T * T)

## À relancer quand H0, T ou la pente changent.
func recalculer() -> void:
	var g: float = p.g
	var hl: float = p.profondeur_large
	var gamma_surf: float = p.gamma_surf
	omega = TAU / T
	L0 = g * T * T / TAU
	dx = p.metres_par_px                      # échelle fixe : la pente se voit à l'écran
	var x_plage: float = n * dx * p.part_plage
	iribarren = pente / sqrt(H0 / L0)
	if iribarren < p.iribarren_plongeant:
		type_deferlement = 0
	elif iribarren < p.iribarren_frontal:
		type_deferlement = 1
	else:
		type_deferlement = 2
	var cg0 := g / (2.0 * omega)
	i_casse = -1
	var theta := 0.0
	var k_prec := 0.0
	var q_prec := 0.0
	var prof_prec := 0.0
	var H_prec := 0.0
	var dist_casse := 0.0
	for i in n:
		var prof := minf(hl, pente * (x_plage - (i + 0.5) * dx))
		h[i] = prof
		if prof <= p.profondeur_min:
			k[i] = 0.0
			hauteur[i] = 0.0
			phase[i] = theta
			continue
		var kk := nombre_onde(prof)
		var kh := kk * prof
		var nn := 0.5 if kh > 10.0 else 0.5 * (1.0 + 2.0 * kh / sinh(2.0 * kh))
		var H := H0 * sqrt(cg0 / (nn * omega / kk))   # shoaling
		var gam := gamma_weggel(H)
		var q := H / (gam * prof)
		if i_casse < 0 and q >= 1.0:
			i_casse = i
			if q_prec > 0.0:   # point exact entre deux colonnes
				var f := (1.0 - q_prec) / (q - q_prec)
				h_casse = lerpf(prof_prec, prof, f)
				H_casse = lerpf(H_prec, H, f)
			else:
				h_casse = prof
				H_casse = H
			gamma_casse = H_casse / h_casse
		q_prec = q
		prof_prec = prof
		H_prec = H
		if i_casse >= 0:
			# Après la cassure, la hauteur retombe en une longueur d'onde vers la zone de surf saturée.
			dist_casse += dx
			gam = lerpf(gamma_casse, gamma_surf, clampf(dist_casse * kk / TAU, 0.0, 1.0))
			H = minf(H, gam * prof)
		theta += 0.5 * (kk + (k_prec if k_prec > 0.0 else kk)) * dx
		k_prec = kk
		k[i] = kk
		hauteur[i] = H
		gamma[i] = gam
		phase[i] = theta
		# Forme : nombre d'Ursell H·L²/h³ → crêtes étroites et creux plats en eau peu profonde (houle cnoïdale).
		var Lloc := TAU / kk
		var ursell := H * Lloc * Lloc / (prof * prof * prof)
		var e := 1.0 + clampf(ursell / p.ursell_echelle, 0.0, p.pointe_max - 1.0)
		pointe[i] = e
		var somme := 0.0
		for j in 32:
			somme += pow(0.5 + 0.5 * cos(TAU * j / 32.0), e)
		moyenne[i] = somme / 32.0

## Surface et mousse à l'instant t.
func echantillonner(t: float) -> void:
	var penche_max: float = p.penche_max[type_deferlement]
	var penche_brise: float = p.penche_brise
	var decalage: float = p.mousse_decalage
	var trainee: float = p.mousse_trainee
	var dist_glissant: float = p.mousse_distance_glissant
	for i in n:
		var H := hauteur[i]
		if H <= 0.0:
			eta[i] = 0.0
			mousse[i] = 0.0
			continue
		var r := clampf(H / (gamma[i] * h[i]), 0.0, 1.0)
		var casse := i_casse >= 0 and i >= i_casse
		var b := penche_brise if casse else penche_max * r * r * r   # front qui se redresse
		var phi := phase[i] - omega * t
		var psi := phi - b * cos(phi)
		eta[i] = H * (pow(0.5 + 0.5 * cos(psi), pointe[i]) - moyenne[i])
		if casse:
			var croissance := 1.0
			if type_deferlement == 0:
				croissance = clampf((i - i_casse) * dx / dist_glissant, 0.15, 1.0)
			mousse[i] = croissance * (pow(maxf(cos(psi - decalage), 0.0), 3.0) + trainee)
		else:
			mousse[i] = 0.0
