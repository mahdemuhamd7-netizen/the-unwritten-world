class_name HudDraw
extends Control
## Draws the HUD gauges. Kept in the top-left corner and the top edge.

var hud: HUD


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var ink := Color(0.12, 0.09, 0.08)
	# health: masks, each split into two halves
	var masks := int(ceil(hud.health_max / 2.0))
	var t_full := ArtLibrary.texture("UI/mask_full.png")
	var t_half := ArtLibrary.texture("UI/mask_half.png")
	var t_empty := ArtLibrary.texture("UI/mask_empty.png")
	if t_full != null and t_half != null and t_empty != null:
		for i in range(masks):
			var halves := clampi(hud.health - i * 2, 0, 2)
			var tex := t_full if halves == 2 else (t_half if halves == 1 else t_empty)
			draw_texture_rect(tex, Rect2(Vector2(26 + i * 62, 28), Vector2(60, 60)), false)
		_draw_ink_and_rest(ink)
		return
	for i in range(masks):
		var c := Vector2(54 + i * 62, 60)
		var halves := clampi(hud.health - i * 2, 0, 2)
		draw_circle(c, 24.0, Color(0.95, 0.92, 0.85))
		if halves >= 1:
			draw_circle(c, 20.0, Color(0.15, 0.13, 0.22))
		if halves == 1:
			draw_rect(Rect2(c + Vector2(0, -21), Vector2(21, 42)), Color(0.95, 0.92, 0.85))
		draw_arc(c, 24.0, 0.0, TAU, 24, ink, 3.0)
	_draw_ink_and_rest(ink)


func _draw_ink_and_rest(ink: Color) -> void:
	# ink drops
	var col: Color = WorldPhysics.KIND_COLORS[SeamManager.current_kind] if not SeamManager.allowed_kinds.is_empty() else Color(0.3, 0.3, 0.3)
	var d_full := ArtLibrary.texture("UI/ink_full.png")
	var d_empty := ArtLibrary.texture("UI/ink_empty.png")
	for i in range(hud.ink_max):
		var p := Vector2(60 + i * 46, 170)
		var full := i >= hud.ink_used
		if d_full != null and d_empty != null:
			draw_texture_rect(d_full if full else d_empty, Rect2(p - Vector2(22, 24), Vector2(44, 44)), false, col if full else Color(1, 1, 1))
			continue
		var pts := PackedVector2Array([p + Vector2(0, -22), p + Vector2(14, 4), p + Vector2(0, 18), p + Vector2(-14, 4)])
		draw_colored_polygon(pts, col if full else Color(0.85, 0.8, 0.7))
		draw_polyline(pts + PackedVector2Array([pts[0]]), ink, 2.0)
	# reading meter
	var bar := Rect2(30, 200, 240, 14)
	draw_rect(bar, Color(0.85, 0.8, 0.7))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * hud.read_ratio, bar.size.y)), Color(0.95, 0.8, 0.35) if hud.reading else Color(0.55, 0.5, 0.4))
	draw_rect(bar, ink, false, 2.0)
	# boss bar along the top edge
	if hud.boss_ratio >= 0.0:
		var w := size.x * 0.5
		var r := Rect2((size.x - w) * 0.5, 74, w, 18)
		draw_rect(r, Color(0.2, 0.15, 0.12, 0.6))
		draw_rect(Rect2(r.position, Vector2(w * hud.boss_ratio, r.size.y)), Color(0.55, 0.1, 0.1))
		for t in [0.6, 0.25]:
			draw_line(Vector2(r.position.x + w * t, r.position.y - 4), Vector2(r.position.x + w * t, r.end.y + 4), Color(0.95, 0.9, 0.8), 3.0)
		draw_rect(r, ink, false, 2.0)
		draw_string(get_theme_default_font(), Vector2(r.position.x, r.position.y - 8), hud.boss_name, HORIZONTAL_ALIGNMENT_CENTER, w, 26, ink)
	if hud.reading:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.95, 0.85, 0.5, 0.08))
