## Eau de la zone de déferlement simulée en MLS-MPM 2D sur le GPU (shaders/mpm.glsl). Aucun nœud.
## Repère de la fenêtre : cellules de `cellule` mètres, x vers la plage, y vers le haut.
class_name TubeSim
extends RefCounted

const FLOTTANTS_PAR_PARTICULE := 12

var f: Dictionary
var rd: RenderingDevice
var erreur := ""
var nx := 320
var ny := 96
var cellule := 0.2
var n_part := 0
var dt := 0.0
var t := 0.0
var duree_calcul_ms := 0.0
var temps_simule := 0.0      # secondes simulées au dernier appel d'avancer()
# Fond et houle, en cellules : fond(x) = max(y_mer − min(hl, pente·(xp − x), pente_abs·(xq − x)), 2)
var y_mer := 0.0
var hl := 0.0
var pente := 0.0
var xp := 0.0
var x_piston := 0.0         # position actuelle du batteur
var u_piston := 0.0
var xq := 0.0               # bout de la plage absorbante
var pente_abs := 0.1
var w := 0.0
# Houle voulue devant le batteur (méthode de Goring : u = c·η / (h + η)), en cellules
var _H := 0.0
var _c := 0.0
var _h := 0.0
var _pointe := 1.0
var _moyenne := 0.5
var _u_moyen := 0.0

var _shader: RID
var _pipeline: RID
var _buffers: Array[RID] = []
var _jeu: RID
var _densite := PackedByteArray()
var _profils := PackedFloat32Array()
var x_casse := 0.0           # point de déferlement prévu par HouleSim, en cellules de la fenêtre

static func charger_constantes(chemin := "res://data/fluide.json") -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(chemin))

func _init(constantes: Dictionary) -> void:
	f = constantes
	nx = f.nx
	ny = f.ny
	cellule = f.cellule_m
	dt = f.cfl * cellule / f.vitesse_son
	rd = RenderingServer.create_local_rendering_device()
	if rd == null:
		erreur = "Pas de calcul GPU sur cet appareil"
		return
	var spirv: RDShaderSPIRV = (load("res://shaders/mpm.glsl") as RDShaderFile).get_spirv()
	if spirv.compile_error_compute != "":
		erreur = "Shader MPM : " + spirv.compile_error_compute
		return
	_shader = rd.shader_create_from_spirv(spirv)
	_pipeline = rd.compute_pipeline_create(_shader)

## Fenêtre placée autour du point de déferlement, eau au repos au départ, houle créée par un batteur à piston.
func demarrer_houle(sim: HouleSim) -> bool:
	var x_plage: float = sim.n * sim.dx * sim.p.part_plage
	var x_b := (sim.i_casse + 0.5) * sim.dx if sim.i_casse >= 0 else x_plage
	var x_droite := minf(x_plage + f.plage_m, x_b + f.apres_casse_m)
	var x_gauche := maxf(0.0, x_droite - nx * cellule)
	var col := int(x_gauche / sim.dx)
	x_casse = (x_b - x_gauche) / cellule
	hl = sim.p.profondeur_large / cellule
	pente = sim.pente
	xp = (x_plage - x_gauche) / cellule
	y_mer = minf(minf(hl, pente * xp) + 3.0, ny - f.marge_haut_cellules)
	_h = y_mer - maxf(y_mer - minf(hl, pente * xp), 2.0)
	_H = sim.hauteur[col] / cellule
	_c = sim.omega / (sim.k[col] * cellule)
	_pointe = sim.pointe[col]
	_moyenne = sim.moyenne[col]
	w = sim.omega
	# Vitesse moyenne retirée pour que le batteur ne dérive pas ; course estimée pour placer la plaque.
	var somme := 0.0
	var cumul := 0.0
	var cumul_min := 0.0
	for j in 64:
		somme += _vitesse_goring(TAU * j / (64.0 * w))
	_u_moyen = somme / 64.0
	for j in 64:
		cumul += (_vitesse_goring(TAU * j / (64.0 * w)) - _u_moyen) * TAU / (64.0 * w)
		cumul_min = minf(cumul_min, cumul)
	x_piston = 4.0 - cumul_min
	u_piston = 0.0
	xq = nx - 4.0
	pente_abs = f.pente_plage_absorbante
	var parts := PackedFloat32Array()
	for cx in range(ceili(x_piston), nx):
		var yb := maxf(y_mer - minf(hl, minf(pente * (xp - cx - 0.5), pente_abs * (xq - cx - 0.5))), 2.0)
		for cy in range(int(yb), ceili(y_mer)):
			for s in 4:
				var px := cx + 0.25 + 0.5 * (s & 1)
				var py := cy + 0.25 + 0.5 * (s >> 1)
				if py > yb and py < y_mer:
					parts.append_array(PackedFloat32Array([px, py, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0]))
	return _creer(parts)

## Rupture de barrage sur fond plat (banc d'essai) : colonne d'eau largeur × hauteur cellules.
func demarrer_barrage(largeur: int, hauteur: int) -> bool:
	hl = 0.0
	pente = 1.0
	xp = 1.0e6
	y_mer = 2.0
	_H = 0.0
	_u_moyen = 0.0
	x_piston = 0.0
	u_piston = 0.0
	xq = 1.0e6
	pente_abs = 1.0
	var parts := PackedFloat32Array()
	for cx in largeur:
		for cy in hauteur:
			for s in 4:
				parts.append_array(PackedFloat32Array([2 + cx + 0.25 + 0.5 * (s & 1), 2 + cy + 0.25 + 0.5 * (s >> 1), 0, 0, 0, 0, 0, 0, 1, 0, 0, 0]))
	return _creer(parts)

func _creer(parts: PackedFloat32Array) -> bool:
	_liberer_buffers()
	n_part = parts.size() / FLOTTANTS_PAR_PARTICULE
	t = 0.0
	var tailles := [parts.size() * 4, nx * ny * 16, nx * ny * 8, nx * ny * 8, nx * 16]
	var uniformes: Array[RDUniform] = []
	for b in 5:
		var rid := rd.storage_buffer_create(tailles[b], parts.to_byte_array() if b == 0 else PackedByteArray())
		_buffers.append(rid)
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.binding = b
		u.add_id(rid)
		uniformes.append(u)
	_jeu = rd.uniform_set_create(uniformes, _shader, 0)
	return _jeu.is_valid()

## Avance d'environ `duree` secondes (plafonné à pas_max_par_image sous-pas), puis lit masse et écume.
func avancer(duree: float) -> void:
	var n_pas := clampi(ceili(duree / dt), 1, int(f.pas_max_par_image))
	var debut := Time.get_ticks_usec()
	var groupes_grille := ceili(nx * ny / 64.0)
	var groupes_part := ceili(n_part / 64.0)
	var liste := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(liste, _pipeline)
	rd.compute_list_bind_uniform_set(liste, _jeu, 0)
	for _p in n_pas:
		var montee := minf(t * w / TAU, 1.0)   # houle qui monte en une période
		u_piston = montee * (_vitesse_goring(t) - _u_moyen)
		x_piston += u_piston * dt
		for mode in 4:
			_constantes(liste, mode)
			rd.compute_list_dispatch(liste, groupes_part if mode % 2 == 1 else groupes_grille, 1, 1)
			rd.compute_list_add_barrier(liste)
		t += dt
	_constantes(liste, 4)
	rd.compute_list_dispatch(liste, groupes_grille, 1, 1)
	rd.compute_list_add_barrier(liste)
	_constantes(liste, 5)
	rd.compute_list_dispatch(liste, ceili(nx / 64.0), 1, 1)
	rd.compute_list_end()
	rd.submit()
	rd.sync()
	_densite = rd.buffer_get_data(_buffers[3])
	_profils = rd.buffer_get_data(_buffers[4]).to_float32_array()
	duree_calcul_ms = (Time.get_ticks_usec() - debut) / 1000.0
	temps_simule = n_pas * dt

## Masse et écume par nœud (2 flottants), prêt pour une Image FORMAT_RGF nx × ny.
func densite() -> PackedByteArray:
	return _densite

## Par colonne x : (face, dessous de lèvre, dessus, écume) en cellules ; sans lèvre les trois hauteurs sont égales.
func profils() -> PackedFloat32Array:
	return _profils

## Positions et vitesses des particules (banc d'essai).
func particules() -> PackedFloat32Array:
	return rd.buffer_get_data(_buffers[0]).to_float32_array()

func _constantes(liste: int, mode: int) -> void:
	var o := PackedByteArray()
	o.resize(80)
	o.encode_s32(0, mode)
	o.encode_s32(4, n_part)
	o.encode_s32(8, nx)
	o.encode_s32(12, ny)
	var vson: float = f.vitesse_son / cellule
	var valeurs := [dt, f.g / cellule, vson * vson, t, u_piston, pente_abs, w, y_mer,
		hl, pente, xp, x_piston, xq, f.ecume_seuil, f.ecume_gain, f.ecume_perte]
	for j in valeurs.size():
		o.encode_float(16 + 4 * j, valeurs[j])
	rd.compute_list_set_push_constant(liste, o, o.size())

## Vitesse de la plaque pour produire la surface η(t) de la houle (forme cnoïdale de HouleSim).
func _vitesse_goring(temps: float) -> float:
	if _H <= 0.0:
		return 0.0
	var eta := _H * (pow(0.5 + 0.5 * cos(-w * temps), _pointe) - _moyenne)
	return _c * eta / (_h + eta)

func _liberer_buffers() -> void:
	if _jeu.is_valid():
		rd.free_rid(_jeu)
	for rid in _buffers:
		rd.free_rid(rid)
	_buffers.clear()
	_jeu = RID()

func liberer() -> void:
	if rd == null:
		return
	_liberer_buffers()
	if _pipeline.is_valid():
		rd.free_rid(_pipeline)
	if _shader.is_valid():
		rd.free_rid(_shader)
	rd.free()
	rd = null
