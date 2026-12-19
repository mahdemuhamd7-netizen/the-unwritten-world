class_name UIStyle
extends RefCounted
## The game's interface look (art direction: indigo night, gold trim, pale parchment text) and the
## screen-safety helpers every screen uses so nothing sits under a notch, a rounded corner or the
## edge of an unusually wide or tall phone.

const INDIGO := Color(0.07, 0.06, 0.17)
const INDIGO_LIGHT := Color(0.14, 0.12, 0.3)
const GOLD := Color(0.96, 0.77, 0.34)
const GOLD_DIM := Color(0.62, 0.48, 0.22)
const PALE := Color(1.0, 0.95, 0.84)
const MUTED := Color(0.74, 0.7, 0.86)

static var _theme: Theme


static func box(bg: Color, border: Color, width := 3, radius := 18, pad := Vector2(26, 14)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad.x
	sb.content_margin_right = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_bottom = pad.y
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	sb.anti_aliasing = true
	return sb


## One theme for every Control in the game (set on the window in Main).
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font_size = 30
	t.set_stylebox("normal", "Button", box(Color(0.06, 0.07, 0.2, 0.92), Color(GOLD_DIM, 0.85), 2, 10))
	t.set_stylebox("hover", "Button", box(Color(INDIGO_LIGHT, 0.95), GOLD, 2, 10))
	t.set_stylebox("pressed", "Button", box(Color(0.22, 0.17, 0.36, 0.98), GOLD, 3, 10))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), GOLD, 3, 10))
	t.set_stylebox("disabled", "Button", box(Color(INDIGO, 0.5), Color(GOLD_DIM, 0.4), 2, 10))
	t.set_color("font_color", "Button", PALE)
	t.set_color("font_hover_color", "Button", Color(1, 0.98, 0.9))
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_focus_color", "Button", PALE)
	t.set_color("font_outline_color", "Button", Color(0, 0, 0, 0.6))
	t.set_constant("outline_size", "Button", 4)
	t.set_stylebox("panel", "PanelContainer", box(Color(0.05, 0.06, 0.17, 0.96), GOLD, 2, 12, Vector2(44, 34)))
	t.set_stylebox("panel", "Panel", box(Color(INDIGO, 0.94), GOLD, 3, 26, Vector2(36, 28)))
	t.set_color("font_color", "Label", PALE)
	t.set_color("font_outline_color", "Label", Color(0.02, 0.02, 0.08, 0.9))
	t.set_constant("outline_size", "Label", 6)
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	_theme = t
	return t


## Margins (left, top, right, bottom) in viewport pixels that keep content clear of notches and
## rounded corners: the system safe area where the phone reports one, never less than a small edge.
static func safe_margins(vp: Viewport) -> Vector4:
	var view := vp.get_visible_rect().size
	var m := Vector4(24, 18, 24, 18)
	if not OS.has_feature("mobile"):
		return m
	var screen := Vector2(DisplayServer.screen_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if screen.x <= 0.0 or screen.y <= 0.0 or safe.size.x <= 0:
		return m
	var k := view / screen
	m.x = maxf(m.x, safe.position.x * k.x)
	m.y = maxf(m.y, safe.position.y * k.y)
	m.z = maxf(m.z, (screen.x - safe.end.x) * k.x)
	m.w = maxf(m.w, (screen.y - safe.end.y) * k.y)
	return m


# --- Ornaments (gold filigree, as in Docs/ArtDirection/ui_reference.png) -------------------------
# Static helpers that draw on any CanvasItem, so the HUD, the touch buttons and the menus share one
# hand of gold: diamonds, framed bars with a pointed end, and corner flourishes.

## A diamond (square on its point) with a dark fill, a gold rim and a thin inner rim.
static func diamond(ci: CanvasItem, c: Vector2, r: float, fill: Color, rim: Color, w := 3.0) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	ci.draw_colored_polygon(pts, fill)
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, rim, w, true)
	if r > 18.0:
		var k := r - w * 2.4
		var inner := PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, 0), c + Vector2(0, k), c + Vector2(-k, 0), c + Vector2(0, -k)])
		ci.draw_polyline(inner, Color(rim, rim.a * 0.45), maxf(1.0, w * 0.45), true)


## A small solid gold diamond, used as a stud or a bead on a line.
static func bead(ci: CanvasItem, c: Vector2, r: float, col := GOLD) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)


## A gauge: a bar with a slanted start and a pointed end, filled to [param ratio], split into
## [param segments] by thin dark ticks, framed in gold, and ending in a short filigree spur.
static func gauge(ci: CanvasItem, pos: Vector2, length: float, h: float, ratio: float, col: Color, segments := 0) -> void:
	var tip := h * 0.6
	var shape := func(len: float) -> PackedVector2Array:
		return PackedVector2Array([pos + Vector2(h * 0.35, 0), pos + Vector2(len - tip, 0), pos + Vector2(len, h * 0.5),
			pos + Vector2(len - tip, h), pos + Vector2(0, h)])
	ci.draw_colored_polygon(shape.call(length), Color(0.03, 0.02, 0.08, 0.88))
	var fl := clampf(ratio, 0.0, 1.0) * length
	if fl > tip + h * 0.4:
		ci.draw_colored_polygon(shape.call(fl), col)
		ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(h * 0.3, 2), pos + Vector2(fl - tip, 2),
			pos + Vector2(fl - tip * 0.6, h * 0.32), pos + Vector2(h * 0.2, h * 0.32)]), Color(1, 1, 1, 0.28))
	for i in range(1, segments):
		var x := pos.x + length * i / float(segments)
		ci.draw_line(Vector2(x, pos.y + 2), Vector2(x - h * 0.25, pos.y + h - 2), Color(0.03, 0.02, 0.08, 0.7), 2.0)
	var frame: PackedVector2Array = shape.call(length)
	frame.append(frame[0])
	ci.draw_polyline(frame, GOLD, 2.5, true)
	# the spur: a line out of the point, a bead, and a little curl
	var p := pos + Vector2(length, h * 0.5)
	ci.draw_line(p, p + Vector2(34, 0), Color(GOLD, 0.9), 2.0, true)
	bead(ci, p + Vector2(40, 0), 5.0)
	ci.draw_arc(p + Vector2(54, -7), 8.0, PI * 0.5, PI * 1.9, 10, Color(GOLD, 0.8), 2.0, true)


## An eight-pointed star rosette (shamsa), as in gilded manuscript illumination: two squares turned
## 45 degrees, a lapis heart and a gold rim. Used at frame corners and behind medallions.
static func star8(ci: CanvasItem, c: Vector2, r: float, fill := Color(0.12, 0.16, 0.42), rim := GOLD, w := 2.0) -> void:
	var pts := PackedVector2Array()
	for i in range(16):
		var a := -PI / 2.0 + i * PI / 8.0
		var rr := r if i % 2 == 0 else r * 0.72
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, fill)
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, rim, w, true)
	ci.draw_circle(c, r * 0.28, rim)
	ci.draw_circle(c, r * 0.16, fill.lightened(0.3))


## Astrolabe ring: a thin gold ring with tick marks; the first [param ratio] of it glows. Used as
## the reading-time gauge around the eye button.
static func astrolabe(ci: CanvasItem, c: Vector2, r: float, ratio: float, col := GOLD, ticks := 24) -> void:
	ci.draw_arc(c, r, 0.0, TAU, 64, Color(col, 0.35), 1.5, true)
	for i in range(ticks):
		var a := -PI / 2.0 + i * TAU / ticks
		var lit := float(i) / ticks < ratio
		var tick := 9.0 if i % 6 == 0 else 5.0
		ci.draw_line(c + Vector2(cos(a), sin(a)) * r, c + Vector2(cos(a), sin(a)) * (r + tick),
			Color(col, 1.0 if lit else 0.3), 2.5 if lit else 1.5, true)
	if ratio > 0.0:
		ci.draw_arc(c, r - 3.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(ratio, 0.0, 1.0), 48, col, 3.0, true)


## Gold corner flourishes and a bead at the middle of the top and bottom edges of [param r].
static func ornate_frame(ci: CanvasItem, r: Rect2, col := GOLD) -> void:
	var L := minf(70.0, minf(r.size.x, r.size.y) * 0.25)
	for corner in [[r.position, Vector2(1, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 1)],
			[Vector2(r.position.x, r.end.y), Vector2(1, -1)], [r.end, Vector2(-1, -1)]]:
		var p: Vector2 = corner[0] + corner[1] * 6.0
		var d: Vector2 = corner[1]
		ci.draw_polyline(PackedVector2Array([p + Vector2(d.x * L, 0), p, p + Vector2(0, d.y * L)]), col, 3.0, true)
		var q: Vector2 = p + d * 7.0   # the inner line of the interlaced border
		ci.draw_polyline(PackedVector2Array([q + Vector2(d.x * (L - 10.0), 0), q, q + Vector2(0, d.y * (L - 10.0))]), Color(col, 0.55), 1.5, true)
		star8(ci, p, 13.0, Color(0.12, 0.16, 0.42), col, 2.0)
	for y in [r.position.y, r.end.y]:
		var m := Vector2(r.position.x + r.size.x * 0.5, y)
		ci.draw_line(m - Vector2(80, 0), m + Vector2(80, 0), Color(col, 0.8), 2.0, true)
		for k: float in [-56.0, 56.0]:
			bead(ci, m + Vector2(k, 0), 4.0, col)
		star8(ci, m, 11.0, Color(0.12, 0.16, 0.42), col, 1.8)
