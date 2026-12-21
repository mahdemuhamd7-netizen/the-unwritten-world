class_name HudDraw
extends Control
## Draws the HUD gauges. Kept in the top-left corner and the top edge.

const CARD_TIME := 3.2   ## seconds the name of a boss stays on screen

var hud: HUD


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The status block (top-left, inside the safe area), after Docs/ArtDirection/ui_reference.png:
## the hero's portrait in a gold diamond with the ink left in a small badge, a red health gauge,
## an ink gauge in the colour of the chosen relation, the reading meter, and three diamonds for the
## three relations (dim while still locked, glowing when chosen). A boss shows
## his name for a moment and no gauge; the pause button is a gold diamond in the top-right corner.
func _draw() -> void:
	var o := Vector2(hud.safe.x, hud.safe.y)
	var t := Time.get_ticks_msec() / 1000.0
	# portrait
	var pc := o + Vector2(96, 96)
	draw_circle(pc, 92.0, Color(0.02, 0.02, 0.07, 0.35))
	UIStyle.star8(self, pc, 112.0, Color(0.08, 0.1, 0.3, 0.85), Color(UIStyle.GOLD, 0.8), 2.0)   # a shamsa behind the portrait
	UIStyle.diamond(self, pc, 88.0, Color(0.05, 0.04, 0.13, 0.94), UIStyle.GOLD, 3.5)
	UIStyle.bead(self, pc + Vector2(0, -96), 8.0)
	UIStyle.bead(self, pc + Vector2(96, 0), 6.0)
	_hero_head(pc + Vector2(4, 8), 1.0, t)
	var ink_left := maxi(0, hud.ink_max - hud.ink_used)
	var bc := pc + Vector2(-54, 58)
	UIStyle.diamond(self, bc, 30.0, Color(0.04, 0.03, 0.1), UIStyle.GOLD, 2.5)
	draw_string(get_theme_default_font(), bc + Vector2(-30, 11), str(ink_left), HORIZONTAL_ALIGNMENT_CENTER, 60, 30, UIStyle.PALE)
	# health: one ink head per two points, shaped like the hero's own head (a glossy oil-black drop
	# with a hooked tip). Full: glossy ink with a gold rim and a bright glint. Half: filled from the
	# bottom up. Empty: a faint outline. A fresh loss shakes the last head for a moment.
	var masks := int(ceil(hud.health_max / 2.0))
	var gx := o.x + 200.0
	var hl := clampf(150.0 + masks * 44.0, 300.0, size.x * 0.32)
	for i in range(masks):
		var halves := clampi(hud.health - i * 2, 0, 2)
		var hc := Vector2(gx + 26 + i * 54, o.y + 50)
		if halves < 2 and i == int(hud.health / 2) and hud.hurt_shake > 0.0:
			hc += Vector2(randf_range(-4, 4), randf_range(-3, 3))
		_head_mask(hc, 21.0, halves, t + i * 0.4)
	var col: Color = WorldPhysics.KIND_COLORS[SeamManager.current_kind] if not SeamManager.allowed_kinds.is_empty() else Color(0.35, 0.42, 0.75)
	UIStyle.gauge(self, Vector2(gx + 6, o.y + 88), hl * 0.82, 18.0, float(ink_left) / maxf(1.0, hud.ink_max), col.lightened(0.1), hud.ink_max)
	# reading meter: a thin gold quill line
	var mx := gx + 12.0
	var ml := hl * 0.6
	draw_line(Vector2(mx, o.y + 118), Vector2(mx + ml, o.y + 118), Color(0.02, 0.02, 0.08, 0.8), 6.0)
	draw_line(Vector2(mx, o.y + 118), Vector2(mx + ml * hud.read_ratio, o.y + 118), UIStyle.GOLD if hud.reading else UIStyle.GOLD_DIM, 4.0)
	# the reading wheel: the relations this room allows (four at most), or the basic one greyed
	var shown: Array[int] = []
	for k in SeamManager.allowed_kinds:
		if shown.size() < 4:
			shown.append(k)
	if shown.is_empty():
		shown.append(SurfaceResolver.Kind.CONTINUITY)
	for i in range(shown.size()):
		var k: int = shown[i]
		var dc := Vector2(gx + 44 + i * 84, o.y + 168)
		var open := SeamManager.allowed_kinds.has(k)
		var chosen := open and SeamManager.current_kind == k
		var kc: Color = WorldPhysics.KIND_COLORS[k]
		if chosen:
			draw_circle(dc, 40.0 + 2.0 * sin(t * 3.0), Color(kc, 0.25))
		UIStyle.diamond(self, dc, 32.0, Color(0.05, 0.04, 0.13, 0.94) if not chosen else Color(kc.darkened(0.55), 0.95),
			UIStyle.GOLD if open else Color(UIStyle.GOLD_DIM, 0.5), 3.0 if chosen else 2.0)
		_kind_glyph(k, dc, kc.lightened(0.35) if open else Color(0.5, 0.48, 0.6, 0.6))
		if chosen:   # no words in play: the chosen relation is marked by its glow and a gold bead under it
			UIStyle.bead(self, dc + Vector2(0, 44), 5.0)
	# golden ink: a gold drop and the count, under the portrait
	var cc := Vector2(o.x + 40, o.y + 236)
	if hud.coin_pulse > 0.0:
		draw_circle(cc, 26.0 + 40.0 * hud.coin_pulse, Color(1.0, 0.8, 0.35, hud.coin_pulse))
	_gold_drop(cc, 15.0)
	draw_string(get_theme_default_font(), cc + Vector2(26, 12), str(GameState.coins), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, UIStyle.PALE)
	# pause: a gold diamond in the top-right corner (the button itself is invisible and on top)
	var pp := Vector2(size.x - hud.safe.z - 52, o.y + 48)
	UIStyle.diamond(self, pp, 42.0, Color(0.05, 0.04, 0.13, 0.85), UIStyle.GOLD, 3.0)
	draw_rect(Rect2(pp + Vector2(-11, -13), Vector2(7, 26)), UIStyle.PALE)
	draw_rect(Rect2(pp + Vector2(4, -13), Vector2(7, 26)), UIStyle.PALE)
	if hud.boss_name_left > 0.0:
		_boss_card()
	if hud.reading:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.95, 0.85, 0.5, 0.07))


## The boss's name when he is met: it fades in between two drawn gold strokes and is gone again.
func _boss_card() -> void:
	var t := CARD_TIME - hud.boss_name_left
	var a := minf(clampf(t / 0.5, 0.0, 1.0), clampf(hud.boss_name_left / 0.8, 0.0, 1.0))
	var open := 1.0 - pow(1.0 - clampf(t / 0.9, 0.0, 1.0), 3.0)
	var c := Vector2(size.x * 0.5, size.y * 0.3)
	var gold := Color(UIStyle.GOLD, a)
	var font := get_theme_default_font()
	for o in [Vector2(3, 3), Vector2.ZERO]:   # a dark shadow keeps it readable on any background
		draw_string(font, Vector2(0, c.y) + o, hud.boss_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 76, Color(0.03, 0.02, 0.07, a * 0.85) if o != Vector2.ZERO else Color(UIStyle.PALE, a))
	var y := c.y + 44.0
	for s in [-1.0, 1.0]:
		draw_line(Vector2(c.x + s * 26.0, y), Vector2(c.x + s * (26.0 + 300.0 * open), y), gold, 3.0, true)
	UIStyle.diamond(self, Vector2(c.x, y), 12.0, Color(gold, a * 0.6), gold, 2.5)


## The outline of the hero's head: a round drop with a hooked tip leaning forward.
func _head_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(20):
		var a := -PI * 0.32 + i * (TAU - 0.95) / 19.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	pts.append(c + Vector2(r * 0.85, -r * 1.75))   # the hook
	return pts


func _head_mask(c: Vector2, r: float, halves: int, t: float) -> void:
	var pts := _head_points(c, r)
	var rim := pts.duplicate()
	rim.append(pts[0])
	draw_colored_polygon(pts, Color(0.02, 0.02, 0.06, 0.55))
	if halves == 2:
		draw_colored_polygon(pts, Color(0.07, 0.06, 0.16))
	elif halves == 1:   # the lower half holds ink
		var low := PackedVector2Array()
		for p in pts:
			if p.y >= c.y:
				low.append(p)
		low.append(c + Vector2(-r, 0))
		low.insert(0, c + Vector2(r, 0))
		if low.size() >= 3:
			draw_colored_polygon(low, Color(0.07, 0.06, 0.16))
	if halves > 0:
		draw_polyline(rim, UIStyle.GOLD, 2.5, true)
		# oil gloss: a curved bright stroke and a small glint that slowly breathes
		draw_arc(c, r * 0.68, PI * 1.08, PI * 1.45, 8, Color(0.75, 0.8, 1.0, 0.75), 3.0, true)
		draw_circle(c + Vector2(r * 0.3, -r * 0.05), r * 0.2, Color(1.0, 0.97, 0.88, 0.75 + 0.25 * sin(t * 2.0)))
	else:
		draw_polyline(rim, Color(UIStyle.GOLD_DIM, 0.55), 2.0, true)


func _gold_drop(c: Vector2, r: float) -> void:
	var pts := _head_points(c, r)
	draw_colored_polygon(pts, Color(0.93, 0.72, 0.25))
	var rim := pts.duplicate()
	rim.append(pts[0])
	draw_polyline(rim, Color(0.35, 0.22, 0.05), 2.0, true)
	draw_circle(c + Vector2(-r * 0.35, -r * 0.3), r * 0.28, Color(1.0, 0.97, 0.8, 0.9))


## The hero as he is in the character bible: a dark round ink head with a hooked tip, one glowing
## eye, an ivory hood-cloak at the shoulders and a gold thread.
func _hero_head(c: Vector2, k: float, t: float) -> void:
	var ivory := Color(0.93, 0.88, 0.76)
	# the cloak stays inside the diamond frame
	draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 50) * k, c + Vector2(-26, 18) * k, c + Vector2(26, 18) * k,
		c + Vector2(28, 50) * k, c + Vector2(0, 62) * k]), ivory)
	draw_line(c + Vector2(-26, 28) * k, c + Vector2(26, 28) * k, UIStyle.GOLD, 4.0 * k, true)
	draw_circle(c + Vector2(0, -2) * k, 36.0 * k, Color(0.08, 0.07, 0.15))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-14, -34) * k, c + Vector2(10, -66) * k, c + Vector2(30, -62) * k,
		c + Vector2(18, -54) * k, c + Vector2(14, -30) * k]), Color(0.08, 0.07, 0.15))
	draw_arc(c + Vector2(0, -2) * k, 36.0 * k, 0.0, TAU, 40, Color(0.42, 0.4, 0.66), 2.5 * k, true)   # rim light: reads on the dark frame
	draw_arc(c + Vector2(0, -2) * k, 30.0 * k, PI * 1.05, PI * 1.45, 10, Color(0.6, 0.58, 0.85, 0.7), 3.0 * k, true)
	var e := c + Vector2(12, -4) * k
	draw_circle(e, (15.0 + 2.0 * sin(t * 2.5)) * k, Color(1.0, 0.92, 0.7, 0.22))
	draw_circle(e, 8.0 * k, Color(1.0, 0.97, 0.88))


## A small line glyph for each relation: a straight joined line (continuity), two opposed arrows
## (inversion), a circling arrow (recurrence).
func _kind_glyph(kind: int, c: Vector2, col: Color) -> void:
	match kind:
		0:
			draw_line(c + Vector2(-14, 0), c + Vector2(14, 0), col, 4.0, true)
			UIStyle.bead(self, c, 5.0, col)
		1:
			draw_polyline(PackedVector2Array([c + Vector2(-12, -2), c + Vector2(-6, -12), c + Vector2(0, -2)]), col, 3.5, true)
			draw_polyline(PackedVector2Array([c + Vector2(0, 2), c + Vector2(6, 12), c + Vector2(12, 2)]), col, 3.5, true)
		2:
			draw_arc(c, 11.0, -PI * 0.2, PI * 1.5, 16, col, 3.5, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(9, -12), c + Vector2(15, -2), c + Vector2(4, -3)]), col)
		3:   # rebound: a path that strikes a wall and comes back
			draw_polyline(PackedVector2Array([c + Vector2(-13, -10), c + Vector2(8, 0), c + Vector2(-13, 10)]), col, 3.5, true)
			draw_line(c + Vector2(12, -13), c + Vector2(12, 13), col, 3.0, true)
		4:   # dash: two chevrons running forward
			for dx in [-8.0, 4.0]:
				draw_polyline(PackedVector2Array([c + Vector2(dx - 4, -10), c + Vector2(dx + 6, 0), c + Vector2(dx - 4, 10)]), col, 3.5, true)
		5:   # spring: a coil and an arrow up
			draw_polyline(PackedVector2Array([c + Vector2(-9, 12), c + Vector2(9, 8), c + Vector2(-9, 4), c + Vector2(9, 0)]), col, 3.0, true)
			draw_line(c + Vector2(0, -2), c + Vector2(0, -14), col, 3.0, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -17), c + Vector2(6, -9), c + Vector2(-6, -9)]), col)
		6:   # feather: a vane on a shaft
			draw_line(c + Vector2(-10, 12), c + Vector2(10, -12), col, 2.5, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(10, -12), c + Vector2(2, -8), c + Vector2(-6, 6), c + Vector2(4, 2)]), col)
		7:   # pause: two bars held in the air
			draw_rect(Rect2(c + Vector2(-9, -11), Vector2(6, 22)), col)
			draw_rect(Rect2(c + Vector2(3, -11), Vector2(6, 22)), col)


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
