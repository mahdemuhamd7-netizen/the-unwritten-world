class_name Architecture
extends Node2D
## The kingdom the Writer wrote, standing behind the play: every room is set inside built stone, not
## an empty cave. A back wall of the region's masonry carries a rhythm of buttressed columns with
## pointed arches between them; some arches hold a lit window (warm lamplight that breathes), some a
## hanging banner in the region's colour, some a chained lantern. Tall rooms get a second storey of
## arches and a gallery rail. Everything is drawn once, sunk toward the fog colour so the gameplay
## layer stays the clearest thing on screen (art bible: depth layers). Seeded by the room id, so a
## room always looks the same.
## Each region builds in its own way (STYLE): the city's gothic stone, bookcase columns in the
## libraries, iron trusses and gears in the works, living branches in the gardens, leaded glass,
## a stage of curtains, ruins where the world burnt or drowned, a tower hung upside down, and bare
## pencil construction lines where the world is still a draft.

const INK := Color(0.035, 0.025, 0.06)
const LAMP := Color(1.0, 0.81, 0.48)
const T := 96.0
const STYLE := {
	"city": "gothic", "seal": "gothic", "wind": "gothic",
	"archive": "library", "bindery": "library", "footnote": "library", "desk": "library", "concordance": "library",
	"press": "iron", "clock": "iron",
	"garden": "branch", "calligraphy": "branch",
	"glass": "glass", "tower": "inverted", "theatre": "curtain",
	"ash": "ruin", "sea": "ruin", "gutter": "ruin",
	"edge": "sketch", "draft": "sketch",
}

var room_size := Vector2.ZERO
var region := "city"
var seed_text := ""
var solids: Array[Rect2] = []
var _stone := Color(0.2, 0.18, 0.3)
var _banner := Color(0.5, 0.2, 0.25)
var _glows: Array[Vector2] = []
var _glow_node: Node2D
var _style := "gothic"
var _light := Color.WHITE


func _ready() -> void:
	z_index = -4   # behind the rock (0) and every creature, in front of the painted parallax
	var look: Array = RegionLook.FOLIAGE.get(region, RegionLook.FOLIAGE["city"])
	var dark := Color(String(look[1]))
	var light := Color(String(look[2]))
	_style = String(STYLE.get(region, "gothic"))
	_light = light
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
	if _style == "inverted":   # the tower hangs from its ceiling: the whole arcade mirrored top to bottom
		draw_set_transform(Vector2(0, top + floor_y), 0.0, Vector2(1, -1))
		_glow_node.position.y = top + floor_y
		_glow_node.scale.y = -1.0
	for s in storeys:
		var tops: Array[float] = []   # where each column ends: broken short in a ruin
		for i in range(n):
			tops.append(s.x if _style != "ruin" or r.randf() < 0.45 else r.randf_range(lerpf(s.x, s.y, 0.25), lerpf(s.x, s.y, 0.7)))
		for i in range(n - 1):
			_bay_styled(i * bay, (i + 1) * bay, s.x, s.y, r, tops[i] == s.x and tops[i + 1] == s.x)
		for i in range(n):
			_column_styled(i * bay, tops[i], s.y, r, tops[i] != s.x)
		if _style == "sketch":
			_pencil(PackedVector2Array([Vector2(0, s.x), Vector2(room_size.x, s.x)]), 1.5, 0.35)
			_pencil(PackedVector2Array([Vector2(0, s.y), Vector2(room_size.x, s.y)]), 1.5, 0.35)
			continue
		if _style in ["branch", "curtain", "ruin"]:
			continue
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
		_lantern(cxm, apex_y + 4.0, apex_y + r.randf_range(T * 1.0, T * 2.2))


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


## Where the lit lamps and windows hang, in this node's space (known once it has drawn).
func lamp_positions() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for g in _glows:
		out.append(_glow_node.transform * g)
	return out


func _draw_glows() -> void:
	for g in _glows:
		for k in range(4):
			_glow_node.draw_circle(g, 30.0 + k * 34.0, Color(LAMP, 0.07 - k * 0.012))


## A lantern on a chain from y_from down to y_to.
func _lantern(cx: float, y_from: float, ly: float) -> void:
	var y := y_from
	while y < ly - 8.0:
		draw_arc(Vector2(cx, y), 5.0, 0, TAU, 8, Color(INK, 0.8), 2.0)
		y += 12.0
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 16, ly + 6), Vector2(cx, ly - 8), Vector2(cx + 16, ly + 6)]), Color(INK, 0.9))
	draw_rect(Rect2(cx - 13, ly + 6, 26, 32), Color(INK, 0.9))
	draw_rect(Rect2(cx - 8, ly + 11, 16, 22), Color(LAMP, 0.9))
	_glows.append(Vector2(cx, ly + 22))


## The arch geometry every style shares: [a0, a1, spring, squash, apex_y] (see _bay).
func _geo(x0: float, x1: float, y0: float, y1: float) -> PackedFloat32Array:
	var a0 := x0 + T * 0.45
	var a1 := x1 - T * 0.45
	var rise := (a1 - a0) * 0.866
	var spring := minf(y0 + T * 1.3 + rise, lerpf(y0, y1, 0.55))
	var squash := clampf((spring - y0 - T * 1.1) / rise, 0.2, 1.0)
	return PackedFloat32Array([a0, a1, spring, squash, spring - rise * squash])


## A pointed arch from a0 over the apex to a1, grown outward by `grow`.
func _pointed(a0: float, a1: float, spring: float, squash: float, grow: float) -> PackedVector2Array:
	var w := a1 - a0
	var pts := PackedVector2Array()
	for k in range(13):
		var ang := PI + (PI / 3.0) * float(k) / 12.0
		pts.append(Vector2(a1, spring) + Vector2(cos(ang), sin(ang) * squash) * (w + grow))
	for k in range(1, 13):
		var ang := -PI / 3.0 + (PI / 3.0) * float(k) / 12.0
		pts.append(Vector2(a0, spring) + Vector2(cos(ang), sin(ang) * squash) * (w + grow))
	return pts


func _bay_styled(x0: float, x1: float, y0: float, y1: float, r: RandomNumberGenerator, whole: bool) -> void:
	match _style:
		"library":
			_bay_library(x0, x1, y0, y1, r)
		"iron":
			_bay_iron(x0, x1, y0, y1, r)
		"branch":
			_bay_branch(x0, x1, y0, y1, r)
		"curtain":
			_bay_curtain(x0, x1, y0, y1, r)
		"sketch":
			_bay_sketch(x0, x1, y0, y1, r)
		"glass":
			_bay(x0, x1, y0, y1, r)
			_glaze(x0, x1, y0, y1, r)
		"ruin":
			if whole:
				_bay(x0, x1, y0, y1, r)
		_:
			_bay(x0, x1, y0, y1, r)


func _column_styled(cx: float, y0: float, y1: float, r: RandomNumberGenerator, broken: bool) -> void:
	match _style:
		"library":
			_column_books(cx, y0, y1, r)
		"iron":
			_column_iron(cx, y0, y1)
		"branch":
			_column_trunk(cx, y0, y1, r)
		"curtain":
			_column_pilaster(cx, y0, y1)
		"sketch":
			_column_sketch(cx, y0, y1, r)
		_:
			_column(cx, y0, y1, r)
			if broken:
				_break_top(cx, y0, y1, r)


# --- library: round arches on columns that are tall bookcases -------------------------------------

func _bay_library(x0: float, x1: float, y0: float, y1: float, r: RandomNumberGenerator) -> void:
	var a0 := x0 + T * 0.7
	var a1 := x1 - T * 0.7
	var rad := (a1 - a0) * 0.5
	var cx := (a0 + a1) * 0.5
	var spring := minf(y0 + T * 1.3 + rad, lerpf(y0, y1, 0.55))
	var squash := clampf((spring - y0 - T * 1.1) / rad, 0.2, 1.0)
	var arch := PackedVector2Array()
	var outer := PackedVector2Array()
	for k in range(25):
		var ang := PI + PI * float(k) / 24.0
		arch.append(Vector2(cx, spring) + Vector2(cos(ang) * rad, sin(ang) * rad * squash))
		outer.append(Vector2(cx, spring) + Vector2(cos(ang) * (rad + T * 0.4), sin(ang) * (rad + T * 0.4) * squash))
	var band := PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, spring)])
	for k in range(arch.size() - 1, -1, -1):
		band.append(arch[k])
	band.append(Vector2(x0, spring))
	if Geometry2D.triangulate_polygon(band).size() > 0:
		draw_colored_polygon(band, Color(_stone.darkened(0.1), 0.97))
	draw_rect(Rect2(x0, y0, x1 - x0, T * 0.5), Color(INK, 0.45))
	# a carved frieze under the vault: a moulding and a row of dentils
	draw_line(Vector2(x0, y0 + T * 0.62), Vector2(x1, y0 + T * 0.62), Color(_stone.lightened(0.3), 0.5), 3.0)
	var dx := x0 + 6.0
	while dx < x1 - 12.0:
		draw_rect(Rect2(dx, y0 + T * 0.66, 12.0, 14.0), Color(_stone.lightened(0.12), 0.9))
		dx += 22.0
	var volt := PackedVector2Array(outer)
	for k in range(arch.size() - 1, -1, -1):
		volt.append(arch[k])
	if Geometry2D.triangulate_polygon(volt).size() > 0:
		draw_colored_polygon(volt, Color(_stone.lightened(0.14), 1.0))
	for k in range(0, arch.size(), 3):
		draw_line(arch[k], outer[k], Color(INK, 0.55), 2.0)
	draw_polyline(outer, Color(INK, 0.8), 1.5, true)
	draw_polyline(arch, Color(INK, 0.95), 4.0, true)
	if r.randf() < 0.45:
		_lantern(cx, spring - rad * squash + 4.0, spring - rad * squash + r.randf_range(T * 1.2, T * 2.4))


func _column_books(cx: float, y0: float, y1: float, r: RandomNumberGenerator) -> void:
	var w := T * 1.5
	var wood := _stone.lerp(Color(0.24, 0.15, 0.1), 0.45)
	var hues: Array[Color] = [Color(0.42, 0.13, 0.13), Color(0.13, 0.27, 0.24), Color(0.36, 0.28, 0.12), Color(0.2, 0.17, 0.32), _banner]
	draw_rect(Rect2(cx - w * 0.5, y0, w, y1 - y0), wood)
	draw_rect(Rect2(cx - w * 0.5 + 10.0, y0 + T * 0.4, w - 20.0, y1 - y0 - T * 0.7), Color(INK, 0.75))   # the dark back
	var sy := y0 + T * 0.4
	var shelf := T * 0.95
	while sy + shelf < y1 - T * 0.3:
		var bx := cx - w * 0.5 + 12.0
		while bx < cx + w * 0.5 - 20.0:
			var bw := r.randf_range(8.0, 15.0)
			var bh := shelf * r.randf_range(0.55, 0.85)
			var col := hues[r.randi() % hues.size()].lerp(_stone, 0.45)
			if r.randf() < 0.1:   # a book leaning on its neighbour
				var base := Vector2(bx, sy + shelf - 8.0)
				var lean := PackedVector2Array([base, base + Vector2(bw, 0), base + Vector2(bw + bh * 0.35, -bh * 0.94), base + Vector2(bh * 0.35, -bh * 0.94)])
				draw_colored_polygon(lean, col)
				bx += bw + bh * 0.35 + 2.0
				continue
			draw_rect(Rect2(bx, sy + shelf - 8.0 - bh, bw, bh), col)
			draw_line(Vector2(bx + 2.0, sy + shelf - 8.0 - bh * 0.75), Vector2(bx + bw - 2.0, sy + shelf - 8.0 - bh * 0.75), Color(LAMP, 0.25), 1.5)
			bx += bw + 1.5
		draw_rect(Rect2(cx - w * 0.5 + 6.0, sy + shelf - 8.0, w - 12.0, 8.0), wood.lightened(0.15))   # the shelf board
		sy += shelf
	draw_rect(Rect2(cx - w * 0.5, y0, w, y1 - y0), Color(INK, 0.9), false, 3.0)
	draw_rect(Rect2(cx - w * 0.6, y0, w * 1.2, T * 0.32), wood.lightened(0.1))     # cornice
	draw_rect(Rect2(cx - w * 0.6, y0, w * 1.2, T * 0.32), Color(INK, 0.9), false, 2.5)
	draw_rect(Rect2(cx - w * 0.55, y1 - T * 0.3, w * 1.1, T * 0.3), wood.lightened(0.05))
	draw_rect(Rect2(cx - w * 0.55, y1 - T * 0.3, w * 1.1, T * 0.3), Color(INK, 0.9), false, 2.5)


# --- iron: riveted girders, a lattice truss and the works hanging from it -------------------------

func _iron() -> Color:
	return _stone.lerp(Color(0.24, 0.16, 0.12), 0.5)


func _bay_iron(x0: float, x1: float, y0: float, y1: float, r: RandomNumberGenerator) -> void:
	var c := _iron()
	var ya := y0 + T * 0.5
	var yb := y0 + T * 1.8
	for y in [ya, yb]:
		draw_rect(Rect2(x0, float(y), x1 - x0, T * 0.28), c)
		draw_rect(Rect2(x0, float(y), x1 - x0, 3.0), Color(_light, 0.25))
		draw_rect(Rect2(x0, float(y), x1 - x0, T * 0.28), Color(INK, 0.9), false, 2.5)
		var rx := x0 + 14.0
		while rx < x1:
			draw_circle(Vector2(rx, float(y) + T * 0.14), 3.0, Color(INK, 0.7))
			rx += T * 0.4
	var seg := T * 0.9
	var k := 0
	var sx := x0
	while sx < x1 - 1.0:   # the lattice between the chords, zigzag
		var ex := minf(sx + seg, x1)
		var a := Vector2(sx, ya + T * 0.28) if k % 2 == 0 else Vector2(sx, yb)
		var b := Vector2(ex, yb) if k % 2 == 0 else Vector2(ex, ya + T * 0.28)
		draw_line(a, b, Color(INK, 0.9), 12.0)
		draw_line(a, b, c, 8.0)
		sx = ex
		k += 1
	var cx := (x0 + x1) * 0.5
	var hang := yb + T * 0.28
	if region == "clock" or r.randf() < 0.35:
		var rad := minf((x1 - x0) * 0.3, (y1 - hang) * 0.3)
		_gear(Vector2(cx + r.randf_range(-T, T), lerpf(hang, y1, 0.42)), rad, 10 + r.randi() % 6, r.randf() * TAU)
	elif r.randf() < 0.6:
		_lantern(cx, hang, hang + r.randf_range(T * 1.0, T * 2.5))
	else:   # a chain with a crane hook
		var hy := hang + r.randf_range(T * 1.5, T * 3.0)
		var y := hang
		while y < hy:
			draw_arc(Vector2(cx, y), 5.0, 0, TAU, 8, Color(INK, 0.8), 2.0)
			y += 12.0
		draw_arc(Vector2(cx, hy + 18.0), 16.0, -PI * 0.1, PI * 1.2, 12, Color(INK, 0.9), 7.0)
		draw_arc(Vector2(cx, hy + 18.0), 16.0, -PI * 0.1, PI * 1.2, 12, c.lightened(0.2), 3.0)


func _gear(at: Vector2, rad: float, teeth: int, turn: float) -> void:
	var pts := PackedVector2Array()
	var d := TAU / float(teeth)
	for i in range(teeth):
		var a := turn + i * d
		pts.append(at + Vector2.from_angle(a) * rad * 0.84)
		pts.append(at + Vector2.from_angle(a + d * 0.2) * rad)
		pts.append(at + Vector2.from_angle(a + d * 0.5) * rad)
		pts.append(at + Vector2.from_angle(a + d * 0.7) * rad * 0.84)
	var c := _iron().lerp(LAMP.darkened(0.5), 0.25)
	draw_colored_polygon(pts, c)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(INK, 0.9), 2.5, true)
	draw_arc(at, rad * 0.62, 0, TAU, 32, Color(INK, 0.6), 3.0)
	for i in range(5):
		draw_line(at, at + Vector2.from_angle(turn + i * TAU / 5.0) * rad * 0.62, Color(INK, 0.7), 6.0)
	draw_circle(at, rad * 0.14, Color(INK, 0.9))


func _column_iron(cx: float, y0: float, y1: float) -> void:
	var w := T * 0.8
	var c := _iron()
	draw_rect(Rect2(cx - w * 0.5, y0, w, y1 - y0), c.darkened(0.15))
	draw_rect(Rect2(cx - w * 0.5, y0, w * 0.2, y1 - y0), c)          # the flanges
	draw_rect(Rect2(cx + w * 0.3, y0, w * 0.2, y1 - y0), c.darkened(0.3))
	draw_rect(Rect2(cx - w * 0.5, y0, 3.0, y1 - y0), Color(_light, 0.3))
	var y := y0 + T * 0.4
	while y < y1 - T * 0.3:
		draw_circle(Vector2(cx - w * 0.4, y), 3.5, Color(INK, 0.75))
		draw_circle(Vector2(cx + w * 0.4, y), 3.5, Color(INK, 0.75))
		y += T * 0.45
	draw_rect(Rect2(cx - w * 0.5, y0, w, y1 - y0), Color(INK, 0.9), false, 3.0)
	for g in [-1.0, 1.0]:   # gusset plates where the column meets the truss
		var gp := PackedVector2Array([Vector2(cx + g * w * 0.5, y0 + T * 2.0), Vector2(cx + g * w * 1.4, y0 + T * 2.0), Vector2(cx + g * w * 0.5, y0 + T * 3.0)])
		draw_colored_polygon(gp, c)
		draw_polyline(gp + PackedVector2Array([gp[0]]), Color(INK, 0.9), 2.0, true)
	draw_rect(Rect2(cx - w * 0.8, y1 - T * 0.25, w * 1.6, T * 0.25), c.darkened(0.1))
	draw_rect(Rect2(cx - w * 0.8, y1 - T * 0.25, w * 1.6, T * 0.25), Color(INK, 0.9), false, 2.5)


# --- branch: trunks that grew into the shape of a hall ---------------------------------------------

func _leafc() -> Color:
	return _stone.lerp(_light, 0.3).darkened(0.25)


func _bloom() -> Color:
	return Color(0.95, 0.66, 0.74) if region == "garden" else _light


func _bay_branch(x0: float, x1: float, y0: float, y1: float, r: RandomNumberGenerator) -> void:
	var g := _geo(x0, x1, y0, y1)
	var cx := (g[0] + g[1]) * 0.5
	var apex := Vector2(cx, g[4])
	var bark := _stone.lerp(Color(0.2, 0.14, 0.1), 0.35)
	# the canopy along the top: a dark band with a scalloped lower edge of leaves
	draw_rect(Rect2(x0, y0, x1 - x0, T * 0.7), Color(_leafc().darkened(0.45), 0.95))
	var lx := x0
	while lx < x1:
		draw_circle(Vector2(lx, y0 + T * 0.7), r.randf_range(T * 0.25, T * 0.45), Color(_leafc().darkened(0.45), 0.95))
		lx += T * 0.45
	for side in [-1.0, 1.0]:   # two boughs that bend toward each other and meet at the apex
		var foot := Vector2(cx + side * (g[1] - g[0]) * 0.5, g[2] + T * 0.6)
		var ctrl := Vector2(foot.x, g[4] - T * 0.1)
		var pts := PackedVector2Array()
		for k in range(17):
			var t := float(k) / 16.0
			pts.append(foot.lerp(ctrl, t).lerp(ctrl.lerp(apex, t), t))
		draw_polyline(pts, Color(INK, 0.9), T * 0.3, true)
		draw_polyline(pts, bark, T * 0.22, true)
		draw_polyline(pts, Color(_light, 0.18), 3.0, true)
		for k in range(2, pts.size(), 2):
			var p := pts[k]
			var n := (pts[k] - pts[k - 1]).normalized().orthogonal()
			_leaf(p + n * T * 0.16, n.angle() + r.randf_range(-0.5, 0.5), r.randf_range(14.0, 22.0), _leafc())
			if r.randf() < 0.3:
				draw_circle(p - n * T * 0.12, 6.0, Color(_bloom(), 0.85))
	# vines hanging into the opening
	for i in range(r.randi_range(1, 3)):
		var vx := lerpf(g[0], g[1], r.randf_range(0.2, 0.8))
		var vy := g[4] + T * 0.4 + absf(vx - cx) * 0.6
		var vlen := r.randf_range(T * 1.5, T * 4.0)
		var vine := PackedVector2Array()
		for k in range(13):
			var t := float(k) / 12.0
			vine.append(Vector2(vx + sin(t * 7.0 + i) * 6.0, vy + t * vlen))
		draw_polyline(vine, Color(_leafc().darkened(0.2), 0.9), 3.0, true)
		for k in range(1, vine.size(), 2):
			_leaf(vine[k], (PI * 0.25) if k % 4 == 1 else (PI * 0.75), 10.0, _leafc())
		draw_circle(vine[vine.size() - 1], 5.0, Color(_bloom(), 0.85))


func _leaf(at: Vector2, ang: float, size: float, col: Color) -> void:
	var d := Vector2.from_angle(ang)
	var o := d.orthogonal()
	var lf := PackedVector2Array([at, at + d * size * 0.5 + o * size * 0.3, at + d * size, at + d * size * 0.5 - o * size * 0.3])
	draw_colored_polygon(lf, col)
	draw_line(at, at + d * size, Color(INK, 0.5), 1.5)


func _column_trunk(cx: float, y0: float, y1: float, r: RandomNumberGenerator) -> void:
	var bark := _stone.lerp(Color(0.2, 0.14, 0.1), 0.35)
	var ph := r.randf() * TAU
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in range(25):
		var t := float(k) / 24.0
		var y := lerpf(y0, y1, t)
		var hw := T * 0.32 + maxf(0.0, t - 0.82) / 0.18 * T * 0.45 + maxf(0.0, 0.12 - t) / 0.12 * T * 0.3
		var sway := sin(t * 5.0 + ph) * T * 0.14
		left.append(Vector2(cx + sway - hw, y))
		right.append(Vector2(cx + sway + hw, y))
	var poly := PackedVector2Array(left)
	for k in range(right.size() - 1, -1, -1):
		poly.append(right[k])
	if Geometry2D.triangulate_polygon(poly).size() > 0:
		draw_colored_polygon(poly, bark)
	draw_polyline(left, Color(_light, 0.2), 4.0, true)
	for k in range(3):   # bark grain that follows the twist
		var grain := PackedVector2Array()
		for j in range(left.size()):
			grain.append(left[j].lerp(right[j], 0.3 + k * 0.2))
		draw_polyline(grain, Color(INK, 0.35), 2.0, true)
	draw_polyline(poly + PackedVector2Array([poly[0]]), Color(INK, 0.9), 3.0, true)


# --- curtain: a stage, gilded pilasters, a scalloped valance and tied-back drapes -----------------

func _bay_curtain(x0: float, x1: float, y0: float, y1: float, r: RandomNumberGenerator) -> void:
	var red := Color(0.42, 0.07, 0.1).lerp(_stone, 0.3)
	var gold := LAMP.darkened(0.35)
	var a0 := x0 + T * 0.45
	var a1 := x1 - T * 0.45
	var w := a1 - a0
	var top := y0 + T * 0.9
	var tie := lerpf(top, y1, 0.55)
	for side in [-1.0, 1.0]:   # the drapes, gathered at a gold tie
		var e := a0 if side < 0.0 else a1
		var s := 1.0 if side < 0.0 else -1.0
		var d := PackedVector2Array([Vector2(e, top), Vector2(e + s * w * 0.3, top)])
		for k in range(1, 9):
			var t := float(k) / 8.0
			d.append(Vector2(e + s * lerpf(w * 0.3, w * 0.1, sin(t * PI * 0.5)), lerpf(top, tie, t)))
		for k in range(1, 9):
			var t := float(k) / 8.0
			d.append(Vector2(e + s * lerpf(w * 0.1, w * 0.26, t * t), lerpf(tie, y1, t)))
		d.append(Vector2(e, y1))
		if Geometry2D.triangulate_polygon(d).size() > 0:
			draw_colored_polygon(d, red)
		for k in range(1, 4):   # folds
			var f := float(k) / 4.0
			draw_polyline(PackedVector2Array([Vector2(e + s * w * 0.3 * f, top), Vector2(e + s * w * 0.1 * f, tie), Vector2(e + s * w * 0.26 * f, y1)]), Color(INK, 0.4), 3.0, true)
		draw_polyline(d + PackedVector2Array([d[0]]), Color(INK, 0.85), 2.5, true)
		draw_circle(Vector2(e + s * w * 0.1, tie), 9.0, gold)
		draw_line(Vector2(e + s * w * 0.1, tie), Vector2(e + s * w * 0.1, tie + T * 0.5), gold, 4.0)
	# the valance: straight along the top, scalloped below, a gold fringe
	var val := PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0)])
	var m := maxi(2, int((x1 - x0) / (T * 1.3)))
	var fringe := PackedVector2Array()
	for k in range(m * 8 + 1):
		var t := float(k) / float(m * 8)
		var p := Vector2(lerpf(x1, x0, t), y0 + T * 0.9 + sin(fmod(t * m, 1.0) * PI) * T * 0.4)
		val.append(p)
		fringe.append(p)
	draw_colored_polygon(val, red.darkened(0.15))
	draw_polyline(fringe, gold, 5.0, true)
	draw_polyline(fringe, Color(INK, 0.6), 1.5, true)
	draw_rect(Rect2(x0, y0, x1 - x0, T * 0.3), Color(INK, 0.5))
	if r.randf() < 0.4:
		_lantern((a0 + a1) * 0.5, y0 + T * 1.2, y0 + r.randf_range(T * 2.2, T * 3.4))


func _column_pilaster(cx: float, y0: float, y1: float) -> void:
	var w := T * 0.8
	var gold := LAMP.darkened(0.35)
	var wood := _stone.lerp(Color(0.18, 0.08, 0.08), 0.4)
	draw_rect(Rect2(cx - w * 0.5, y0, w, y1 - y0), wood)
	draw_rect(Rect2(cx - w * 0.3, y0 + T * 0.6, w * 0.6, y1 - y0 - T * 1.2), Color(gold, 0.6), false, 2.5)   # gilt panel
	draw_line(Vector2(cx - w * 0.5 + 4.0, y0), Vector2(cx - w * 0.5 + 4.0, y1), Color(gold, 0.5), 2.0)
	draw_rect(Rect2(cx - w * 0.5, y0, w, y1 - y0), Color(INK, 0.9), false, 3.0)
	for b in [Rect2(cx - w * 0.7, y0, w * 1.4, T * 0.3), Rect2(cx - w * 0.7, y1 - T * 0.35, w * 1.4, T * 0.35)]:
		draw_rect(b, gold.darkened(0.2))
		draw_rect(b, Color(INK, 0.9), false, 2.5)


# --- glass: the arches glazed with leaded panes, some cracked ---------------------------------------

func _glaze(x0: float, x1: float, y0: float, y1: float, r: RandomNumberGenerator) -> void:
	var g := _geo(x0, x1, y0, y1)
	var a0 := g[0]
	var a1 := g[1]
	var w := a1 - a0
	var pane := _pointed(a0, a1, g[2], g[3], 0.0)
	pane.append(Vector2(a1, y1))
	pane.append(Vector2(a0, y1))
	if Geometry2D.triangulate_polygon(pane).size() > 0:
		draw_colored_polygon(pane, Color(_light, 0.1))
	for k in range(1, 4):   # mullions, cut where they meet the arch
		var x := lerpf(a0, a1, float(k) / 4.0)
		var c := a1 if x < (a0 + a1) * 0.5 else a0
		var yt := g[2] - sqrt(maxf(w * w - (x - c) * (x - c), 0.0)) * g[3]
		draw_line(Vector2(x, yt), Vector2(x, y1), Color(INK, 0.75), 3.0)
	var y := g[2]
	while y < y1 - T * 0.5:
		draw_line(Vector2(a0, y), Vector2(a1, y), Color(INK, 0.6), 2.5)
		y += T * 1.2
	for k in range(3):   # a few panes catch the light
		var px := lerpf(a0, a1, r.randf_range(0.1, 0.8))
		var py := r.randf_range(g[2], y1 - T)
		draw_line(Vector2(px, py + T * 0.5), Vector2(px + T * 0.4, py), Color(_light, 0.35), 3.0)
	if r.randf() < 0.6:   # a crack spreading from one point
		var o := Vector2(lerpf(a0, a1, r.randf_range(0.2, 0.8)), r.randf_range(g[2], lerpf(g[2], y1, 0.6)))
		for k in range(5):
			var ang := r.randf() * TAU
			draw_polyline(PackedVector2Array([o, o + Vector2.from_angle(ang) * T * 0.4, o + Vector2.from_angle(ang + 0.3) * T * 0.9]), Color(_light, 0.5), 1.5, true)


# --- ruin: columns snapped off, arches fallen, rubble at the foot --------------------------------

func _break_top(cx: float, y0: float, y1: float, r: RandomNumberGenerator) -> void:
	var w := T * 0.9
	var jag := PackedVector2Array([Vector2(cx - w * 0.5, y0 + 2.0)])
	for k in range(1, 6):
		jag.append(Vector2(cx - w * 0.5 + w * k / 6.0, y0 - r.randf_range(4.0, T * 0.45)))
	jag.append(Vector2(cx + w * 0.5, y0 + 2.0))
	draw_colored_polygon(jag, _stone.darkened(0.2))
	draw_polyline(jag, Color(INK, 0.9), 2.5, true)
	for k in range(r.randi_range(2, 4)):   # the fallen pieces
		var bx := cx + r.randf_range(-T * 1.6, T * 1.6)
		var bs := r.randf_range(T * 0.25, T * 0.5)
		var rot := r.randf_range(-0.6, 0.6)
		var c := Vector2(bx, y1 - bs * 0.5)
		var blk := PackedVector2Array()
		for v in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			blk.append(c + (v * bs * 0.5).rotated(rot))
		draw_colored_polygon(blk, _stone.lightened(0.05))
		draw_polyline(blk + PackedVector2Array([blk[0]]), Color(INK, 0.9), 2.0, true)


# --- sketch: the world still a draft, only pencil construction lines -------------------------------

func _pencil(pts: PackedVector2Array, width: float, alpha: float) -> void:
	var g := Color(0.16, 0.16, 0.2) if region == "draft" or region == "edge" else INK
	draw_polyline(pts, Color(g, alpha), width, true)
	var o := PackedVector2Array()
	for p in pts:
		o.append(p + Vector2(1.5, -1.0))
	draw_polyline(o, Color(g, alpha * 0.5), width * 0.7, true)


func _bay_sketch(x0: float, x1: float, y0: float, y1: float, r: RandomNumberGenerator) -> void:
	var g := _geo(x0, x1, y0, y1)
	var arch := _pointed(g[0], g[1], g[2], g[3], 0.0)
	if r.randf() < 0.35:   # an arch left half drawn
		arch = arch.slice(0, 14)
	_pencil(arch, 2.5, 0.7)
	if r.randf() < 0.6:
		_pencil(_pointed(g[0], g[1], g[2], g[3], T * 0.4), 1.5, 0.45)
	for c in [g[0], g[1]]:   # the compass points the arch was struck from
		draw_arc(Vector2(float(c), g[2]), 7.0, 0, TAU, 12, Color(0.16, 0.16, 0.2, 0.5), 1.5)
		_pencil(PackedVector2Array([Vector2(float(c) - T * 0.3, g[2]), Vector2(float(c) + T * 0.3, g[2])]), 1.0, 0.4)


func _column_sketch(cx: float, y0: float, y1: float, r: RandomNumberGenerator) -> void:
	var w := T * 0.9
	for sx in [-0.5, 0.5]:   # the two edges, run past the ends like construction lines
		_pencil(PackedVector2Array([Vector2(cx + w * sx + r.randf_range(-2.0, 2.0), y0 - T * 0.5), Vector2(cx + w * sx, y1 + T * 0.2)]), 2.0, 0.65)
	var y := r.randf_range(y0, lerpf(y0, y1, 0.5))
	var y_end := minf(y1, y + r.randf_range(T * 2.0, T * 5.0))
	while y < y_end:   # a patch of shading hatched on the shadow side
		_pencil(PackedVector2Array([Vector2(cx + w * 0.1, y + 14.0), Vector2(cx + w * 0.48, y)]), 1.2, 0.4)
		y += 11.0
	_pencil(PackedVector2Array([Vector2(cx - w * 0.75, y0 + T * 0.3), Vector2(cx + w * 0.75, y0 + T * 0.3)]), 1.5, 0.55)
	_pencil(PackedVector2Array([Vector2(cx - w * 0.8, y1 - T * 0.3), Vector2(cx + w * 0.8, y1 - T * 0.3)]), 1.5, 0.55)
