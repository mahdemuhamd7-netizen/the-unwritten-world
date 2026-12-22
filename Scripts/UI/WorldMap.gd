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
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.03, 0.03, 0.09, 0.94))
	var safe := UIStyle.safe_margins(get_viewport())
	var frame := Rect2(Vector2(safe.x + 40, safe.y + 130), view - Vector2(safe.x + safe.z + 80, safe.y + safe.w + 220))
	draw_style_box(UIStyle.box(Color(0.05, 0.04, 0.12, 0.9), Color(UIStyle.GOLD, 0.9), 2, 12), frame)
	UIStyle.ornate_frame(self, frame)
	# world bounds in tiles
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for r in RoomData.ROOMS:   # framed on what the player knows: it grows as the world opens
		if not (GameState.visited_rooms.has(String(r["id"])) or String(r["id"]) == current_room \
				or GameState.has_region_map(String(r.get("region", "city")))):
			continue
		var p := Vector2(float(r["world_pos"][0]), float(r["world_pos"][1]))
		var s := Vector2(float(r["size"][0]), float(r["size"][1]))
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x + s.x), maxf(hi.y, p.y + s.y))
	var margin := Vector2(maxf(140.0, safe.x + 100.0), 230)
	var scale_f := minf(14.0, minf((view.x - margin.x * 2.0) / (hi.x - lo.x), (view.y - margin.y * 2.0) / (hi.y - lo.y)))   # no closer than 14 px a tile
	var origin := (view - (hi - lo) * scale_f) * 0.5 - lo * scale_f
	var font := ThemeDB.fallback_font
	font = get_theme_default_font()
	var cart := Rect2(view.x * 0.5 - 260, safe.y + 40, 520, 72)
	draw_style_box(UIStyle.box(Color(0.05, 0.04, 0.12), UIStyle.GOLD, 2, 30), cart)
	UIStyle.bead(self, Vector2(cart.position.x - 14, cart.get_center().y), 10.0)
	UIStyle.bead(self, Vector2(cart.end.x + 14, cart.get_center().y), 10.0)
	draw_string(font, Vector2(cart.position.x, cart.position.y + 50), Lang.t("map_title"), HORIZONTAL_ALIGNMENT_CENTER, cart.size.x, 40, UIStyle.PALE)
	draw_string(font, Vector2(cart.position.x, frame.position.y + 52), Lang.t("completion") % int(floor(GameState.completion_percent())),
		HORIZONTAL_ALIGNMENT_CENTER, cart.size.x, 26, UIStyle.MUTED)
	for r in RoomData.ROOMS:
		var rid := String(r["id"])
		var visited := GameState.visited_rooms.has(rid) or rid == current_room
		var charted := GameState.has_region_map(String(r.get("region", "city")))
		if not visited and not charted:
			continue
		var p := Vector2(float(r["world_pos"][0]), float(r["world_pos"][1]))
		var s := Vector2(float(r["size"][0]), float(r["size"][1]))
		var rect := Rect2(origin + p * scale_f, s * scale_f)
		var here := rid == current_room
		var fill := Color(0.3, 0.31, 0.43) if not here else Color(0.36, 0.4, 0.6)
		if not visited:   # on the bought map but never walked: drawn faint, like ink not yet dry
			fill = Color(0.17, 0.17, 0.26)
		draw_rect(rect.grow(3.0), Color(0.02, 0.02, 0.06))
		draw_rect(rect, fill)
		draw_rect(rect, Color(UIStyle.GOLD, 0.55), false, 2.0)
		# solids drawn as ink so the map shows the real shape of each room
		for so in r["solids"]:
			var sr := Rect2(origin + (p + Vector2(float(so[0]), float(so[1]))) * scale_f, Vector2(float(so[2]), float(so[3])) * scale_f)
			draw_rect(sr, Color(0.12, 0.11, 0.2))
		if GameState.is_room_completed(rid):
			draw_circle(rect.position + Vector2(rect.size.x - 14, 14), 7.0, Color(0.85, 0.65, 0.2))
		if here:
			var a := 0.5 + 0.5 * sin(_t * 4.0)
			draw_rect(rect.grow(6.0), Color(1.0, 0.8, 0.35, 0.4 + 0.4 * a), false, 4.0)
			var pp := rect.position + player_pos / WorldPhysics.TILE * scale_f
			draw_circle(pp, 20.0 + 4.0 * a, Color(0.35, 0.6, 1.0, 0.25))
			UIStyle.diamond(self, pp, 13.0, Color(0.45, 0.7, 1.0), Color(0.9, 0.95, 1.0), 2.0)
	for reg in GameState.maps:   # each charted region's name over its rooms
		var c := Vector2.ZERO
		var n := 0
		for r in RoomData.ROOMS:
			if String(r.get("region", "city")) == String(reg):
				c += Vector2(float(r["world_pos"][0]) + float(r["size"][0]) * 0.5, float(r["world_pos"][1]))
				n += 1
		if n > 0:
			var at := origin + c / n * scale_f
			draw_string_outline(font, at + Vector2(-300, -14), Lang.region(String(reg)), HORIZONTAL_ALIGNMENT_CENTER, 600, 30, 8, Color(0.02, 0.02, 0.06))
			draw_string(font, at + Vector2(-300, -14), Lang.region(String(reg)), HORIZONTAL_ALIGNMENT_CENTER, 600, 30, UIStyle.GOLD)
	draw_string(font, Vector2(0, view.y - safe.w - 40), Lang.t("map_close"), HORIZONTAL_ALIGNMENT_CENTER, view.x, 28, UIStyle.MUTED)
