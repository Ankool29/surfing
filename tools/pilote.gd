## Pilote automatique (banc d'essai et films) : se lève au bon moment, puis vise un âge de déferlement.
extends RefCounted

var age_vise := -0.8   # < 0 : devant la cassure ; > 0 : dans le tube

func _init(age: float) -> void:
	age_vise = age

func piloter(s: Surfeur) -> void:
	if s.etat == Surfeur.RAME:
		if s.pret and s.tu.y > 0.42:
			s.se_lever()
		return
	if s.t_etat < 0.6:
		s.commande = Vector2(0.2, -0.5)
		return
	var f := s.vague
	var but := minf(age_vise, -1.0 + maxf(s.t_ride - 3.0, 0.0) * 0.8)   # il recule progressivement
	var avance := (f.a - but) * f.tf * f.v_en(s.z)          # mètres de retard sur le point visé
	var x := clampf(avance * 0.5 + (f.v_en(s.z) - s.v.z) * 0.35, -1.0, 1.0)
	var haut := (0.48 if but > -0.3 and age_vise > 0.0 else 0.5 + 0.2 * sin(s.t_ride * 2.2)) * f._h
	s.commande = Vector2(x, clampf((haut - s.p.y) * 1.6 / maxf(f.H * 0.5, 0.4) - s.v.y * 0.25, -1.0, 0.8))
