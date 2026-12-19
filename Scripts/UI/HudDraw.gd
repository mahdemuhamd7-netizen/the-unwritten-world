class_name HudDraw
extends Control
## Draws the HUD gauges. Kept in the top-left corner and the top edge.

var hud: HUD


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The status plate (top-left, inside the safe area): an emblem of the hero's eye, a row of
## health drops, a row of ink drops in the current relation's colour, and the reading meter.
## The boss bar runs along the top centre. Indigo glass, gold trim, like the rest of the interface.
func _draw() -> void:
	var o := Vector2(hud.safe.x, hud.safe.y)
	var masks := int(ceil(hud.health_max / 2.0))
	var w := maxf(330.0, 150.0 + masks * 58.0)
	var plate := Rect2(o, Vector2(w, 176))
	draw_style_box(UIStyle.box(Color(UIStyle.INDIGO, 0.72), Color(UIStyle.GOLD, 0.85), 2, 28), plate)
	# emblem: the hero's dark head with its single glowing eye, ringed in gold
	var ec := o + Vector2(74, 88)
	draw_circle(ec, 56.0, Color(0.05, 0.05, 0.13))
	draw_arc(ec, 56.0, 0.0, TAU, 48, UIStyle.GOLD, 4.0)
	draw_arc(ec, 46.0, PI * 0.9, PI * 1.7, 20, Color(UIStyle.GOLD, 0.45), 2.0)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 400.0)
	draw_circle(ec + Vector2(8, -4), 20.0 + pulse * 3.0, Color(1.0, 0.95, 0.8, 0.18))
	draw_circle(ec + Vector2(8, -4), 14.0, Color(1.0, 0.97, 0.9))
	# health: ink drops, each holds two halves
	for i in range(masks):
		var c := o + Vector2(160 + i * 56, 58)
		var halves := clampi(hud.health - i * 2, 0, 2)
		_drop(c, 22.0, halves, Color(0.95, 0.93, 1.0), UIStyle.GOLD)
	# ink: smaller drops in the colour of the chosen relation
	var col: Color = WorldPhysics.KIND_COLORS[SeamManager.current_kind] if not SeamManager.allowed_kinds.is_empty() else Color(0.45, 0.45, 0.55)
	for i in range(hud.ink_max):
		var c := o + Vector2(160 + i * 40, 116)
		_drop(c, 15.0, 2 if i >= hud.ink_used else 0, col.lightened(0.15), Color(col, 0.9))
	# reading meter: a thin gold quill line
	var bar := Rect2(o + Vector2(148, 146), Vector2(w - 172, 10))
	draw_rect(bar, Color(0.02, 0.02, 0.08, 0.8))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * hud.read_ratio, bar.size.y)), UIStyle.GOLD if hud.reading else Color(UIStyle.GOLD_DIM, 0.8))
	draw_rect(bar, Color(UIStyle.GOLD, 0.6), false, 1.5)
	# boss bar along the top centre
	if hud.boss_ratio >= 0.0:
		var bw := size.x * 0.46
		var r := Rect2((size.x - bw) * 0.5, o.y + 70, bw, 20)
		draw_style_box(UIStyle.box(Color(0.03, 0.02, 0.08, 0.85), UIStyle.GOLD, 2, 10), r.grow(6))
		draw_rect(Rect2(r.position, Vector2(bw * hud.boss_ratio, r.size.y)), Color(0.62, 0.12, 0.16))
		draw_rect(Rect2(r.position, Vector2(bw * hud.boss_ratio, r.size.y * 0.35)), Color(0.9, 0.35, 0.3, 0.6))
		for t in [0.6, 0.25]:   # phase marks
			draw_line(Vector2(r.position.x + bw * t, r.position.y - 6), Vector2(r.position.x + bw * t, r.end.y + 6), UIStyle.GOLD, 3.0)
		draw_string(get_theme_default_font(), Vector2(r.position.x, r.position.y - 14), hud.boss_name, HORIZONTAL_ALIGNMENT_CENTER, bw, 30, UIStyle.GOLD)
	if hud.reading:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.95, 0.85, 0.5, 0.07))


## A drop shape: full (2), half (1) or empty (0), with a rim and a small shine.
func _drop(c: Vector2, r: float, halves: int, fill: Color, rim: Color) -> void:
	# round body plus a point on top; points run clockwise from the tip, no repeats
	var pts := PackedVector2Array([c + Vector2(0, -r * 1.6)])
	for k in range(1, 20):
		var a := -PI / 2.0 + 0.55 + k * (TAU - 1.1) / 20.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, Color(0.03, 0.03, 0.1, 0.9))
	if halves == 2:
		draw_colored_polygon(pts, fill)
	elif halves == 1:   # the left half: tip, down the left side, back up the middle
		var half := PackedVector2Array([c + Vector2(0, -r * 1.6), c + Vector2(0, r)])
		for k in range(11, 20):
			var a := -PI / 2.0 + 0.55 + k * (TAU - 1.1) / 20.0
			half.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(half, fill)
	var ring := pts.duplicate()
	ring.append(pts[0])
	draw_polyline(ring, rim, 2.5, true)
	if halves > 0:
		draw_circle(c + Vector2(-r * 0.35, -r * 0.2), r * 0.22, Color(1, 1, 1, 0.55))
