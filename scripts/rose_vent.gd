## Flèche de vent posée sur la carte : on la tourne et on l'allonge au pouce. Elle pointe où va le vent.
## Haut de la carte = large ; gauche = sens d'une droite, comme sur la carte.
class_name RoseVent
extends Control

signal change
signal bouge                  # à chaque mouvement du pouce

const CENTRE := Vector2(110, 40)
const RAYON := 32.0

var vent: VentSim
var force := 0.0
var direction := 0.0
var _tenu := false

func regler(v: VentSim) -> void:
	vent = v
	force = v.force
	direction = v.direction
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed and e.position.distance_to(CENTRE) < RAYON + 8.0:
			_tenu = true
		elif not e.pressed and _tenu:
			_tenu = false
			change.emit()
			return
	if _tenu and (e is InputEventMouseMotion or e is InputEventMouseButton):
		var d: Vector2 = e.position - CENTRE
		var part := minf(d.length() / RAYON, 1.0)
		force = 0.0 if part < 0.15 else part * vent.fv.vent_max
		direction = rad_to_deg(atan2(-d.x, d.y))
		queue_redraw()
		bouge.emit()

func _draw() -> void:
	if vent == null:
		return
	draw_circle(CENTRE, RAYON, Color(0.08, 0.06, 0.14, 0.45))
	draw_arc(CENTRE, RAYON, 0.0, TAU, 40, Color("fff1d6", 0.7), 1.0)
	var sens := Vector2(-sin(deg_to_rad(direction)), cos(deg_to_rad(direction)))
	if force > 0.0:
		var bout: Vector2 = CENTRE + sens * maxf(force / vent.fv.vent_max * RAYON, 7.0)
		draw_line(CENTRE, bout, Color.WHITE, 2.0)
		draw_colored_polygon([bout + sens * 3.0, bout - sens * 4.0 + sens.orthogonal() * 4.0, bout - sens * 4.0 - sens.orthogonal() * 4.0], Color.WHITE)
	draw_circle(CENTRE, 2.0, Color("ff8c3a"))
