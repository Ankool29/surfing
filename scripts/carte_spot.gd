## Panneau du spot : carte vue de dessus (large en haut, plage en bas), houle et choix du fond.
class_name CarteSpot
extends PanelContainer

signal nouveau(famille: int)
signal sens_change
signal tempete_changee(cle: String, valeur: float)
signal vent_change(force: float, direction: float)
signal hasard

const FONDS := ["f6dba4", "b9d9a8", "79bfa0", "469a90", "2b7480", "1f5570", "173c5c", "102847", "0c1a35"]
const FACILE := ["e8413c", "ff8c3a", "ffd94a", "8fe06a"]     # de « ferme » à « lent »
const TRAMES := [0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375, 0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125]

var carte: TextureRect
var colonne: VBoxContainer
var texte: Label
var bouton_sens: Button
var familles: Array[Button] = []
var curseurs := {}
var rose: RoseVent
var texte_houle: Label
var texte_vent: Label
var _famille := 0

func _init(noms: Array) -> void:
	add_theme_stylebox_override("panel", cadre())
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 5)
	add_child(ligne)
	carte = TextureRect.new()
	carte.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	carte.stretch_mode = TextureRect.STRETCH_KEEP
	var gauche := VBoxContainer.new()
	gauche.add_theme_constant_override("separation", 3)
	ligne.add_child(gauche)
	gauche.add_child(carte)
	rose = RoseVent.new()
	rose.set_anchors_preset(PRESET_FULL_RECT)
	rose.change.connect(func() -> void: vent_change.emit(rose.force, rose.direction))
	carte.add_child(rose)
	texte_vent = Label.new()
	gauche.add_child(texte_vent)
	rose.bouge.connect(_ecrire_vent)
	for paire in [[0, 1], [2, 3]]:
		var rangee := HBoxContainer.new()
		rangee.add_theme_constant_override("separation", 4)
		gauche.add_child(rangee)
		for i: int in paire:
			var pastille := ColorRect.new()
			pastille.color = Color(FACILE[i])
			pastille.custom_minimum_size = Vector2(6, 6)
			pastille.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			rangee.add_child(pastille)
			var nom := Label.new()
			nom.text = ["la vague ferme", "très rapide", "déroule bien", "lente"][i]
			nom.custom_minimum_size.x = 60
			rangee.add_child(nom)
	colonne = VBoxContainer.new()
	colonne.custom_minimum_size.x = 128
	colonne.add_theme_constant_override("separation", 2)
	ligne.add_child(colonne)
	var choix := HBoxContainer.new()
	choix.add_theme_constant_override("separation", 2)
	colonne.add_child(choix)
	for i in noms.size():
		var b := Button.new()
		b.text = noms[i]
		b.toggle_mode = true
		b.pressed.connect(func() -> void: nouveau.emit(i))
		choix.add_child(b)
		familles.append(b)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 2)
	colonne.add_child(actions)
	var b_nouveau := Button.new()
	b_nouveau.text = "Nouveau spot"
	b_nouveau.pressed.connect(func() -> void: nouveau.emit(_famille))
	actions.add_child(b_nouveau)
	bouton_sens = Button.new()
	bouton_sens.pressed.connect(func() -> void: sens_change.emit())
	actions.add_child(bouton_sens)
	var b_hasard := Button.new()
	b_hasard.text = "Météo au hasard"
	b_hasard.pressed.connect(func() -> void: hasard.emit())
	colonne.add_child(b_hasard)
	texte = Label.new()
	texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texte.custom_minimum_size = Vector2(150, 24)
	colonne.add_child(texte)
	texte_houle = Label.new()
	colonne.add_child(texte_houle)

func curseur(cle: String, mini: float, maxi: float, pas: float, valeur: float, ecrire_en: Callable) -> void:
	var lab := Label.new()
	colonne.add_child(lab)
	var s := HSlider.new()
	s.min_value = mini
	s.max_value = maxi
	s.step = pas
	s.value = valeur
	s.custom_minimum_size = Vector2(128, 12)
	colonne.add_child(s)
	var ecrire := func(v: float) -> void:
		lab.text = ecrire_en.call(v)
	ecrire.call(valeur)
	s.value_changed.connect(ecrire)
	s.drag_ended.connect(func(change: bool) -> void:
		if change:
			tempete_changee.emit(cle, s.value))
	curseurs[cle] = s

## Recherche en cours : la carte garde l'ancien spot jusqu'au nouveau.
func chercher(famille: int) -> void:
	for i in familles.size():
		familles[i].set_pressed_no_signal(i == famille)
	texte.text = "Recherche…"

func _ecrire_vent() -> void:
	texte_vent.text = VentSim.nom(rose.force, rose.direction) + " (tourne la flèche)"

func montrer(spot: SpotSim, ride: Dictionary) -> void:
	rose.regler(spot.vent)
	_ecrire_vent()
	texte_houle.text = ("Houle : %.1f m, %d s" % [spot.sim.H0, roundi(spot.sim.T)]).replace(".", ",")
	_famille = spot.famille
	for i in familles.size():
		familles[i].set_pressed_no_signal(i == _famille)
	bouton_sens.visible = spot.rides.size() > 1
	bouton_sens.text = "Partir à gauche" if ride.sens > 0 else "Partir à droite"
	if ride.has("secours"):
		texte.text = "Rien à surfer ici avec cette météo : la vague ferme ou ne casse pas."
	else:
		texte.text = ("%s de %.1f m, environ %d s\nDéroulement %d°, %s" % ["Droite" if ride.sens > 0 else "Gauche", ride.H, roundi(ride.duree), roundi(ride.angle),
			"creuse" if ride.creux > 0.7 else ("un peu creuse" if ride.creux > 0.3 else "douce")]).replace(".", ",")
	carte.texture = ImageTexture.create_from_image(_dessiner(spot, ride))

## Un pixel = 4 m. Le large est en haut ; une droite part vers la gauche, comme à l'écran.
func _dessiner(spot: SpotSim, ride: Dictionary) -> Image:
	var lx := spot.nz
	var ly := spot.nx / 2
	var img := Image.create(lx, ly, false, Image.FORMAT_RGB8)
	var tons: Array[Color] = []
	for f in FONDS:
		tons.append(Color(f))
	for y in ly:
		for px in lx:
			var j := lx - 1 - px
			var ij := 2 * y * lx + j
			var q := clampf(sqrt(spot.h[ij] / 12.0) * tons.size() - 0.6, 0.0, tons.size() - 1.0)
			var ton := mini(int(q + TRAMES[(y % 4) * 4 + px % 4] * 0.7), tons.size() - 1)
			var c := tons[ton]
			var casse := spot.x_casse[j]
			if casse >= 0.0 and 2.0 * y * spot.dx > casse:
				# Mousse derrière la cassure, de plus en plus trouée vers la plage.
				var loin := (2.0 * y * spot.dx - casse) / 90.0
				if TRAMES[((y + px / 3) % 4) * 4 + (px * 3) % 4] > 0.45 + loin * 0.5:
					c = c.lerp(Color("fff1d6"), 0.75)
			elif y > 0 and floorf(spot.phase[ij] / TAU) != floorf(spot.phase[ij - 2 * lx] / TAU):
				c = c.lerp(Color("fff1d6"), 0.45)
			img.set_pixel(px, y, c)
	# Ligne de cassure, colorée selon la vitesse de déroulement.
	for bord in [true, false]:
		for j in lx:
			if spot.x_casse[j] < 0.0:
				continue
			var k := j if spot._suit(j, j + 1) else j - 1
			var angle := absf(spot.angle_en(k)) if spot._suit(k, k + 1) else 0.0
			var ton := Color(FACILE[0 if angle < 32.0 else (1 if angle < 39.0 else (2 if angle < 50.0 else 3))])
			var y := int(spot.x_casse[j] / (2.0 * spot.dx))
			for a in ([-2, 1] if bord else [-1, 0]):
				_point(img, lx - 1 - j, y + a, Color("251b38") if bord else ton)
	if not ride.has("secours"):
		_repere(img, spot, ride)
	return img

## Le départ (point blanc cerclé) et une flèche dans le sens du ride.
func _repere(img: Image, spot: SpotSim, ride: Dictionary) -> void:
	var px: int = spot.nz - 1 - int(ride.debut)
	var y := int(spot.x_casse[ride.debut] / (2.0 * spot.dx)) - 7
	for a in range(-2, 3):
		for b in range(-2, 3):
			if a * a + b * b < 7:
				_point(img, px + a, y + b, Color("251b38") if a * a + b * b > 2 else Color.WHITE)
	var s := -int(ride.sens)
	for i in range(4, 13):
		_point(img, px + s * i, y, Color.WHITE)
	for i in range(1, 4):
		_point(img, px + s * (12 - i), y - i, Color.WHITE)
		_point(img, px + s * (12 - i), y + i, Color.WHITE)

func _point(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)

static func cadre() -> StyleBoxFlat:
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(0.08, 0.06, 0.14, 0.88)
	fond.set_corner_radius_all(3)
	fond.set_content_margin_all(4)
	return fond

## Petite icône de carte (16 × 14 pixels).
static func icone() -> Texture2D:
	var dessin := [
		"................", ".aaaa.bbbbb.aaa.", ".aaaa.bbbbb.aaa.", ".aaaa.bbrbb.aaa.", ".avaa.brrrb.aaa.", ".aavaabrwrb.vaa.", ".aaav.brrrb.ava.",
		".aaaavbbrbb.aav.", ".aaaa.vbrbbvaaa.", ".aaaa.bvvvv.aaa.", ".aaaa.bbbbb.aaa.", ".aaaa.bbbbb.aaa.", ".aaaa.bbbbb.aaa.", "................"]
	var tons := {"a": Color("f6dba4"), "b": Color("e2bf86"), "r": Color("e8413c"), "w": Color.WHITE, "v": Color("2b7480")}
	var img := Image.create(16, 14, false, Image.FORMAT_RGBA8)
	for y in dessin.size():
		for x in 16:
			if tons.has(dessin[y][x]):
				img.set_pixel(x, y, tons[dessin[y][x]])
	return ImageTexture.create_from_image(img)
