## Physique du surfeur : un point qui glisse sur la nappe de VagueForme. Aucun nœud.
## Repère de la vague : l'eau y remonte la face. La planche avance par rapport à l'eau, freinée le long de
## son axe et tenue par le rail en travers ; la pesanteur le long de la pente est le moteur.
class_name Surfeur
extends RefCounted

enum { RAME, DEBOUT, CHUTE, FINI }

const PAS := 1.0 / 120.0
const U_DESSUS := 125.0      # dessus de la lèvre, près de sa racine
const U_DESCENDU := 107.0    # presque au bout de la lèvre
const U_DERRIERE := 135.0    # l'autre côté de la crête

var fs: Dictionary
var vague: VagueForme
var etat := RAME
var plonge := false          # il passe sous la vague
var message := ""            # raison de la fin du ride
var u := 5.0
var z := 0.0
var p := Vector3.ZERO        # pieds, sur l'eau
var v := Vector3.ZERO        # vitesse dans le repère de la vague
var n := Vector3.UP          # normale à l'eau
var tu := Vector3.LEFT       # vers le haut de la face
var tl := Vector3.BACK       # le long de la crête, vers l'épaule
var cap := Vector3.RIGHT     # axe de la planche
var acc := Vector3.ZERO      # accélération ressentie (lissée), pour les postures
var virage := 0.0            # effort latéral du rail (m/s²)
var baisse := 0.0            # 0 debout, 1 accroupi
var dans_tube := false
var pret := false            # la vague porte : on peut se lever
var t_etat := 0.0            # temps passé dans l'état
var t_ride := 0.0
var t_tube := 0.0
var v_max := 0.0
var figures: Figures         # figures réussies sur cette vague
var vent := Vector2.ZERO     # vent du spot (m/s) : x vers la plage, y le long de la crête
var commande := Vector2.ZERO # x : vers l'avant, y : vers la crête (−1..1)
var equilibre := 1.0         # 1 : stable ; la mousse et la lèvre l'entament, à 0 on tombe
var mousse := 0.0            # 0 : eau lisse, 1 : en plein dans la mousse
var glisse := 0.0            # dérapage : temps passé ailerons décrochés, 0 sinon
var travers := 0.0           # angle entre la planche et sa trajectoire dans l'eau (degrés)
var rebond := 0.0            # élan reçu de la mousse au bout d'un retour (m/s)
var flotte := 0.0            # floater : temps passé sur la lèvre, 0 sinon
var vol := 0.0               # aérien : temps passé en l'air, 0 sinon
var _droit_s := 0.0          # temps depuis que le pouce est tout en haut, bien droit
var tour := 0.0              # rotation faite en l'air (degrés)
var _tour_v := 0.0           # vitesse de rotation (rad/s)
var _nez := Vector3.BACK     # cap de la planche en l'air, à plat
var peut_pomper := true      # non pendant les leçons : un seul geste à la fois
var _jambes := 0.0           # pompage : −1 fléchies en bas, 1 tendues
var pompes := 0              # poussées des jambes réussies sur cette vague
var _flechi := false
var _pousse_s := 0.0         # temps de poussée des jambes encore à venir
var _pompe_s := 9.0          # temps depuis la dernière poussée
var _pose := 9.0             # temps depuis la réception
var _chute_v := 0.0          # vitesse de descente avec la lèvre (m/s)
var _saut := Vector3.ZERO    # passage adouci d'une partie de la nappe à une autre
var _haut_s := 9.0           # temps depuis que le pouce était en haut
var _retour_s := 9.0         # temps depuis qu'il revenait vers la cassure
var appui_mousse := false   # le rail est présenté à la mousse
var _surplomb := 0.0
var _passif := 0.0           # temps passé sans monter ni descendre
var _reste := 0.0

func _init(config: Dictionary, forme: VagueForme) -> void:
	figures = Figures.new(config.figures)
	fs = config
	vague = forme
	recommencer(-forme.fv.montee_s)

func recommencer(depuis: float) -> void:
	vague.nouvelle_vague(depuis)
	_etat(RAME)
	message = ""
	plonge = false
	z = fs.depart_z
	commande = Vector2.ZERO
	dans_tube = false
	pret = false
	baisse = 0.0
	t_ride = 0.0
	t_tube = 0.0
	v_max = 0.0
	figures.recommencer()
	equilibre = 1.0
	mousse = 0.0
	glisse = 0.0
	travers = 0.0
	rebond = 0.0
	flotte = 0.0
	vol = 0.0
	tour = 0.0
	_droit_s = 0.0
	_jambes = 0.0
	_flechi = false
	pompes = 0
	_pousse_s = 0.0
	_pompe_s = 9.0
	_pose = 9.0
	_saut = Vector3.ZERO
	_haut_s = 9.0
	_retour_s = 9.0
	appui_mousse = false
	_surplomb = 0.0
	_passif = 0.0
	virage = 0.0
	acc = Vector3.ZERO
	# Placé devant la vague pour que la face arrive sous lui juste avant la cassure.
	vague.viser(z)
	var x: float = 1.9 * vague.H + (vague.c - fs.rame_vitesse) * (-1.9 - depuis)
	u = VagueForme.U_PIED
	while u > 1.0 and vague.pt(u).x < x:
		u -= 0.25
	_reperes()
	v = tu * (vague.c - fs.rame_vitesse)
	cap = -tu

func _etat(e: int) -> void:
	etat = e
	t_etat = 0.0

func _fin(e: int, raison: String) -> void:
	plonge = etat == RAME and e == CHUTE            # vague laissée : il fait le canard, elle passe au-dessus
	message = "Tu plonges dessous, elle passe" if plonge else raison
	_etat(FINI if plonge else e)

## Appui sur l'écran : se lever.
func se_lever() -> void:
	if etat != RAME or tu.y < 0.10:
		return
	if not pret:
		_fin(FINI, "Trop tôt : la vague passe dessous")
		return
	_etat(DEBOUT)
	t_ride = 0.0
	t_tube = 0.0
	v_max = 0.0

func vitesse_sol() -> float:
	return (v + Vector3(vague.c, 0, 0)).length()

func avancer(delta: float) -> void:
	_reste += delta
	while _reste >= PAS:
		_reste -= PAS
		vague.avancer(PAS)
		t_etat += PAS
		if etat == RAME or etat == DEBOUT:
			_glisser(PAS)
		elif etat == FINI:
			_deriver(PAS)

func _reperes() -> void:
	vague.viser(z + 0.12)
	var tz := vague.pt(u)
	vague.viser(z - 0.12)
	tz -= vague.pt(u)
	vague.viser(z)
	p = vague.pt(u) + _saut
	tu = (vague.pt(u + 1.0) - vague.pt(u - 1.0)).normalized()
	n = tu.cross(tz).normalized()
	tl = n.cross(tu)

func _eau() -> Vector3:
	# Écoulement permanent dans le repère de la vague (Bernoulli) : rapide au pied, presque nul en haut.
	return tu * sqrt(maxf(vague.c * vague.c - 2.0 * fs.g * maxf(p.y, 0.0), 0.6))

func _glisser(dt: float) -> void:
	_saut *= exp(-dt / fs.floater.passage_s)
	_pose += dt
	_droit_s = _droit_s + dt if commande.y >= fs.aerien.pouce and absf(commande.x) < fs.aerien.droit else 0.0
	if flotte > 0.0 or _monter():
		_flotter(dt)
		return
	if vol > 0.0 or _envol():
		_voler(dt)
		return
	var g: float = fs.g
	var pes := Vector3(0, -g, 0)
	pes -= n * pes.dot(n)
	var eau := _eau()
	var r := v - eau
	var but := -tu
	var frein := 0.0
	var coupe := 0.0                                # retour vers la cassure : le rail mord mieux, la planche dérape moins
	var k: float = fs.trainee * (1.0 + fs.clapot_frein * vague.clapot)
	if etat == DEBOUT:
		var cmd := commande if commande.length() > fs.zone_morte else Vector2.ZERO
		var epaule := maxf(1.0 - smoothstep(fs.epaule_loin, fs.epaule_pres, vague.a), 1.0 - smoothstep(-0.5, 1.0, v.z))
		coupe = epaule * clampf(-cmd.x, 0.0, 1.0)
		var dir := Vector2(cmd.x + fs.biais_avant * (1.0 - coupe), cmd.y)
		_passif = 0.0 if absf(cmd.y) >= 0.35 else _passif + dt
		if t_etat < 0.7 and cmd == Vector2.ZERO:
			dir = Vector2(0.6, -0.7)                    # le drop, si on ne touche à rien
		elif absf(cmd.y) < 0.35:
			# Aide : la planche cherche la bonne hauteur sur la face, puis l'aide s'efface si on ne pilote plus.
			var ecart_h: float = (fs.hauteur_ideale - p.y / maxf(vague._h, 0.2)) * fs.aide * (1.0 - smoothstep(fs.aide_s, fs.aide_s + 1.0, _passif))
			dir.y += clampf(ecart_h, -0.6, 0.6) * (1.0 - absf(cmd.y) / 0.35)
		if t_etat < 0.6:
			dir.y = minf(dir.y, -0.35)                  # on descend toujours un peu en se levant
		# Roller : l'élan compte, le virage du haut s'engage avant l'arête. Loin sur l'épaule, on peut sortir par le haut.
		if vague.a > fs.roller_age and not _vise_levre() and not _vise_envol():
			var elan: float = maxf(v.dot(tu), 0.0) * fs.roller_avance_s
			vague.viser(z)
			var prevu: float = vague.pt(minf(u + elan / maxf(vague.pt(u + 0.5).distance_to(vague.pt(u - 0.5)), 0.01), VagueForme.U_LEVRE)).y / maxf(vague._h, 0.2)
			var exces: float = smoothstep(fs.roller_bas, fs.roller_haut, maxf(prevu, (p.y + elan * tu.y) / maxf(vague._h, 0.2)))
			exces = maxf(exces, smoothstep(0.92, 0.985, tu.y))   # paroi qui devient verticale : on redescend
			dir.y = lerpf(dir.y, minf(dir.y, -0.9), exces)
		dir = dir.normalized() if dir.length() > 0.05 else Vector2(0.1, -0.1).normalized()
		# On commande la trajectoire vue de la plage : quel cap, à cette vitesse dans l'eau, la donne,
		# compte tenu de l'eau qui monte et du léger dérapage dû à la pente ?
		var route := tl * dir.x + tu * dir.y
		var derive: Vector3 = eau + pes / (fs.accroche * lerpf(1.0, fs.prise_retour, coupe))
		var allure := maxf(r.length(), 2.0)
		var long := route.dot(derive)
		var avance := long + sqrt(maxf(long * long - derive.length_squared() + allure * allure, 0.0))
		but = (route * avance - derive).normalized()
		# Près de la cassure, tirer en arrière freine (pour le tube) ; sur l'épaule, on tourne franchement vers elle.
		frein = clampf(-cmd.x - 0.15, 0.0, 1.0) * fs.frein * (1.0 - epaule)
	else:
		k = fs.trainee_couche
	cap = (cap - n * cap.dot(n)).normalized()
	var chasse := _deraper(r, dt)
	if chasse:
		cap = cap.rotated(n, fs.derapage.rotation * dt)      # de la montée vers l'épaule, puis le bas, puis l'arrière
		frein = 0.0
		coupe = 0.0
	else:
		var ecart := cap.signed_angle_to(but, n)
		cap = cap.rotated(n, clampf(ecart, -fs.rotation * dt, fs.rotation * dt))
	var rl := r.dot(cap)
	var rt := r - cap * rl
	var f: Vector3 = pes - cap * signf(rl) * (fs.trainee_fixe + k * (1.0 + frein) * rl * rl + frein)
	var prise: float = lerpf(1.0, fs.prise_retour, coupe) * (1.0 - fs.mousse.derape * mousse)      # eau pleine d'air : le rail tient moins
	if chasse:
		prise *= fs.derapage.prise
	var rail: Vector3 = -rt * minf(fs.accroche * prise, fs.accroche_max * prise / maxf(rt.length(), 0.01))
	f += rail
	if etat == RAME:
		f += cap * fs.rame_poussee * maxf(1.0 - rl / fs.rame_vitesse, 0.0)
	f += _rebondir(dt)
	f += _pomper(rl, dt)
	# Vent : poussée de l'air, comptée en écart avec un air calme (déjà compris dans la traînée).
	var sol := v + Vector3(vague.c, 0, 0)
	var air := Vector3(vent.x, 0, vent.y) - sol
	var pousse: Vector3 = (air * air.length() + sol * sol.length()) * fs.air
	f += pousse - n * pousse.dot(n)
	# Clapot : secousses le long de la face, au rythme des bosses traversées.
	var q := (z + vague.z_monde) * 2.3 + vague.temps * 5.0
	var secousse: float = fs.clapot_secousse * vague.clapot * minf(r.length() / 6.0, 1.5) + fs.mousse.secousse * mousse
	f += (tu * sin(q) + tl * 0.6 * sin(q * 1.7 + 1.0)) * secousse
	virage = lerpf(virage, rail.dot(cap.cross(n)), 0.12)
	acc = acc.lerp(f + n * 2.0 * secousse * sin(q * 1.3 + 2.0), 0.08)
	var avant := v
	v += f * dt
	_deplacer(dt)
	# Là où la vague s'effondre, la nappe se plie d'un coup : le corps amortit au lieu de tout prendre.
	if vague.a > 0.0:
		v = avant + (v - avant).limit_length(fs.secousse_max * dt)
	if etat == DEBOUT:
		t_ride += dt
		v_max = maxf(v_max, vitesse_sol())
		figures.suivre(self, dt)
	_regles(dt)

## Dérapage : en haut de la face, le pouce passé d'un coup du haut vers le bas-arrière décroche les ailerons.
## L'arrière chasse tant qu'on le garde là ; relâché à temps, le rail reprend.
func _deraper(r: Vector3, dt: float) -> bool:
	var d: Dictionary = fs.derapage
	if etat != DEBOUT:
		return false
	travers = rad_to_deg(cap.angle_to(r)) if r.length() > 0.5 else 0.0
	_haut_s = 0.0 if commande.y > d.haut_pouce else _haut_s + dt
	var renverse: bool = commande.y < -d.bas_pouce and commande.x < -d.bas_pouce
	if glisse > 0.0:
		if renverse and travers > d.angle_chute:
			_fin(CHUTE, "La planche est partie en travers")
			return false
		glisse = glisse + dt if renverse else 0.0
	elif renverse and _haut_s < d.coup_sec_s and p.y > d.hauteur * vague._h and r.length() > d.vitesse and mousse < 0.2 and not dans_tube and t_ride > 1.0:
		glisse = dt
	return glisse > 0.0

## Floater : pouce en haut et vers l'avant, près de la crête, là où ça casse, assez vite : la planche passe sur la lèvre.
func _monter() -> bool:
	var o: Dictionary = fs.floater
	if not _vise_levre() or p.y < o.hauteur * vague._h or v.dot(tu) < 0.0:
		return false
	var montee := v.dot(tu)
	_vers(U_DESSUS)
	v = tl * sqrt(v.z * v.z + o.biais * montee * montee) + tu * montee * o.elan      # la montée de biais se change en vitesse le long de la lèvre
	flotte = PAS
	_chute_v = 0.0
	return true

func _vise_levre() -> bool:
	var o: Dictionary = fs.floater
	return etat == DEBOUT and t_ride > 1.0 and not dans_tube and glisse <= 0.0 and _pose > 1.0 and commande.y >= o.pouce and commande.x >= o.avant \
		and v.z >= o.vitesse and vague.a > o.age[0] and vague.a < o.age[1]

## Change de place sur la nappe sans saut à l'image.
func _vers(ou: float) -> void:
	var avant := p
	u = ou
	_saut = Vector3.ZERO
	_reperes()
	_saut = avant - p
	p = avant

## Sur la lèvre : presque pas d'appui, donc ni relance ni virage ; la vitesse d'arrivée fait tout.
## La lèvre file vers la plage et l'emmène ; pouce en haut, il se retient ; sinon il descend avec elle.
func _flotter(dt: float) -> void:
	var o: Dictionary = fs.floater
	var y := p.y
	flotte += dt
	t_ride += dt
	var tenu: bool = commande.y > 0.2 and v.z > o.vitesse_mini
	var f: Vector3 = -tl * signf(v.z) * (o.frein + o.trainee * v.z * v.z)
	f -= tu * (o.entraine if tenu else o.descente)
	if tenu:                                   # il se tient près de la racine de la lèvre
		f += tu * ((U_DESSUS - u) * o.rappel - v.dot(tu) * o.amorti)
	v += f * dt
	_deplacer(dt)
	cap = cap.slerp((v + tl * 2.0).normalized(), 1.0 - exp(-8.0 * dt))
	cap = (cap - n * cap.dot(n)).normalized()
	acc = acc.lerp(f * 0.5 - Vector3(0, 3.0, 0), 0.05)
	virage = lerpf(virage, 0.0, 0.1)
	baisse = move_toward(baisse, 0.6, dt * 4.0)
	_chute_v = lerpf(_chute_v, (y - p.y) / dt, 0.15)
	v_max = maxf(v_max, vitesse_sol())
	figures.suivre(self, dt)
	if vague.t > vague.duree() + 2.5:
		_fin(FINI, "Vague terminée")
	elif u > U_DERRIERE:
		_fin(FINI, "Trop vertical : passé derrière la vague")
	elif v.z < o.enfonce:
		_fin(CHUTE, "Trop lent sur la lèvre : enfoncé")
	elif not tenu and vague.a < o.face_age or u < U_DESCENDU:
		_reprendre()

## Il quitte la lèvre : sur la face si elle est encore ouverte ou couverte de mousse, sinon devant, avec le choc.
func _reprendre() -> void:
	var o: Dictionary = fs.floater
	var le_long := v.z
	var devant: bool = vague.creux_ici > 0.5 and vague.a > o.face_age and vague.a < o.roule_age
	if devant:
		var x := p.x
		var ou := VagueForme.U_PIED
		while ou > 8.0 and vague.pt(ou).x < x:
			ou -= 0.5
		_vers(ou)
	else:
		_vers(o.face_u)
	v = tl * (le_long + maxf(_chute_v, o.relance) * o.elan_chute) - tu * o.relance
	flotte = 0.0
	_pose = 0.0
	mousse = 0.0
	equilibre -= smoothstep(o.choc[0], o.choc[1], _chute_v)
	if equilibre <= 0.0:
		_fin(CHUTE, "Réception trop dure")

## Aérien : pouce tout en haut (sans pousser vers l'avant), assez d'élan vers le haut : l'aide s'efface et il passe la crête.
func _vise_envol() -> bool:
	var o: Dictionary = fs.aerien
	return etat == DEBOUT and t_ride > o.debut_s and not dans_tube and glisse <= 0.0 and _pose > 1.0 and _droit_s >= o.tenu_s[0] and _droit_s < o.tenu_s[1] \
		and v.dot(tu) >= o.vitesse and vague.a > o.age[0] and vague.a < o.age[1]

## La lèvre sert de rampe : l'élan part vers le haut, les jambes s'étendent, elle le renvoie vers la plage.
func _envol() -> bool:
	var o: Dictionary = fs.aerien
	if not _vise_envol() or p.y < o.hauteur * vague._h:
		return false
	v = Vector3(o.vers_plage, v.dot(tu) * o.elan + o.jambes, v.z)
	_nez = Vector3(cap.x, 0.0, cap.z)
	_nez = _nez.normalized() if _nez.length() > 0.3 else tl
	vol = PAS
	tour = 0.0
	_tour_v = 0.0
	return true

## En l'air : la pesanteur, et l'air. Vent de mer : il plaque la planche ; vent de terre : il la soulève et l'écarte.
func _voler(dt: float) -> void:
	var o: Dictionary = fs.aerien
	vol += dt
	t_ride += dt
	var air := Vector3(vent.x, 0.0, vent.y) - v - Vector3(vague.c, 0.0, 0.0)
	v += (Vector3(0.0, -fs.g + o.portance * maxf(-vent.x, 0.0), 0.0) + air * air.length() * o.air) * dt
	p += v * dt
	z = p.z
	vague.viser(z)
	# Pouce en arrière : il lance la rotation ; relâché, il s'étend, elle s'arrête et la planche revient dans sa trajectoire.
	var lance: bool = commande.x < -o.tour_pouce
	_tour_v = move_toward(_tour_v, o.tour_vite if lance else 0.0, (o.tour_elan if lance else o.tour_frein) * dt)
	_nez = _nez.rotated(Vector3.UP, _tour_v * dt)
	tour += rad_to_deg(_tour_v * dt)
	if not lance and _tour_v < 1.0:
		var ecart := _nez.signed_angle_to(Vector3(o.regard, 0.0, 1.0).normalized(), Vector3.UP)
		_nez = _nez.rotated(Vector3.UP, clampf(ecart, -o.redresse * dt, o.redresse * dt))
	var pique := clampf(v.y * o.pique, -0.5, 0.6)
	cap = _nez * cos(pique) + Vector3.UP * sin(pique)
	n = Vector3.UP * cos(pique) - _nez * sin(pique)
	acc = acc.lerp(Vector3.ZERO, 0.05)
	virage = 0.0
	mousse = 0.0
	baisse = move_toward(baisse, 0.9, dt * 6.0)
	v_max = maxf(v_max, vitesse_sol())
	figures.suivre(self, dt)
	var dessous := _surface(p.x)
	if v.y < 0.0 and p.y <= vague.pt(dessous).y:
		_recevoir(dessous)

## L'eau la plus haute à la verticale de x : son indice sur la nappe.
func _surface(x: float) -> float:
	var mieux := 1.0
	var haut := -9.0
	var avant := vague.pt(4.0)
	for i in range(6, 170, 2):
		var q := vague.pt(i)
		if (q.x - x) * (avant.x - x) <= 0.0 and maxf(q.y, avant.y) > haut:
			haut = maxf(q.y, avant.y)
			mieux = i - 2.0 * clampf(absf(q.x - x) / maxf(absf(q.x - avant.x), 0.001), 0.0, 1.0)
		avant = q
	return mieux

## Réception : dans le sens de la marche, sur une pente qui amortit. Sinon il perd l'équilibre.
func _recevoir(ou: float) -> void:
	var o: Dictionary = fs.aerien
	var fini := tour
	vol = 0.0
	_pose = 0.0
	if ou > U_DERRIERE - 5.0 or (ou > VagueForme.U_LEVRE and vague.a < 0.1 and p.x < 0.0):
		u = maxf(ou, 129.0)
		_reperes()
		_fin(FINI, "Retombé derrière la vague")
		return
	if ou > U_DESCENDU and vague.a > 0.1:          # posé sur la lèvre : il continue en floater
		_vers(minf(ou, U_DESSUS))
		v = tl * v.z
		flotte = PAS
		_chute_v = 0.0
		return
	_vers(minf(ou, VagueForme.U_LEVRE - 4.0))
	var choc := -v.dot(n)
	v += n * choc
	var r := v - _eau()
	var devers := rad_to_deg((cap - n * cap.dot(n)).angle_to(r))
	cap = (cap - n * cap.dot(n)).normalized()
	equilibre -= smoothstep(o.travers[0], o.travers[1], devers) + smoothstep(o.choc[0], o.choc[1], choc)
	if equilibre <= 0.0:
		_fin(CHUTE, ("Tour pas fini" if fini > 60.0 and fini < 300.0 else "Réception de travers") if devers > o.travers[0] else "Réception trop dure")

## La mousse avance le long de la crête : au bout d'un retour, le rail présenté (pouce en haut), elle renvoie vers l'épaule.
func _rebondir(dt: float) -> Vector3:
	var b: Dictionary = fs.rebond
	_retour_s = 0.0 if v.z < -b.recul and commande.x < -b.arriere and glisse <= 0.0 else _retour_s + dt
	appui_mousse = false
	if etat != DEBOUT or t_ride < 1.0 or _retour_s > b.duree_s or commande.y < b.pouce or vague.a < b.age:
		if _retour_s > b.oubli_s:
			rebond = 0.0
		return Vector3.ZERO
	vague.viser(z - b.nez_m)                   # c'est le nez de la planche qui la touche, puis les pieds
	var blanc := vague.ecume(u)
	vague.viser(z)
	var contact := smoothstep(b.ecume[0], b.ecume[1], maxf(blanc, vague.ecume(u)))
	appui_mousse = contact > 0.05
	var pousse: float = b.poussee * contact * maxf(minf(vague.v_en(z), b.vitesse_max) + b.elan - v.z, 0.0)
	rebond += pousse * dt
	return tl * pousse

## Pompage : fléchi en bas, il se redresse en remontant et pousse contre l'eau. Le travail des jambes devient de la vitesse.
## Seulement près de la cassure, là où la face est raide et où la vague va au moins aussi vite que lui (choix de jeu : pas d'élan involontaire), et pouce vers l'avant. Une vraie extension à chaque fois : agiter le pouce ne sert à rien.
func _pomper(rl: float, dt: float) -> Vector3:
	var o: Dictionary = fs.pompage
	_jambes = move_toward(_jambes, commande.y, o.jambes_s * dt)
	_pompe_s += dt
	_pousse_s = maxf(_pousse_s - dt, 0.0)
	if commande.x < o.avant:
		_flechi = false
	elif commande.y < 0.0 and _jambes < -o.flexion:
		_flechi = true
	elif _flechi and _jambes > 0.0:
		_flechi = false
		if _pompe_s > o.repos_s:
			_pompe_s = 0.0
			_pousse_s = o.duree_s
	if _pousse_s <= 0.0 or not peut_pomper or etat != DEBOUT or mousse > 0.2 or vague.a < o.age or vague.v_en(z + 2.0) < v.z * o.besoin or tu.y < o.pente:
		return Vector3.ZERO
	pompes += int(_pousse_s >= o.duree_s)             # comptée une fois, quand elle sert vraiment
	return tl * maxf(cap.dot(tl), 0.0) * o.travail / (o.duree_s * maxf(rl, 3.0))      # le long de la vague, pas vers la crête

## Ride fini : il ralentit et la vague passe sous lui.
func _deriver(dt: float) -> void:
	if plonge:
		p -= (n + Vector3(0.6, 0.0, 0.0)) * 3.5 * dt
		return
	v = v.lerp(tu * (vague.c - 1.0), dt * 2.5)
	acc = acc.lerp(Vector3.ZERO, dt * 5.0)
	virage = lerpf(virage, 0.0, dt * 5.0)
	if u > VagueForme.U_LEVRE - 1.5 and u < 129.0:
		u = 129.0                                   # de l'autre côté de la crête
	_deplacer(dt)

## Avance puis se recolle à la nappe, sans perdre d'énergie dans la courbure.
func _deplacer(dt: float) -> void:
	var voulu := p - _saut + v * dt
	z += v.z * dt
	vague.viser(z)
	for _i in 2:
		var pas := vague.pt(u + 0.5) - vague.pt(u - 0.5)
		u = clampf(u + clampf((voulu - vague.pt(u)).dot(pas) / maxf(pas.length_squared(), 1e-3 if flotte > 0.0 else 1e-6), -2.0, 2.0), U_DESCENDU - 1.0 if flotte > 0.0 else 1.0, 172.0 if etat == FINI or flotte > 0.0 else 90.0)
	_reperes()
	var norme := v.length()
	v -= n * v.dot(n)
	if v.length() > 1e-4:
		v = v.normalized() * norme

func _regles(dt: float) -> void:
	var a := vague.a
	pret = etat == RAME and tu.y > fs.pente_depart
	if etat == RAME and a > fs.plonge_age:
		_fin(CHUTE, "")
		return
	if vague.t > vague.duree() + 2.5:
		_fin(FINI, "Vague terminée")
		return
	# Passage derrière la crête.
	if u > VagueForme.U_LEVRE - 1.5:
		if etat == RAME:
			_fin(FINI, "Elle passe sans toi")
		elif a > -0.4 and vague.creux_ici > 0.3:
			_fin(CHUTE, "Emporté par la lèvre")
		else:
			_fin(FINI, "Sorti par l'arrière")
		return
	_surplomb = _surplomb + dt if n.y < 0.02 else 0.0
	if _surplomb > fs.tolerance_surplomb_s or n.y < -0.35:
		_fin(CHUTE, "Emporté par la lèvre")
		return
	var force: float = clampf(vague.H / 1.5, 0.6, 1.8)         # une grosse vague pardonne moins
	# Lèvre au-dessus ou sur la tête.
	dans_tube = false
	if a > 0.0 and vague.creux_ici > 0.3 and u > VagueForme.U_PIED - 8.0:
		var taille: float = lerpf(fs.taille, fs.taille_baissee, baisse) if etat == DEBOUT else 0.35
		var axe := (n + Vector3.UP).normalized()
		var bout := vague.pt(VagueForme.U_BOUT)
		dans_tube = etat == DEBOUT and a > 0.35 and p.x < bout.x + 0.15 and u > VagueForme.U_PIED - 3.0
		# Collé à la paroi, il est sous la voûte : seule la partie qui tombe devant lui est dangereuse.
		var abri: bool = p.x < bout.x - fs.abri and vague.ecume(u) < 0.5
		# L'effleurer déséquilibre, la prendre en plein fait tomber ; une fois retombée (âge 1), elle n'a plus la même force.
		var touche := false
		for i in (9 if a > 0.3 and not abri else 0):
			var q := vague.pt(VagueForme.U_LEVRE + 4.0 + i * 2.35)
			for j in 3:
				touche = touche or q.distance_to(p + axe * taille * (0.4 + 0.3 * j)) < fs.marge_levre
		if touche and _pose > fs.floater.sursis_s:
			equilibre -= dt * force * (fs.rebond.fuite if appui_mousse else 1.0) / lerpf(fs.mousse.levre_s, fs.mousse.levre_tard_s, smoothstep(1.0, 1.8, a))
			if equilibre <= 0.0:
				_fin(CHUTE, "La lèvre t'est tombée dessus")
				return
	if dans_tube:
		t_tube += dt
	var vise := 1.0 if dans_tube or (a > -0.5 and vague.creux_ici > 0.3 and tu.y > 0.5) else clampf(absf(virage) / 26.0, 0.12, 0.75)
	baisse = move_toward(baisse, maxf(vise, mousse), dt * 4.5)
	# Mousse.
	mousse = move_toward(mousse, smoothstep(0.35, 0.85, vague.ecume(u)) if a > 0.2 and etat == DEBOUT else 0.0, dt * 6.0)
	# Filer vers l'épaule aide à tenir ; rester sans rien faire, non. Hors de la mousse, on se rétablit, sauf dans le tube.
	var repos: float = 0.0 if dans_tube else 1.0 / fs.mousse.retour_s
	var fuite: float = 1.0 - fs.mousse.fuite * clampf(commande.x, 0.0, 1.0)
	if appui_mousse:
		fuite *= fs.rebond.fuite
	elif _pose < fs.floater.mousse_s:           # il retombe avec la mousse, pas dessous
		fuite *= fs.floater.mousse
	equilibre += dt * (-mousse * force * fuite / fs.mousse.tenue_s if mousse > 0.2 else repos)
	equilibre = minf(equilibre, 1.0)
	if equilibre <= 0.0:
		_fin(CHUTE, "Rattrapé par la mousse")
		return
	# Nez planté : on arrive droit en bas, à pleine vitesse.
	if etat == DEBOUT and p.y < 0.10 * vague.H and tu.y < 0.25 and v.x > 3.2 and v.normalized().x > 0.90:
		_fin(CHUTE, "Planche plantée")
