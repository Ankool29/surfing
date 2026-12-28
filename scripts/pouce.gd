## Commande à un pouce : on le pose n'importe où et on le glisse. Un repère discret suit le geste.
## `vecteur` : écran, y vers le haut, longueur ≤ 1. Signal `appui` à chaque pose du doigt.
class_name Pouce
extends Control

signal appui

const RAYON := 34.0       # course du pouce, en unités d'écran (270 de haut)

var vecteur := Vector2.ZERO
var _doigt := -1
var _origine := Vector2.ZERO

func pose() -> bool:
	return _doigt >= 0

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)

func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventScreenTouch:
		if e.pressed and _doigt < 0:
			_doigt = e.index
			_origine = e.position
			appui.emit()
		elif not e.pressed and e.index == _doigt:
			_doigt = -1
			vecteur = Vector2.ZERO
		queue_redraw()
	elif e is InputEventScreenDrag and e.index == _doigt:
		var d: Vector2 = e.position - _origine
		if d.length() > RAYON:                  # l'origine suit le pouce : jamais bloqué en butée
			_origine = e.position - d.normalized() * RAYON
			d = d.normalized() * RAYON
		vecteur = Vector2(d.x, -d.y) / RAYON
		queue_redraw()

func _draw() -> void:
	if _doigt < 0:
		return
	repere(self, _origine, vecteur)

## Le repère du pouce, dessiné sur n'importe quel écran.
static func repere(ou: CanvasItem, origine: Vector2, v: Vector2) -> void:
	ou.draw_arc(origine, RAYON, 0.0, TAU, 40, Color(1, 0.95, 0.85, 0.28), 1.0)
	ou.draw_circle(origine + Vector2(v.x, -v.y) * RAYON, 7.0, Color(1, 0.95, 0.85, 0.45))
