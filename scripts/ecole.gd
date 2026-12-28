## L'école : une démonstration au ralenti avec le geste du pouce, puis l'essai du joueur sur la même vague, guidé étape par étape.
## Elle emprunte la vue, le surfeur et le pouce du jeu. Vague et vitesses : data/ecole.json.
class_name Ecole
extends Control

signal quitter

enum { LISTE, DEMO, ESSAI, BILAN }

var fe: Dictionary
var vue: VueVague
var pouce: Pouce
var etat := LISTE
var lecon := "bas"
var moniteur: Moniteur
var ralenti := true
var reussites := {}
var _vise := Vector2.ZERO       # geste montré, adouci
var _t := 0.0
var _duree := 0.0               # temps de vague écoulé depuis le début de la leçon
var _demo := false              # le bilan suit une démonstration
var _titre: Label
var _geste: Label
var _pave: Control
var _panneau: PanelContainer
var _lignes := {}
var _boutons: VBoxContainer
var _b_essai: Button
var _b_ralenti: Button

func _init(v: VueVague, p: Pouce) -> void:
	vue = v
	pouce = p
	fe = JSON.parse_string(FileAccess.get_file_as_string("res://data/ecole.json"))
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	_titre = _texte(6, 14)
	_geste = _texte(26, 14)
	_geste.add_theme_color_override("font_color", Color("ffd94a"))
	_pave = Control.new()
	_pave.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_pave.mouse_filter = MOUSE_FILTER_IGNORE
	_pave.draw.connect(_dessiner)
	add_child(_pave)
	_boutons = VBoxContainer.new()
	_boutons.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_boutons.grow_horizontal = GROW_DIRECTION_BEGIN
	_boutons.offset_top = 24
	_boutons.offset_right = -4
	_boutons.add_theme_constant_override("separation", 5)
	add_child(_boutons)
	_b_essai = _bouton(_boutons, "À toi")
	_b_essai.pressed.connect(func() -> void: _lancer(DEMO if etat != DEMO and not (_demo and etat == BILAN) else ESSAI))
	_b_ralenti = _bouton(_boutons, "")
	_b_ralenti.pressed.connect(func() -> void:
		ralenti = not ralenti
		_nommer())
	_bouton(_boutons, "Autre leçon").pressed.connect(func() -> void: ouvrir())
	_panneau = PanelContainer.new()
	_panneau.add_theme_stylebox_override("panel", CarteSpot.cadre())
	_panneau.set_anchors_and_offsets_preset(PRESET_CENTER)
	_panneau.grow_horizontal = GROW_DIRECTION_BOTH
	_panneau.grow_vertical = GROW_DIRECTION_BOTH
	add_child(_panneau)
	var liste := VBoxContainer.new()
	liste.add_theme_constant_override("separation", 2)
	_panneau.add_child(liste)
	var haut := Label.new()
	haut.text = "Que veux-tu apprendre ?"
	haut.add_theme_font_size_override("font_size", 12)
	haut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	liste.add_child(haut)
	for quoi: String in Moniteur.LECONS:
		var rang := HBoxContainer.new()
		rang.add_theme_constant_override("separation", 8)
		liste.add_child(rang)
		var b := _bouton(rang, Moniteur.nom(quoi))
		b.custom_minimum_size = Vector2(92, 18)
		b.pressed.connect(func() -> void:
			lecon = quoi
			_lancer(DEMO))
		var l := Label.new()
		l.custom_minimum_size.x = 236
		rang.add_child(l)
		_lignes[quoi] = l
	var note := Label.new()
	note.text = "Ici la vague déroule vers la gauche de l'écran : l'avant est à gauche. Dans l'autre sens, l'avant est à droite."
	note.add_theme_color_override("font_color", Color("d9b8a8"))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	liste.add_child(note)
	var fin := _bouton(liste, "Retour au jeu")
	fin.size_flags_horizontal = SIZE_SHRINK_CENTER
	fin.pressed.connect(func() -> void:
		vue.surfeur.peut_pomper = true
		quitter.emit())

func _texte(y: float, corps: int) -> Label:
	var l := Label.new()
	l.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	l.offset_top = y
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", corps)
	l.add_theme_color_override("font_outline_color", Color("251b38"))
	l.add_theme_constant_override("outline_size", 5)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func _bouton(parent: Node, texte: String) -> Button:
	var b := Button.new()
	b.text = texte
	parent.add_child(b)
	return b

func ouvrir(directe := "") -> void:
	visible = true
	etat = LISTE
	for quoi: String in _lignes:
		var n: int = reussites.get(quoi, 0)
		_lignes[quoi].text = Moniteur.RESUMES[quoi] + ("" if n == 0 else "  (réussi %d fois)" % n)
	_vague()
	_nommer()
	if directe != "":
		lecon = directe
		_lancer(DEMO)

func _nommer() -> void:
	var dehors := etat != LISTE
	_panneau.visible = not dehors
	_boutons.visible = dehors
	_titre.visible = dehors
	_geste.visible = dehors
	_pave.visible = etat == DEMO or etat == ESSAI
	pouce.visible = etat == ESSAI
	_b_ralenti.visible = etat == ESSAI or (etat == BILAN and not _demo)
	_b_ralenti.text = "Ralenti : oui" if ralenti else "Ralenti : non"
	_b_essai.text = "À toi" if etat == DEMO or (_demo and etat == BILAN) else "Revoir"

## Une vague régulière, toujours la même.
func _vague() -> void:
	var o: Dictionary = fe.vague.merged(fe.vagues.get(lecon, {}), true)
	var table := PackedFloat32Array()
	for i in SpotSim.N_TABLE:
		var z: float = absf(i + SpotSim.Z0)
		var lent: float = minf(z, o.get("puis_m", INF))      # au-delà, la cassure accélère
		table.append_array([lent / o.deroule + (z - lent) / o.get("puis", 1.0), 1.0, o.creux, 1.0])
	vue.forme.temps = 0.0
	vue.forme.z_monde = 0.0
	vue.regler({"H": o.hauteur, "c": o.c, "longueur": o.deroule * o.duree, "duree": o.duree, "table": table})
	vue.regler_vent(Vector2(-2.0, 0.0))

## Le moniteur prend la vague et amène le surfeur en place, hors caméra ; la leçon commence là.
func _lancer(e: int) -> void:
	etat = e
	_demo = e == DEMO
	_t = 0.0
	_duree = 0.0
	_vague()
	var s := vue.surfeur
	s.peut_pomper = false
	moniteur = Moniteur.new(lecon)
	for k in 1200:
		moniteur.piloter(s)
		if k % 2 == 0:
			vue.avancer(1.0 / 60.0)
		else:
			s.avancer(1.0 / 60.0)
		if s.t_ride > 1.6 and vue.forme.a < fe.depart_age and s.p.y < 0.6 * vue.forme._h and s.vol <= 0.0 and s.flotte <= 0.0:
			break
	_oublier()
	s.peut_pomper = lecon == "pompe"      # un seul geste à la fois
	moniteur = Moniteur.new(lecon)
	_vise = s.commande
	_titre.text = "%s : %s" % [Moniteur.nom(lecon), "regarde" if _demo else "à toi"]
	_geste.text = Moniteur.GESTES[moniteur.phase]
	_nommer()

func _oublier() -> void:
	vue.surfeur.figures.recommencer()
	vue.surfeur.figures._t = vue.surfeur.figures.f.debut_s

func avancer(delta: float) -> void:
	_t += delta
	var s := vue.surfeur
	match etat:
		LISTE:
			if s.etat == Surfeur.RAME or s.etat == Surfeur.DEBOUT:      # derrière la liste, le moniteur surfe
				if moniteur == null:
					moniteur = Moniteur.new("haut")
				moniteur.piloter(s)
			vue.avancer(delta)
			return
		DEMO, ESSAI:
			var essai := etat == ESSAI
			if essai and not pouce.pose() and _duree == 0.0:
				_geste.text = "Pose ton pouce n'importe où, et suis le rond jaune"
				_t = 0.0
				vue.avancer(0.0)
				return
			var vite: float = fe.vitesse_cle if moniteur.phase in ["renverse", "reprise", "tape", "replonge", "tourne"] else fe.vitesse
			var dt := delta * (vite if ralenti or not essai else 1.0)
			var voulu := moniteur.suivre(s, dt)
			_vise = _vise.lerp(voulu, 1.0 - exp(-14.0 * delta))
			if essai:
				s.commande = Vector2(-pouce.vecteur.x, pouce.vecteur.y)
				moniteur.observer(s, dt)
			else:
				s.commande = voulu
			vue.avancer(dt)
			_duree += dt
			_geste.text = Moniteur.GESTES[moniteur.phase]
			_pave.queue_redraw()
			if moniteur.essais == 0 and moniteur.phase in ["file", "descend"]:      # élan pris avant la leçon
				_oublier()
			var x := moniteur.reussie(s)
			if not x.is_empty() or s.etat != Surfeur.DEBOUT or _duree > fe.duree_max:
				_conclure(x)
		BILAN:
			vue.avancer(delta * 0.25)
			if _t > fe.bilan_s:
				_lancer(DEMO if _demo else ESSAI)

func _conclure(x: Dictionary) -> void:
	if x.is_empty():
		_titre.text = Moniteur.nom(lecon)
		_geste.text = "" if _demo else moniteur.diagnostic(vue.surfeur)
	elif _demo:
		_titre.text = "Voilà : %s" % Moniteur.nom(lecon).to_lower()
		_geste.text = "Touche « À toi » pour essayer"
	else:
		reussites[lecon] = reussites.get(lecon, 0) + 1
		_titre.text = "Réussi !"
		_geste.text = "Tu gagnes de la vitesse" if lecon == "pompe" else "Qualité : %d sur 10" % roundi(x.qualite * 10.0)
	etat = BILAN
	_t = 0.0
	_nommer()

## Le pouce à imiter (rond jaune) et, pendant l'essai, celui du joueur (rond blanc).
func _dessiner() -> void:
	var r: float = fe.pave_rayon
	var o := Vector2(r + 16.0, -r - 16.0)
	_pave.draw_circle(o, r + 6.0, Color(0.10, 0.07, 0.17, 0.55))
	_pave.draw_arc(o, r, 0.0, TAU, 48, Color(1, 0.95, 0.85, 0.7), 1.0)
	_pave.draw_line(o - Vector2(r, 0), o + Vector2(r, 0), Color(1, 0.95, 0.85, 0.15), 1.0)
	_pave.draw_line(o - Vector2(0, r), o + Vector2(0, r), Color(1, 0.95, 0.85, 0.15), 1.0)
	var but := o + Vector2(-_vise.x, -_vise.y).limit_length(1.0) * r
	_pave.draw_line(o, but, Color("ffd94a"), 2.0)
	_pave.draw_circle(but, 8.0, Color("ffd94a"))
	if etat == ESSAI:
		_pave.draw_circle(o + Vector2(pouce.vecteur.x, -pouce.vecteur.y) * r, 5.0, Color.WHITE)
