class_name LinkLayer
extends Node2D
## Draws every relation as an ink thread, plus the thread being dragged while writing.

var _t := 0.0


func _ready() -> void:
	z_index = 61


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	for l in SeamManager.graph.links:
		var col: Color = WorldPhysics.KIND_COLORS[l.kind]
		var a := l.a.midpoint()
		var b := l.b.midpoint()
		if not l.is_active():
			col.a = 0.35 + 0.5 * absf(sin(_t * 10.0))
		elif l.owner_tag == "boss":
			col = col.darkened(0.35)
		_thread(a, b, col, l.kind, l.owner_tag == "boss")
	if SeamManager.reading and SeamManager.preview_from != null:
		var col2: Color = WorldPhysics.KIND_COLORS[SeamManager.current_kind]
		col2.a = 0.8
		_thread(SeamManager.preview_from.midpoint(), SeamManager.preview_to, col2, SeamManager.current_kind, false)
		draw_circle(SeamManager.preview_to, 14.0, col2)


func _thread(a: Vector2, b: Vector2, col: Color, kind: int, boss: bool) -> void:
	var mid := (a + b) * 0.5 + Vector2(0, -60.0 - a.distance_to(b) * 0.08)
	var pts := PackedVector2Array()
	for i in range(21):
		var t := i / 20.0
		pts.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
	var width := 3.0 if boss else 5.0
	if kind == SurfaceResolver.Kind.INVERSION:
		for i in range(0, pts.size() - 1, 2):
			draw_line(pts[i], pts[i + 1], col, width)
	elif kind >= SurfaceResolver.Kind.REBOUND:   # the exit-kinds: a solid thread with beads in their colour
		draw_polyline(pts, col, width * 0.8)
		for i in range(2, pts.size() - 1, 4):
			UIStyle.bead(self, pts[i], 5.0, col.lightened(0.3))
	elif kind == SurfaceResolver.Kind.RECURRENCE:
		draw_polyline(pts, col, width * 0.6)
		for i in range(0, pts.size(), 3):
			draw_arc(pts[i], 7.0, 0.0, TAU, 10, col, 2.5)
	else:
		draw_polyline(pts, col, width)
