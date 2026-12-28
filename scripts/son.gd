## Le son : dose des boucles toutes faites (art/sons, voir tools/generer_sons.py) d'après la physique.
## Rien n'est synthétisé ici. Réglages : data/son.json.
class_name Son
extends Node

const BOUCLES := ["grondement", "chuintement", "mousse", "vent", "planche", "gerbe", "ressac", "tube"]
const VAGUE := ["grondement", "chuintement", "mousse"]     # viennent de la cassure : placés à gauche ou à droite
const FICHIER := "user://son.cfg"
const QUEUE := 64                # images de son ajoutées après la boucle (voir _init)

var fs: Dictionary
var gains := {}                  # volume voulu de chaque boucle (0 : muette)
var impacts := 0                 # coups joués (banc d'essai)
var dernier_impact := 0.0
var souffles := 0
var _voix := {}
var _volumes := {}               # un AudioEffectAmplify par boucle
var _coups: Array[AudioStreamPlayer] = []
var _i_coup := 0
var _pas: Array[AudioStreamPlayer] = []
var pas_faits := 0               # pas entendus (banc d'essai)
var _filtre := AudioEffectLowPassFilter.new()     # distance
var _cote := AudioEffectPanner.new()
var _sourd := AudioEffectLowPassFilter.new()      # tube
var _echo := AudioEffectReverb.new()
var _bus_tube: int
var _tube := 0.0
var _dedans := 0.0               # secondes passées dans ce tube
var _dehors := 0.0               # secondes depuis la sortie
var _souffle: AudioStreamPlayer
var _z_impact := 0.0
var _avant := -1.0               # âge de la cassure à l'image précédente
var _etat := -1
var _ages := PackedFloat32Array()
var _spot: SpotSim               # spot écouté depuis la plage

func _init() -> void:
	fs = JSON.parse_string(FileAccess.get_file_as_string("res://data/son.json"))
	# Vague (distance, côté) → Mer (tube) → Master (limiteur).
	_bus_tube = _bus("Mer", "Master")
	var bv := _bus("Vague", "Mer")
	AudioServer.add_bus_effect(bv, _filtre)
	AudioServer.add_bus_effect(bv, _cote)
	_echo.room_size = 0.25              # cavité de quelques mètres
	_echo.damping = 0.5
	_echo.hipass = 0.15
	AudioServer.add_bus_effect(_bus_tube, _sourd)
	AudioServer.add_bus_effect(_bus_tube, _echo)
	var limite := AudioEffectHardLimiter.new()
	limite.pre_gain_db = fs.gain_db
	limite.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limite)
	for nom: String in BOUCLES:
		var flux: AudioStreamWAV = load("res://art/sons/%s.wav" % nom)
		flux.loop_mode = AudioStreamWAV.LOOP_FORWARD
		flux.loop_begin = 0
		# Godot 4.8 lit une image après loop_end : elle doit exister, sinon Android tue l'appli (godot#126555).
		flux.loop_end = roundi(flux.get_length() * flux.mix_rate) - QUEUE
		# Volume réglé par un effet et jamais sur le lecteur : le changer à chaque image peut aussi planter (godot#124217).
		var volume := AudioEffectAmplify.new()
		volume.volume_db = -80.0
		AudioServer.add_bus_effect(_bus(nom, "Vague" if nom in VAGUE else "Mer"), volume)
		_volumes[nom] = volume
		_voix[nom] = _lecteur(flux, nom)
		gains[nom] = 0.0
	for i in 6:
		_coups.append(_lecteur(load("res://art/sons/impact%d.wav" % (i % 3 + 1)), "Vague"))
	_souffle = _lecteur(load("res://art/sons/souffle.wav"), "Mer")
	for i in 3:
		_pas.append(_lecteur(load("res://art/sons/pas%d.wav" % (i + 1)), "Mer"))
		_pas[i].volume_linear = fs.plage.pas
	var c := ConfigFile.new()
	c.load(FICHIER)
	couper(c.get_value("son", "coupe", false))

func _ready() -> void:
	for nom in _voix:
		_voix[nom].play(randf() * 7.0)

func _bus(nom: String, vers: String) -> int:
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, nom)
	AudioServer.set_bus_send(i, vers)
	return i

func _lecteur(flux: AudioStream, bus: String) -> AudioStreamPlayer:
	var l := AudioStreamPlayer.new()
	l.stream = flux
	l.bus = bus
	add_child(l)
	return l

func est_coupe() -> bool:
	return AudioServer.is_bus_mute(0)

func couper(oui: bool) -> void:
	AudioServer.set_bus_mute(0, oui)

func basculer() -> void:
	couper(not est_coupe())
	var c := ConfigFile.new()
	c.set_value("son", "coupe", est_coupe())
	c.save(FICHIER)

## Vagues de côté, temps arrêté : la mer se tait en douceur.
func silence(delta: float) -> void:
	for nom in gains:
		gains[nom] = 0.0
	_appliquer(delta, false)

## Sur la vague. sens : 1 pour une droite (la cassure est à droite de l'écran), −1 pour une gauche.
func surf(s: Surfeur, sens: float, delta: float) -> void:
	var v := s.vague
	var g: Dictionary = fs.surf
	var zc := v.z_cassure()
	var creux: float = clampf(v.creux * v.spot_en(zc, 2), 0.0, 1.0)
	var casse := smoothstep(-0.2, 0.8, v.t) * v.reste
	var force: float = pow(v.H / fs.hauteur_ref, 0.7)
	var pres := lerpf(0.5, 1.0, exp(-absf(s.z - zc) / 15.0))
	var debout := s.etat == Surfeur.DEBOUT
	var vitesse: float = s.vitesse_sol() / fs.vitesse_ref if debout else 0.0
	gains.grondement = g.grondement * force * (0.4 * v.vie * (1.0 - casse) + casse * pres) * lerpf(0.55, 1.0, creux)
	gains.chuintement = g.chuintement * force * casse * pres * (1.0 - creux)
	gains.mousse = g.mousse * force * casse * pres
	gains.vent = g.vent * minf(0.35 + s.vent.length() / fs.vent_ref * 0.6 + vitesse * 0.6, 1.6)
	gains.planche = g.planche * minf(vitesse, 1.4)
	var effort := maxf(absf(s.virage), 24.0 if s.glisse > 0.0 or s.appui_mousse or s._pose < 0.25 else 0.0)
	gains.gerbe = g.gerbe * smoothstep(fs.virage_bas, fs.virage_haut, effort) * (1.0 + 0.04 * maxf(effort - fs.virage_haut, 0.0)) if debout else 0.0
	if s.vol > 0.0:                          # en l'air, l'eau se tait sous la planche
		gains.planche = 0.0
		gains.gerbe = 0.0
	gains.ressac = 0.0
	# Dans le tube : le grondement enfle tout autour, le vent ne passe plus.
	var dans_tube := s.dans_tube and debout
	gains.tube = g.tube * force if dans_tube else 0.0
	if dans_tube:
		_dedans += delta
		_dehors = 0.0
		gains.vent *= 0.35
		gains.grondement *= fs.grondement_tube
	else:
		_dehors += delta
	if _dehors > fs.souffle_retard_s:        # vraiment sorti, pas un aller-retour
		if _dedans > fs.souffle_apres_s and debout and not _souffle.playing:
			_souffle.volume_linear = g.souffle * minf(force * creux, 1.2)      # le tube recrache son air derrière lui
			_souffle.play()
			souffles += 1
		_dedans = 0.0
	_voix.tube.pitch_scale = clampf(fs.hauteur_ref / maxf(v.H, 0.3), 0.75, 1.5)
	_voix.planche.pitch_scale = clampf(0.8 + 0.25 * vitesse, 0.7, 1.3)
	_hauteur(v.H)
	_cote.pan = lerpf(0.35, 0.1, _tube) * sens
	_filtre.cutoff_hz = 20000.0
	# La lèvre tombe : un premier coup franc, puis d'autres, irréguliers, tant que la cassure avance.
	var chute := v.t - v.tf
	if chute < 0.0 or chute < _avant:
		_z_impact = -INF
	elif creux > fs.creux_impact and casse > 0.5 and zc >= _z_impact:
		_coup(g.impact * force * creux * pres * (1.0 if _z_impact == -INF else fs.impact_suite * randf_range(0.5, 1.0)))
		_z_impact = zc + randf_range(fs.impact_suite_m[0], fs.impact_suite_m[1])
	_avant = chute
	if s.etat == Surfeur.CHUTE and _etat != Surfeur.CHUTE:
		_coup(g.impact * 0.9)
	_etat = s.etat
	_appliquer(delta, dans_tube)

## Depuis la plage : chaque morceau de la ligne de cassure s'entend selon sa distance, avec le retard du son.
func plage(vue: VuePlage, delta: float, volume := 1.0) -> void:
	var g: Dictionary = fs.plage
	var l := vue.ligne
	var nz := l.size() / 8
	var omega := TAU / vue.periode
	var e := Vector3.ZERO                # énergie : grondement, chuintement, mousse
	var cote := 0.0
	var neuf := _spot != vue._spot       # autre spot : ne pas prendre le saut pour une vague qui casse
	_spot = vue._spot
	_ages.resize(nz)
	for j in range(0, nz, 3):
		var casse := l[(nz + j) * 4]
		if casse < 0.5:
			continue
		var vers := vue.vers_cassure(j)      # en mètres, dans le repère de la caméra (x : à droite)
		var d := maxf(vers.length(), 20.0)
		var tours: float = (omega * (vue.temps - d / fs.vitesse_son) - l[j * 4]) / TAU
		var age: float = (tours - floorf(tours)) * TAU / omega
		var creux := clampf(l[j * 4 + 3], 0.0, 1.0)
		var n: float = vue.serie[posmod(int(floorf(tours)), Series.N)] * l[j * 4 + 2] / fs.hauteur_ref * fs.distance_ref_m / d
		var p := n * n * 0.25
		var ici := Vector3(p * creux * exp(-age / 1.2), p * (1.0 - creux) * exp(-age / 1.8), p * exp(-age / 2.5)) * smoothstep(0.0, 0.25, age)
		e += ici
		cote += (ici.x + ici.y + ici.z) * vers.x / d
		if j % 12 == 0 and not neuf and age < _ages[j] - 1.0 and creux > fs.creux_impact:
			_coup(g.impact * n * creux * randf_range(0.5, 1.0) * volume)
		_ages[j] = age
	var total := e.x + e.y + e.z
	gains.grondement = g.grondement * minf(sqrt(e.x), 1.3) * volume
	gains.chuintement = g.chuintement * minf(sqrt(e.y), 1.3) * volume
	gains.mousse = g.mousse * minf(sqrt(e.z), 1.3) * volume
	gains.vent = g.vent * (0.5 + vue.force_vent() / fs.vent_ref) * volume
	gains.ressac = g.ressac * lerpf(1.0, 0.45, smoothstep(12.0, 50.0, vue.pos.x)) * volume      # plus loin de l'eau sur la dune
	gains.planche = 0.0
	gains.gerbe = 0.0
	gains.tube = 0.0
	_cote.pan = lerpf(_cote.pan, 0.8 * cote / total if total > 1e-4 else 0.0, 1.0 - exp(-4.0 * delta))
	_filtre.cutoff_hz = fs.coupe_loin_hz
	_hauteur(fs.hauteur_ref)
	_etat = -1
	_appliquer(delta, false)

## Une grosse vague gronde plus grave.
func _hauteur(H: float) -> void:
	_voix.grondement.pitch_scale = clampf(pow(fs.hauteur_ref / maxf(H, 0.3), 0.25), 0.8, 1.25)

func _coup(volume: float) -> void:
	var l := _coups[_i_coup]
	if volume < 0.01 or l.playing:
		return
	impacts += 1
	dernier_impact = volume
	_i_coup = (_i_coup + 1) % _coups.size()
	l.volume_linear = minf(volume, 1.2)
	l.pitch_scale = _voix.grondement.pitch_scale * randf_range(0.92, 1.08)
	l.play()

## Un pied sur le sable mouillé, jamais deux fois tout à fait le même.
func pas() -> void:
	var l := _pas[pas_faits % 3]
	pas_faits += 1
	l.pitch_scale = randf_range(0.88, 1.12)
	l.play()

func _appliquer(delta: float, dans_tube: bool) -> void:
	var k := 1.0 - exp(-fs.suivi * delta)
	for nom: String in gains:
		var volume: AudioEffectAmplify = _volumes[nom]
		volume.volume_db = maxf(linear_to_db(lerpf(db_to_linear(volume.volume_db), gains[nom], k)), -80.0)
	_tube = move_toward(_tube, 1.0 if dans_tube else 0.0, delta / (fs.entree_tube_s if dans_tube else fs.sortie_tube_s))
	for i in 2:
		AudioServer.set_bus_effect_enabled(_bus_tube, i, _tube > 0.0)
	_sourd.cutoff_hz = 16000.0 * pow(fs.coupe_tube_hz / 16000.0, _tube)
	_echo.wet = fs.echo_tube * _tube

## Haut-parleur (16 × 14 pixels), barré quand le son est coupé.
static func icone(coupe: bool) -> Texture2D:
	var img := Image.create(16, 14, false, Image.FORMAT_RGBA8)
	var clair := Color("f6dba4")
	img.fill_rect(Rect2i(1, 5, 3, 4), clair)
	for i in 4:
		img.fill_rect(Rect2i(4 + i, 4 - i, 1, 6 + 2 * i), clair)
	if coupe:
		for i in 5:
			img.set_pixel(10 + i, 4 + i, Color("ff8c3a"))
			img.set_pixel(14 - i, 4 + i, Color("ff8c3a"))
	else:
		img.fill_rect(Rect2i(10, 5, 1, 4), clair)
		img.fill_rect(Rect2i(12, 3, 1, 8), clair)
		img.fill_rect(Rect2i(14, 1, 1, 12), clair)
	return ImageTexture.create_from_image(img)
