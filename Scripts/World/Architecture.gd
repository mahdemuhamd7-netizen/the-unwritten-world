class_name Architecture
extends Node2D
## The kingdom the Writer wrote, standing behind the play: every room is set inside built stone, not
## an empty cave. A back wall of the region's masonry carries a rhythm of buttressed columns with
## pointed arches between them; some arches hold a lit window (warm lamplight that breathes), some a
## hanging banner in the region's colour, some a chained lantern. Tall rooms get a second storey of
## arches and a gallery rail. Everything is drawn once, sunk toward the fog colour so the gameplay
## layer stays the clearest thing on screen (art bible: depth layers). Seeded by the room id, so a
## room always looks the same.

const INK := Color(0.035, 0.025, 0.06)
const LAMP := Color(1.0, 0.81, 0.48)
const T := 96.0

var room_size := Vector2.ZERO
var region := "city"
var seed_text := ""
var solids: Array[Rect2] = []
var _stone := Color(0.2, 0.18, 0.3)
var _banner := Color(0.5, 0.2, 0.25)
var _glows: Array[Vector2] = []
var _glow_node: Node2D


func _ready() -> void:
	z_index = -4   # behind the rock (0) and every creature, in front of the painted parallax
	var look: Array = RegionLook.FOLIAGE.get(region, RegionLook.FOLIAGE["city"])
	var dark := Color(String(look[1]))
	var light := Color(String(look[2]))
	_stone = dark.lerp(light, 0.18).lerp(Color(0.12, 0.12, 0.17), 0.5)   # darker than the fog, so it reads as a silhouette
	_banner = light.lerp(Color(0.55, 0.12, 0.16), 0.55).darkened(0.25)
	_glow_node = Node2D.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_node.material = mat
	_glow_node.draw.connect(_draw_glows)
	add_child(_glow_node)
	var tw := _glow_node.create_tween().set_loops()
	tw.tween_property(_glow_node, "modulate:a", 0.75, 1.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_glow_node, "modulate:a", 1.0, 2.3).set_trans(Tween.TRANS_SINE)


func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(seed_text)
	return r


## The floor the architecture stands on: the lowest open top that spans the room's middle.
func _floor_y() -> float:
	var best := room_size.y
	for r in solids:
		if r.size.x > room_size.x * 0.3 and r.position.y > room_size.y * 0.45:
			best = minf(best, r.position.y)
	return best


func _draw() -> void:
	if room_size == Vector2.ZERO:
		return
	var r := _rng()
	var floor_y := _floor_y()
	var top := T * 1.0
	var bay := T * r.randf_range(6.0, 8.0)   # one arch bay
	var n := int(ceil(room_size.x / bay)) + 1
	var storeys: Array[Vector2] = [Vector2(top, floor_y)]
	if room_size.y > T * 18.0:   # tall rooms are a hall of two storeys with a gallery between
		var mid := lerpf(top, floor_y, 0.48)
		storeys = [Vector2(top, mid), Vector2(mid, floor_y)]
	for s in storeys:
		for i in range(n - 1):
			_bay(i * bay, (i + 1) * bay, s.x, s.y, r)
		for i in range(n):
			_column(i * bay, s.x, s.y, r)
		if s != storeys[storeys.size() - 1]:   # the gallery rail between storeys
			draw_rect(Rect2(0, s.y - T * 0.18, room_size.x, T * 0.36), Color(_stone.darkened(0.3), 0.85))
			var x2 := 0.0
			while x2 < room_size.x:
				draw_rect(Rect2(x2, s.y - T * 0.7, T * 0.1, T * 0.55), Color(_stone.darkened(0.35), 0.75))
				x2 += T * 0.45
	_glow_node.queue_redraw()


## One bay of the arcade: the masonry above a pointed arch (the arch itself stays open, so the
## painted far city shows through it), a rose window in the spandrel, and in the opening a banner
## or a lantern now and then.
func _bay(x0: float, x1: float, y0: float, y1: float, r: RandomNumberGenerator) -> void:
	var col_w := T * 0.45
	var a0 := x0 + col_w
	var a1 := x1 - col_w
	var w := a1 - a0
	var rise := w * 0.866                        # a true pointed (equilateral) arch
	var spring := minf(y0 + T * 1.3 + rise, lerpf(y0, y1, 0.55))
	# a low storey squashes the arch rather than letting it punch through the top of the wall
	var squash := clampf((spring - y0 - T * 1.1) / rise, 0.2, 1.0)
	rise *= squash
	var apex_y := spring - rise
	var arch := PackedVector2Array()
	for k in range(13):   # left half: an arc centred on the right springing point
		var ang := PI + (PI / 3.0) * float(k) / 12.0
		arch.append(Vector2(a1, spring) + Vector2(cos(ang), sin(ang) * squash) * w)
	for k in range(1, 13):   # right half: an arc centred on the left springing point
		var ang := -PI / 3.0 + (PI / 3.0) * float(k) / 12.0
		arch.append(Vector2(a0, spring) + Vector2(cos(ang), sin(ang) * squash) * w)
	# the spandrel band: from the top of the storey down to the arch, the arch left open
	var band := PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, spring)])
	for k in range(arch.size() - 1, -1, -1):
		band.append(arch[k])
	band.append(Vector2(x0, spring))
	var stone := Color(_stone.darkened(0.1), 0.97)
	if Geometry2D.triangulate_polygon(band).size() > 0:
		draw_colored_polygon(band, stone)
	draw_rect(Rect2(x0, y0, x1 - x0, T * 0.5), Color(INK, 0.45))          # shadow under the vault
	# courses of ashlar blocks in the band, joints staggered row to row
	var cx := (a0 + a1) * 0.5
	var yy := y0 + T * 0.55
	var row := 0
	while yy < spring - 10.0:
		var half := -1.0 if yy < apex_y else w * 0.5 * (1.0 - (spring - yy) / maxf(rise, 1.0)) + 4.0
		var lft := cx - half if half >= 0.0 else x1
		var rgt := cx + half if half >= 0.0 else x1
		draw_line(Vector2(x0, yy), Vector2(lft, yy), Color(INK, 0.4), 2.5)
		draw_line(Vector2(x0, yy + 3.0), Vector2(lft, yy + 3.0), Color(_stone.lightened(0.18), 0.25), 1.5)
		if half >= 0.0:
			draw_line(Vector2(rgt, yy), Vector2(x1, yy), Color(INK, 0.4), 2.5)
			draw_line(Vector2(rgt, yy + 3.0), Vector2(x1, yy + 3.0), Color(_stone.lightened(0.18), 0.25), 1.5)
		var jx := x0 + (T * 0.55 if row % 2 == 0 else T * 1.1)
		while jx < x1:
			if half < 0.0 or jx < cx - half or jx > cx + half:
				draw_line(Vector2(jx, yy - T * 0.5 + 3.0), Vector2(jx, yy), Color(INK, 0.32), 2.0)
			jx += T * 1.1
		yy += T * 0.5
		row += 1
	# the archivolt: a moulded band of wedge stones round the opening, lit on its upper edge
	var outer := PackedVector2Array()
	var band_w := T * 0.42
	for k in range(13):
		var ang := PI + (PI / 3.0) * float(k) / 12.0
		outer.append(Vector2(a1, spring) + Vector2(cos(ang), sin(ang) * squash) * (w + band_w))
	for k in range(1, 13):
		var ang := -PI / 3.0 + (PI / 3.0) * float(k) / 12.0
		outer.append(Vector2(a0, spring) + Vector2(cos(ang), sin(ang) * squash) * (w + band_w))
	outer[0] = Vector2(a0 - band_w, spring)
	var volt := PackedVector2Array(outer)
	for k in range(arch.size() - 1, -1, -1):
		volt.append(arch[k])
	if Geometry2D.triangulate_polygon(volt).size() > 0:
		draw_colored_polygon(volt, Color(_stone.lightened(0.14), 1.0))
	for k in range(0, arch.size(), 2):   # joints between the wedge stones, pointing at the arch centre
		var o := outer[mini(k, outer.size() - 1)]
		draw_line(arch[k], o, Color(INK, 0.55), 2.0)
	draw_polyline(outer, Color(_stone.lightened(0.4), 0.55), 3.0, true)    # lit top edge
	draw_polyline(outer, Color(INK, 0.8), 1.5, true)
	draw_polyline(arch, Color(INK, 0.95), 4.0, true)                       # the deep inner edge
	# a keystone at the apex
	var ks := Vector2(cx, apex_y)
	draw_colored_polygon(PackedVector2Array([ks + Vector2(-T * 0.16, T * 0.12), ks + Vector2(-T * 0.22, -band_w - T * 0.08),
		ks + Vector2(T * 0.22, -band_w - T * 0.08), ks + Vector2(T * 0.16, T * 0.12)]), Color(_stone.lightened(0.24), 1.0))
	draw_polyline(PackedVector2Array([ks + Vector2(-T * 0.16, T * 0.12), ks + Vector2(-T * 0.22, -band_w - T * 0.08),
		ks + Vector2(T * 0.22, -band_w - T * 0.08), ks + Vector2(T * 0.16, T * 0.12)]), Color(INK, 0.9), 2.0, true)
	var cxm := (a0 + a1) * 0.5
	# a rose window high in the spandrel, lit from within, where there is room for one
	if apex_y - y0 > T * 1.4 and r.randf() < 0.7:
		var rc := Vector2(cxm, y0 + (apex_y - y0) * 0.55)
		var rr := minf(T * 0.55, (apex_y - y0) * 0.32)
		draw_circle(rc, rr + 6.0, Color(INK, 0.85))
		draw_circle(rc, rr, Color(LAMP.darkened(0.25), 0.8))
		for k in range(8):
			var ang := k * TAU / 8.0
			draw_line(rc, rc + Vector2(cos(ang), sin(ang)) * rr, Color(INK, 0.85), 3.0)
		draw_arc(rc, rr * 0.45, 0, TAU, 16, Color(INK, 0.85), 3.0)
		_glows.append(rc)
	# hanging in the opening: a torn banner or a lantern on a chain
	var what := r.randf()
	if what < 0.3:
		var bw := w * 0.2
		var by0 := apex_y + T * 0.25
		var by1 := by0 + (y1 - by0) * r.randf_range(0.3, 0.45)
		draw_line(Vector2(cxm - bw * 0.7, by0), Vector2(cxm + bw * 0.7, by0), Color(INK, 0.9), 5.0)
		var ban := PackedVector2Array([Vector2(cxm - bw * 0.5, by0), Vector2(cxm + bw * 0.5, by0), Vector2(cxm + bw * 0.5, by1),
			Vector2(cxm + bw * 0.15, by1 - T * 0.35), Vector2(cxm - bw * 0.1, by1 - T * 0.1), Vector2(cxm - bw * 0.5, by1 - T * 0.4)])
		draw_colored_polygon(ban, Color(_banner, 0.9))
		draw_polyline(ban + PackedVector2Array([ban[0]]), Color(INK, 0.7), 2.5, true)
		var m := Vector2(cxm, by0 + (by1 - by0) * 0.38)   # the Writer's mark: a quill nib
		draw_colored_polygon(PackedVector2Array([m + Vector2(0, -T * 0.3), m + Vector2(T * 0.12, 0), m + Vector2(0, T * 0.26), m + Vector2(-T * 0.12, 0)]), Color(LAMP, 0.6))
	elif what < 0.55:
		var ly := apex_y + r.randf_range(T * 1.0, T * 2.2)
		var y := apex_y + 4.0
		while y < ly - 8.0:
			draw_arc(Vector2(cxm, y), 5.0, 0, TAU, 8, Color(INK, 0.8), 2.0)
			y += 12.0
		draw_colored_polygon(PackedVector2Array([Vector2(cxm - 16, ly + 6), Vector2(cxm, ly - 8), Vector2(cxm + 16, ly + 6)]), Color(INK, 0.9))
		draw_rect(Rect2(cxm - 13, ly + 6, 26, 32), Color(INK, 0.9))
		draw_rect(Rect2(cxm - 8, ly + 11, 16, 22), Color(LAMP, 0.9))
		_glows.append(Vector2(cxm, ly + 22))


func _column(cx: float, y0: float, y1: float, r: RandomNumberGenerator) -> void:
	var w := T * 0.9
	var shaft := Color(_stone.darkened(0.2), 1.0)
	draw_rect(Rect2(cx - w * 0.5, y0, w, y1 - y0), shaft)
	draw_rect(Rect2(cx - w * 0.5, y0, w * 0.14, y1 - y0), Color(_stone.lightened(0.35), 0.55))   # lit edge
	draw_rect(Rect2(cx + w * 0.22, y0, w * 0.28, y1 - y0), Color(INK, 0.5))                     # shadow side
	for k in range(3):   # flutes
		var fx := cx - w * 0.22 + k * w * 0.2
		draw_line(Vector2(fx, y0 + T * 0.6), Vector2(fx, y1 - T * 0.6), Color(INK, 0.4), 3.0)
		draw_line(Vector2(fx - 3.0, y0 + T * 0.6), Vector2(fx - 3.0, y1 - T * 0.6), Color(_stone.lightened(0.2), 0.3), 1.5)
	draw_rect(Rect2(cx - w * 0.5, y0, w, y1 - y0), Color(INK, 0.9), false, 3.0)
	# capital and plinth: stepped blocks wider than the shaft
	for b in [Rect2(cx - w * 0.72, y0, w * 1.44, T * 0.28), Rect2(cx - w * 0.6, y0 + T * 0.28, w * 1.2, T * 0.22),
			Rect2(cx - w * 0.62, y1 - T * 0.5, w * 1.24, T * 0.2), Rect2(cx - w * 0.78, y1 - T * 0.3, w * 1.56, T * 0.3)]:
		draw_rect(b, Color(_stone.lightened(0.06), 1.0))
		draw_rect(Rect2(b.position, Vector2(b.size.x, 3.0)), Color(_stone.lightened(0.4), 0.6))
		draw_rect(b, Color(INK, 0.9), false, 2.5)
	for k in range(2):   # a few cracks
		var y := r.randf_range(y0 + T, y1 - T)
		draw_polyline(PackedVector2Array([Vector2(cx - w * 0.3, y), Vector2(cx - w * 0.05, y + 18), Vector2(cx + w * 0.1, y + 10)]), Color(INK, 0.6), 2.0, true)


func _draw_glows() -> void:
	for g in _glows:
		for k in range(4):
			_glow_node.draw_circle(g, 30.0 + k * 34.0, Color(LAMP, 0.07 - k * 0.012))
