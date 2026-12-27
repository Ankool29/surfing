## Les séries de vagues : la taille de chaque vague d'une journée, l'une après l'autre. Aucun nœud.
## Somme de houles de périodes voisines : leur enveloppe fait les séries (docs/ETAPE9.md). Réglages : data/journee.json.
class_name Series
extends RefCounted

const N := 64                # la suite se répète toutes les 64 vagues

## Facteur de taille par vague, dans l'ordre d'arrivée. Tempête lointaine : houle triée, séries plus longues.
static func tirer(graine: int, distance_km: float, f: Dictionary) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([graine, "series"])
	var largeur := lerpf(f.largeur_proche, f.largeur_loin, distance_km / (distance_km + 1500.0))
	var a := PackedFloat32Array()
	var ph := PackedFloat32Array()
	for q in N:                          # composantes : q − N/2 cycles de battement sur N vagues
		var x := (q - N / 2) / float(N) / largeur
		a.append(exp(-0.25 * x * x) * sqrt(-log(maxf(r.randf(), 1e-6))))
		ph.append(r.randf() * TAU)
	var env := PackedFloat32Array()
	var e2 := 0.0
	for n in N:
		var s := Vector2.ZERO
		for q in N:
			s += Vector2.from_angle(ph[q] + TAU * (q - N / 2) * n / float(N)) * a[q]
		env.append(s.length_squared())
		e2 += s.length_squared() / N
	# Hauteurs de Rayleigh ramenées dans la plage du jeu, sans changer leur ordre.
	for n in N:
		env[n] = lerpf(f.taille[0], f.taille[1], 1.0 - exp(-env[n] / e2))
	return env

static func unie() -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(N)
	s.fill(1.0)
	return s
