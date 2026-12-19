class_name LinkGuide
extends Node2D
## A wordless teacher for the first rooms with seams. While no link is written in the room:
##  - near the seams, the eye button pulses (TouchControls reads MobileInputManager.guide_read);
##  - while reading, a ghost fingertip draws a dotted arc from one seam to the other, again and
##    again, until the player draws a link himself.
## The rooms opt in with "guide": [seam_id, seam_id] in their data (tools/make_rooms.py).

var room: Room
var pair: Array = []
var _from: SeamNode2D
var _to: SeamNode2D


func _ready() -> void:
	z_index = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_from = room.seams_by_id.get(String(pair[0]))
	_to = room.seams_by_id.get(String(pair[1]))


func _exit_tree() -> void:
	MobileInputManager.guide_read = false


func _process(_delta: float) -> void:
	if _from == null or _to == null:
		return
	var linked := SeamManager.graph.link_for(_from) != null or SeamManager.graph.link_for(_to) != null
	var hero := get_tree().get_first_node_in_group("player") as Node2D
	var near := hero != null and hero.global_position.distance_to(_from.global_position + _from.midpoint()) < 7.0 * WorldPhysics.TILE
	MobileInputManager.guide_read = near and not linked and not SeamManager.reading
	visible = SeamManager.reading and not linked and SeamManager.preview_from == null
	queue_redraw()


func _draw() -> void:
	if not visible or _from == null or _to == null:
		return
	var a := to_local(_from.global_position + _from.midpoint())
	var b := to_local(_to.global_position + _to.midpoint())
	var lift := Vector2(0, -minf(220.0, a.distance_to(b) * 0.35))
	var k := fmod(Time.get_ticks_msec() / 1000.0, 1.8) / 1.4   # real time: the world is slowed while reading
	k = clampf(k, 0.0, 1.0)
	# dotted path
	for i in range(24):
		var t := i / 23.0
		if t > k:
			break
		var p := _arc(a, b, lift, t)
		draw_circle(p, 5.0, Color(1.0, 0.9, 0.55, 0.75))
	# the fingertip: a soft pale disc with a gold ring, pressing at the start, lifting at the end
	var f := _arc(a, b, lift, k)
	var press := 1.0 if k > 0.05 and k < 0.95 else 0.6
	draw_circle(f, 26.0 * press, Color(1, 1, 1, 0.25))
	draw_circle(f, 16.0 * press, Color(1.0, 0.97, 0.9, 0.85))
	draw_arc(f, 26.0 * press, 0.0, TAU, 24, Color(0.96, 0.77, 0.34, 0.9), 3.0, true)
	# rings on both seams
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)
	draw_arc(a, 34.0 + 6.0 * pulse, 0.0, TAU, 28, Color(0.96, 0.77, 0.34, 0.8), 3.0, true)
	draw_arc(b, 34.0 + 6.0 * pulse, 0.0, TAU, 28, Color(0.96, 0.77, 0.34, 0.8), 3.0, true)


func _arc(a: Vector2, b: Vector2, lift: Vector2, t: float) -> Vector2:
	return a.lerp(b, t) + lift * sin(t * PI)
