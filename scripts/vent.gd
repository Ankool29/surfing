## Le vent : la houle qu'une tempête envoie au spot, et ce que le vent local change à la vague. Aucun nœud.
## Formules et sources : docs/ETAPE7.md.
class_name VentSim
extends RefCounted

const G := 9.81

var fv: Dictionary
var force := 0.0             # vent sur le spot (m/s)
var direction := 0.0         # où il va, en degrés : 0 vers la plage (vent de mer), 180 vers le large (vent de terre)

func _init(config := {}) -> void:
	fv = config if config.size() > 0 else JSON.parse_string(FileAccess.get_file_as_string("res://data/vent.json"))

## Houle d'une tempête : vent U (m/s) soufflant sur X km pendant duree h, à D km du spot. x = H (m), y = T (s).
func houle(U: float, X: float, duree: float, D: float) -> Vector2:
	var x_duree := pow(duree * 3600.0 * pow(U, 0.34) * pow(G, 0.33) / 77.23, 1.0 / 0.67) / 1000.0
	var x := minf(X, x_duree)
	var u2 := 0.001 * (1.1 + 0.035 * U) * U * U
	var q := G * x * 1000.0 / u2
	var H := 0.0413 * sqrt(q) * u2 / G
	var T := 0.651 * pow(q, 1.0 / 3.0) * sqrt(u2) / G
	return Vector2(H * x / (x + D), T * (1.0 + fv.allonge_periode * D / (D + fv.allonge_km)))

## Vent le long de la marche de la vague, rapporté à sa vitesse : > 0 vent de mer, < 0 vent de terre.
func relatif(theta_vague: float, c: float) -> float:
	return force * cos(deg_to_rad(direction) - theta_vague) / c

## Facteur sur H/h à la cassure : plus tard par vent de terre, plus tôt par vent de mer.
func facteur_cassure(W: float) -> float:
	if W < 0.0:
		return 1.0 + fv.H_sur_h_terre * smoothstep(0.0, 1.2, -W)
	return 1.0 - minf(fv.H_sur_h_mer * W, fv.H_sur_h_mer_max)

## Creux de la vague (0 douce, 1 tube, au-delà grand tube) à partir du nombre d'Iribarren.
func creux(iribarren: float, W: float) -> float:
	# L'effet est le plus fort à la limite entre douce et creuse : le vent décale cette limite.
	var base := smoothstep(0.3, 0.65, iribarren * (1.0 - fv.transition * clampf(W, -1.0, 1.0)))
	if W < 0.0:
		return base * (1.0 + (fv.creux_terre_max - 1.0) * clampf(W / fv.W_terre, 0.0, 1.0))
	return base * (1.0 - 0.22 * clampf(W / fv.W_mer, 0.0, 1.0)) * (1.0 - 0.7 * smoothstep(fv.W_mer, 3.0, W))
