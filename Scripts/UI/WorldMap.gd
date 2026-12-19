class_name WorldMap
extends Control
## The world map: every room on one grid (world_pos from tools/make_rooms.py). Rooms you have
## visited are drawn as parchment shapes, the room you stand in glows, unvisited rooms stay hidden.
## Tap anywhere to close.

signal closed

var current_room := ""
var player_pos := Vector2.ZERO   ## player position inside the current room, in pixels
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		closed.emit()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("map"):
		closed.emit()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	var view := size
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.03, 0.05, 0.1, 0.92))
	# world bounds in tiles
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for r in RoomData.ROOMS:
		var p := Vector2(float(r["world_pos"][0]), float(r["world_pos"][1]))
		var s := Vector2(float(r["size"][0]), float(r["size"][1]))
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x + s.x), maxf(hi.y, p.y + s.y))
	var margin := Vector2(80, 160)
	var scale_f := minf((view.x - margin.x * 2.0) / (hi.x - lo.x), (view.y - margin.y * 2.0) / (hi.y - lo.y))
	var origin := (view - (hi - lo) * scale_f) * 0.5 - lo * scale_f
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, 90), "خريطة مدينة الهوامش", HORIZONTAL_ALIGNMENT_CENTER, view.x, 48, Color(0.95, 0.88, 0.7))
	for r in RoomData.ROOMS:
		var rid := String(r["id"])
		var visited := GameState.visited_rooms.has(rid) or rid == current_room
		if not visited:
			continue
		var p := Vector2(float(r["world_pos"][0]), float(r["world_pos"][1]))
		var s := Vector2(float(r["size"][0]), float(r["size"][1]))
		var rect := Rect2(origin + p * scale_f, s * scale_f)
		var here := rid == current_room
		var fill := Color(0.93, 0.87, 0.72) if not here else Color(1.0, 0.92, 0.66)
		draw_rect(rect.grow(3.0), Color(0.07, 0.06, 0.1))
		draw_rect(rect, fill)
		# solids drawn as ink so the map shows the real shape of each room
		for so in r["solids"]:
			var sr := Rect2(origin + (p + Vector2(float(so[0]), float(so[1]))) * scale_f, Vector2(float(so[2]), float(so[3])) * scale_f)
			draw_rect(sr, Color(0.16, 0.13, 0.22))
		if GameState.is_room_completed(rid):
			draw_circle(rect.position + Vector2(rect.size.x - 14, 14), 7.0, Color(0.85, 0.65, 0.2))
		if here:
			var a := 0.5 + 0.5 * sin(_t * 4.0)
			draw_rect(rect.grow(6.0), Color(1.0, 0.8, 0.35, 0.4 + 0.4 * a), false, 4.0)
			var pp := rect.position + player_pos / WorldPhysics.TILE * scale_f
			draw_circle(pp, 9.0 + 2.0 * a, Color(0.1, 0.12, 0.3))
			draw_circle(pp, 5.0, Color(1, 1, 1))
	draw_string(font, Vector2(0, view.y - 50), "اضغط بأي مكان للإغلاق", HORIZONTAL_ALIGNMENT_CENTER, view.x, 28, Color(0.8, 0.78, 0.7))
