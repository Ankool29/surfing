## Vrais fonds d'une région (fiche JSON, data/cote/*.bin) et marée du jour. Aucun nœud.
## Finistère : data/cote.json, tools/generer_spots.py ; ailleurs : data/cote_<région>.json, tools/generer_monde.py.
class_name Cote
extends RefCounted

var fc: Dictionary
var caracteres: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/caracteres.json"))      # ce qui fait l'identité de chaque spot
var coefficient := 70.0
var maree := 0.0                     # −1 basse mer, 1 haute mer
var nom_maree := ""
var direction := 0.0                 # d'où vient la houle : degrés au nord de l'ouest

func _init(region := "finistere") -> void:
	fc = JSON.parse_string(FileAccess.get_file_as_string("res://data/cote.json" if region == "finistere" else "res://data/cote_%s.json" % region))

func tirer(graine: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([graine, "maree"])
	coefficient = roundf(clampf(r.randfn(fc.maree.coefficient[0], fc.maree.coefficient[1]), fc.maree.limites[0], fc.maree.limites[1]))
	if fc.has("houle"):                  # ailleurs, chaque houle de la région a sa direction (Journee.tirer)
		direction = roundf(clampf(r.randfn(fc.houle.direction[0], fc.houle.direction[1]), -fc.houle.limite, fc.houle.limite))
	var k := r.randi() % 4
	maree = [-1.0, r.randf_range(-0.4, 0.4), 1.0, r.randf_range(-0.4, 0.4)][k]
	nom_maree = ["basse", "montante", "haute", "descendante"][k]

## Hauteur de la mer du jour à ce spot, en mètres IGN69 (port de référence le plus proche).
func niveau(cle: String) -> float:
	var f: Dictionary = fc.spots[cle]
	return f.niveau_moyen + maree * coefficient / 100.0 * f.demi_marnage

## Part de la hauteur d'une houle qui arrive jusqu'au spot : le reste est arrêté par les pointes et les îles.
func abri(cle: String, venue: float) -> float:
	var t: Array = fc.spots[cle].abri
	var q := clampf((venue + 90.0) / 180.0, 0.0, 0.999) * (t.size() - 1)
	return lerpf(t[int(q)], t[int(q) + 1], q - int(q))

## D'où vient ce qui arrive avec cet angle (degrés au nord de l'ouest) : « l'ouest-nord-ouest »…
static func provenance(angle: float) -> String:
	const ROSE := ["l'ouest", "l'ouest-nord-ouest", "le nord-ouest", "le nord-nord-ouest", "le nord", "le nord-nord-est", "le nord-est", "l'est-nord-est", "l'est", "l'est-sud-est", "le sud-est", "le sud-sud-est", "le sud", "le sud-sud-ouest", "le sud-ouest", "l'ouest-sud-ouest"]
	return ROSE[posmod(roundi(angle / 22.5), 16)]

## Le relevé d'un spot, à charger une fois par journée : altitude, puis relief solide, en mètres.
func lire(cle: String) -> Dictionary:
	var f: Dictionary = fc.spots[cle].duplicate()
	var brut := Image.create_from_data(int(f.nz), 2 * int(f.nx), false, Image.FORMAT_RH, FileAccess.get_file_as_bytes("res://data/cote/%s.bin" % cle))
	brut.convert(Image.FORMAT_RF)
	var tout := brut.get_data().to_float32_array()
	f.altitude = tout.slice(0, int(f.nx) * int(f.nz))
	f.solide = tout.slice(int(f.nx) * int(f.nz))
	f.niveau = niveau(cle)
	f.caractere = caracteres[cle]
	return f

## Valeur lissée au point u (rang, vers la terre), v (colonne, le long du rivage).
static func valeur(t: PackedFloat32Array, f: Dictionary, u: float, v: float) -> float:
	var nz := int(f.nz)
	u = clampf(u, 0.0, int(f.nx) - 1.001)
	v = clampf(v, 0.0, nz - 1.001)
	var o := int(u) * nz + int(v)
	var b := v - int(v)
	return lerpf(lerpf(t[o], t[o + 1], b), lerpf(t[o + nz], t[o + nz + 1], b), u - int(u))

## Donne au spot le fond réel autour de z0 (mètres le long du rivage). Le bord de l'eau tombe au rang voulu.
func poser(s: SpotSim, f: Dictionary, z0: float) -> void:
	var pas: float = f.pas
	var nz := int(f.nz)
	var alt: PackedFloat32Array = f.altitude
	var mer: float = f.niveau
	var v0 := 0.5 * (nz - 1) + (z0 - 0.5 * (s.nz - 1) * s.dz) / pas
	var bord := int(f.nx) - 1            # premier rang où l'eau manque sur la moitié du rivage
	for i in int(f.nx):
		var secs := 0
		for j in range(0, s.nz, 6):
			secs += int(alt[i * nz + clampi(int(v0 + j * s.dz / pas), 0, nz - 1)] > mer - 0.6)
		if secs * 12 >= s.nz:
			bord = i
			break
	var u0: float = bord - fc.rang_du_bord * s.dx / pas
	s.famille = SpotSim.REEL
	s.reel = {"releve": f, "u0": u0, "v0": v0, "pente_m": fc.get("pente_m", 8.0), "creux": f.caractere.creux}
	# Colonnes et poids calculés une fois : cette boucle tourne pour chaque place essayée.
	var col := PackedInt32Array()
	var poids := PackedFloat32Array()
	for j in s.nz:
		var v := clampf(v0 + j * s.dz / pas, 0.0, nz - 1.001)
		col.append(int(v))
		poids.append(v - int(v))
	s.h.resize(s.nx * s.nz)
	for i in s.nx:
		var u := clampf(u0 + i * s.dx / pas, 0.0, int(f.nx) - 1.001)
		var o := int(u) * nz
		var a := u - int(u)
		for j in s.nz:
			var k := o + col[j]
			var b := poids[j]
			s.h[i * s.nz + j] = maxf(mer - (1.0 - a) * (alt[k] + (alt[k + 1] - alt[k]) * b) - a * (alt[k + nz] + (alt[k + nz + 1] - alt[k + nz]) * b), 0.15)

## Met le vrai fond en pointe pour que la vague déroule : le pic avance vers le large, ses épaules reculent.
## Les bosses et les creux du relevé restent. angles : à gauche (z < pic) et à droite du pic, en degrés ; longueur : des épaules (m).
static func modeler(s: SpotSim, pic: float, angles: Vector2, longueur: float) -> void:
	var src := s.h.duplicate()
	var recul := PackedFloat32Array()
	var maxi_ := 0.0
	for j in s.nz:
		var z := j * s.dz - pic
		var d := tan(deg_to_rad(angles.y if z > 0.0 else angles.x)) * longueur * tanh(absf(z) / longueur)      # pente tenue sur tout le ride, puis l'épaule s'aplatit
		recul.append(d)
		maxi_ = maxf(maxi_, d)
	for i in s.nx:
		var libre := 1.0 - smoothstep(s.nx - 50.0, s.nx - 10.0, i)      # le bord de l'eau ne bouge pas
		for j in s.nz:
			var q := clampf(i - (recul[j] - 0.5 * maxi_) / s.dx * libre, 0.0, s.nx - 1.001)
			var k := int(q) * s.nz + j
			s.h[i * s.nz + j] = lerpf(src[k], src[k + s.nz], q - int(q))

## Part du rivage où l'on peut se tenir sur le sable, au bord de l'eau (0 : que de la roche).
func sable(s: SpotSim, f: Dictionary) -> float:
	var n := 0
	for j in range(0, s.nz, 5):
		n += int(valeur(f.solide, f, s.reel.u0 + ((s.nx - 15) * s.dx + 25.0) / f.pas, s.reel.v0 + j * s.dz / f.pas) < f.niveau + 0.5)
	return n * 5.0 / s.nz

## Relief au-dessus de la mer du jour, pour la vue de la plage : une petite texture (une valeur par point, en mètres).
static func relief(f: Dictionary) -> PackedByteArray:
	var t: PackedFloat32Array = f.solide.duplicate()
	for k in t.size():
		t[k] = maxf(t[k] - f.niveau, 0.0)
	return t.to_byte_array()
