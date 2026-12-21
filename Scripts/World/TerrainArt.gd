class_name TerrainArt
extends Node2D
## Draws the room's rock once (it never changes): every solid as one hand-cut shape instead of a box.
## Exposed faces get a wavering ink outline, rounded outer corners, a lit lip on top, hanging roots
## and drips under ceilings, and the stone fades into deep ink away from the open air, so the wall
## texture never reads as a grid of squares. Faces that touch another solid stay straight and unlit,
## so neighbouring solids join without seams.

const STEP := 22.0         ## spacing of outline points along an exposed face
const WOBBLE := 5.0        ## how far an exposed face wavers in and out
const CORNER := 20.0       ## radius of an exposed outer corner
const INK := Color(0.035, 0.025, 0.06)
const DEPTH_NEAR := 10.0   ## the rock is fully lit this close to the air
const DEPTH_FAR := 200.0   ## ...and sinks to DEPTH_MAX this deep
const DEPTH_MAX := 0.88

var solids: Array[Rect2] = []
var shafts: Array[Rect2] = []   ## passages beyond ceiling and floor openings
var wall: Texture2D
var edge: Texture2D
var roots: HangingRoots
var _shade_rect := Rect2()
var _shade: Texture2D
const SHADE_CELL := 8.0   ## size of one cell of the depth map (doubled in vast rooms to keep loading quick)
var _cell := SHADE_CELL


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	show_behind_parent = true



## Smooth wobble that depends only on the world position along a face, so two pieces of the same
## face (or the same face drawn twice) always agree.
## The walkable tops that are open to the air, inside [param bounds] (room space): {y, x0, x1}.
func open_tops(bounds: Rect2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in solids:
		if r.position.y < bounds.position.y + 4.0 or r.position.y > bounds.end.y - 4.0:
			continue
		for p in _open_parts(r, "top"):
			var x0 := maxf(p.x, bounds.position.x)
			var x1 := minf(p.y, bounds.end.x)
			if x1 - x0 > 40.0:
				out.append({"y": r.position.y, "x0": x0, "x1": x1})
	return out


func _wob(t: float, salt: float) -> float:
	return sin(t * 0.031 + salt) * 0.55 + sin(t * 0.087 + salt * 2.3) * 0.3 + sin(t * 0.19 + salt * 0.7) * 0.15


## Parts of [param r]'s face on [param side] that are open to the air (not covered by another solid).
func _open_parts(r: Rect2, side: String) -> Array[Vector2]:
	var probe: Rect2
	match side:
		"top": probe = Rect2(r.position.x, r.position.y - 3.0, r.size.x, 2.0)
		"bottom": probe = Rect2(r.position.x, r.end.y + 1.0, r.size.x, 2.0)
		"left": probe = Rect2(r.position.x - 3.0, r.position.y, 2.0, r.size.y)
		_: probe = Rect2(r.end.x + 1.0, r.position.y, 2.0, r.size.y)
	var horiz := side == "top" or side == "bottom"
	var parts: Array[Vector2] = [Vector2(probe.position.x, probe.end.x) if horiz else Vector2(probe.position.y, probe.end.y)]
	for o in solids:
		if o == r or not o.intersects(probe):
			continue
		var c := Vector2(o.position.x, o.end.x) if horiz else Vector2(o.position.y, o.end.y)
		var next: Array[Vector2] = []
		for p in parts:
			if c.y <= p.x or c.x >= p.y:
				next.append(p)
				continue
			if c.x > p.x:
				next.append(Vector2(p.x, c.x))
			if c.y < p.y:
				next.append(Vector2(c.y, p.y))
		parts = next
	var out: Array[Vector2] = []
	for p in parts:
		if p.y - p.x > 4.0:
			out.append(p)
	return out


func _fully_open(r: Rect2, side: String) -> bool:
	var parts := _open_parts(r, side)
	if parts.size() != 1:
		return false
	var full := r.size.x if side == "top" or side == "bottom" else r.size.y
	return parts[0].y - parts[0].x >= full - 1.0


## Points along one face from [param a] to [param b]. Open stretches waver outward/inward.
func _face(a: Vector2, b: Vector2, out_dir: Vector2, open: Array[Vector2], horiz: bool) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var length := a.distance_to(b)
	var n := maxi(1, int(ceil(length / STEP)))
	var salt := (a.y if horiz else a.x) * 0.013
	for i in range(n):
		var p := a.lerp(b, float(i) / float(n))
		var t := p.x if horiz else p.y
		var w := 0.0
		for o in open:
			if t > o.x + 2.0 and t < o.y - 2.0:
				var fade := clampf(minf(t - o.x, o.y - t) / 30.0, 0.0, 1.0)
				w = _wob(t, salt) * WOBBLE * fade
		pts.append(p + out_dir * w)
	return pts


## The outline of one solid, clockwise from its top-left, with rounded outer corners where both
## faces of the corner are open.
func _outline(r: Rect2) -> Dictionary:
	var open := {}
	for s in ["top", "right", "bottom", "left"]:
		open[s] = _open_parts(r, s)
	var rad := minf(CORNER, minf(r.size.x, r.size.y) * 0.3)
	var round_tl := _corner_open(r, "top", "left")
	var round_tr := _corner_open(r, "top", "right")
	var round_br := _corner_open(r, "bottom", "right")
	var round_bl := _corner_open(r, "bottom", "left")
	var tl := r.position
	var tr := Vector2(r.end.x, r.position.y)
	var br := r.end
	var bl := Vector2(r.position.x, r.end.y)
	var pts := PackedVector2Array()
	pts.append_array(_face(tl + Vector2(rad if round_tl else 0.0, 0), tr - Vector2(rad if round_tr else 0.0, 0), Vector2.UP, open["top"], true))
	if round_tr:
		pts.append_array(_arc(tr + Vector2(-rad, rad), rad, -PI * 0.5, 0.0))
	pts.append_array(_face(tr + Vector2(0, rad if round_tr else 0.0), br - Vector2(0, rad if round_br else 0.0), Vector2.RIGHT, open["right"], false))
	if round_br:
		pts.append_array(_arc(br + Vector2(-rad, -rad), rad, 0.0, PI * 0.5))
	pts.append_array(_face(br - Vector2(rad if round_br else 0.0, 0), bl + Vector2(rad if round_bl else 0.0, 0), Vector2.DOWN, open["bottom"], true))
	if round_bl:
		pts.append_array(_arc(bl + Vector2(rad, -rad), rad, PI * 0.5, PI))
	pts.append_array(_face(bl - Vector2(0, rad if round_bl else 0.0), tl + Vector2(0, rad if round_tl else 0.0), Vector2.LEFT, open["left"], false))
	if round_tl:
		pts.append_array(_arc(tl + Vector2(rad, rad), rad, PI, PI * 1.5))
	return {"points": pts, "open": open}


func _corner_open(r: Rect2, a: String, b: String) -> bool:
	# a corner is rounded only when the air reaches it from both sides
	var pa := _open_parts(r, a)
	var pb := _open_parts(r, b)
	var ca := r.position.x if b == "left" else r.end.x
	var cb := r.position.y if a == "top" else r.end.y
	var hit_a := false
	for p in pa:
		if absf(p.x - ca) < 2.0 or absf(p.y - ca) < 2.0:
			hit_a = true
	var hit_b := false
	for p in pb:
		if absf(p.x - cb) < 2.0 or absf(p.y - cb) < 2.0:
			hit_b = true
	return hit_a and hit_b


func _arc(c: Vector2, rad: float, a0: float, a1: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(5):
		var a := lerpf(a0, a1, float(i) / 4.0)
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	return pts


func _uvs(pts: PackedVector2Array, size: Vector2) -> PackedVector2Array:
	var uv := PackedVector2Array()
	for p in pts:
		uv.append(p / size)
	return uv


## Batched (godot-optimization): every wall shape, outline, lip and edge strip used to be a draw
## call of its own, 1600 to 2900 a frame in a room. Now the walls are one mesh, the shading one
## texture, the ink and light one mesh and the parchment edges one mesh, drawn once and kept.
var _walls: MeshBatch
var _lines: MeshBatch
var _edges: MeshBatch


func _draw() -> void:
	if wall == null:
		return
	var tsize := wall.get_size()
	_draw_shafts(tsize)
	_walls = MeshBatch.new(self, wall)
	_lines = MeshBatch.new(self)
	_edges = MeshBatch.new(self, edge)
	var shapes: Array[Dictionary] = []
	var holes: Array[Rect2] = []
	for r in solids:
		var o := _outline(r)
		o["rect"] = r
		shapes.append(o)
		var pts: PackedVector2Array = o["points"]
		if Geometry2D.triangulate_polygon(pts).is_empty():
			holes.append(r)   # never leave a hole if a shape cannot be cut
		else:
			_walls.poly(pts, Color.WHITE, _uvs(pts, tsize))
	_walls.flush()
	for r in holes:
		draw_texture_rect(wall, r, true)
	# depth: the stone sinks into ink away from the open air, measured over all solids at once so
	# overlapping solids never stack their shading into dark seams
	_shade = _depth_texture()   # kept on the node: the canvas only holds the texture's id
	if _shade != null:
		draw_texture_rect(_shade, _shade_rect, false)
	for s in shapes:
		_draw_faces(s)
		_dress_floating(s["rect"])
	_lines.flush()
	_edges.flush()


func _draw_faces(s: Dictionary) -> void:
	var r: Rect2 = s["rect"]
	var open: Dictionary = s["open"]
	var pts: PackedVector2Array = s["points"]
	# ink outline only along open air; shared faces stay invisible
	var run := PackedVector2Array()
	var n := pts.size()
	for i in range(n + 1):
		var p := pts[i % n]
		if _on_open_face(p, r, open):
			run.append(p)
		else:
			if run.size() > 1:
				_lines.polyline(run, INK, 5.0, true)
			run = PackedVector2Array()
	if run.size() > 1:
		_lines.polyline(run, INK, 5.0, true)
	# walkable tops: a lit lip and the torn parchment edge, following the wavering line
	for p in open["top"]:
		var top := _strip(pts, r, "top", p as Vector2)
		if top.size() < 2:
			continue
		var lip := PackedVector2Array()
		for q in top:
			lip.append(q + Vector2(0, 7))
		_lines.polyline(lip, Color(1.0, 0.95, 0.8, 0.22), 6.0, true)
		if edge != null:
			_edge_strip(top)
	# open sides: a cool rim of reflected light
	for side in ["left", "right"]:
		for p in open[side]:
			var x := r.position.x + 6.0 if side == "left" else r.end.x - 6.0
			_lines.line(Vector2(x, (p as Vector2).x + 12.0), Vector2(x, (p as Vector2).y - 12.0), Color(0.7, 0.8, 1.0, 0.08), 8.0)


## One soft map of how deep each point lies inside the rock: a chamfer distance from the nearest
## open air, eased from DEPTH_NEAR to DEPTH_FAR. Everything outside the solids' bounds counts as rock.
## The shading never changes for a room, so it is worked out once, ahead of time, by
## Tests/BakeShade.tscn into Assets/Shade (named by the room's rock, so a changed room is never
## shaded with an old picture), and only worked out here when no baked picture fits.
## (Dec 21: working it out cost a quarter second each time the hero entered a room.)
const SHADE_DIR := "res://Assets/Shade/"


func _depth_texture() -> Texture2D:
	if solids.is_empty():
		return null
	var baked := SHADE_DIR + shade_key() + ".png"
	if ResourceLoader.exists(baked):
		var t := load(baked) as Texture2D
		var b := _shade_bounds()
		if t != null and t.get_size() == Vector2(b.size / _cell).ceil():
			_shade_rect = Rect2(b.position, t.get_size() * _cell)
			return t
	var img := depth_image()
	return ImageTexture.create_from_image(img) if img != null else null


## A name for this rock and its shading rules: any change gives a new name.
func shade_key() -> String:
	var parts := PackedStringArray([str(DEPTH_NEAR), str(DEPTH_FAR), str(DEPTH_MAX), str(SHADE_CELL), str(INK)])
	for r in solids:
		parts.append("%d,%d,%d,%d" % [int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)])
	return ";".join(parts).md5_text()


## The area the depth map covers, and its cell size (sets _cell).
func _shade_bounds() -> Rect2:
	var bounds := solids[0]
	for r in solids:
		bounds = bounds.merge(r)
	bounds = bounds.grow(DEPTH_FAR + 14.0)
	_cell = SHADE_CELL if bounds.get_area() / (SHADE_CELL * SHADE_CELL) < 160000.0 else SHADE_CELL * 2.0
	return bounds


func depth_image() -> Image:
	if solids.is_empty():
		return null
	var bounds := solids[0]
	for r in solids:
		bounds = bounds.merge(r)
	var pad := DEPTH_FAR + 14.0
	bounds = bounds.grow(pad)
	_cell = SHADE_CELL if bounds.get_area() / (SHADE_CELL * SHADE_CELL) < 160000.0 else SHADE_CELL * 2.0
	var w := int(ceil(bounds.size.x / _cell))
	var h := int(ceil(bounds.size.y / _cell))
	var big := 1.0e9
	var dist := PackedFloat32Array()
	dist.resize(w * h)
	dist.fill(big)
	var inner := bounds.grow(-pad)
	_fill(dist, w, h, bounds, inner, 0.0)   # the room's air...
	for r in solids:
		_fill(dist, w, h, bounds, r, big)   # ...minus its rock
	var d1 := _cell
	var d2 := _cell * 1.4142
	for y in range(h):
		for x in range(w):
			var i := y * w + x
			var v := dist[i]
			if x > 0: v = minf(v, dist[i - 1] + d1)
			if y > 0:
				v = minf(v, dist[i - w] + d1)
				if x > 0: v = minf(v, dist[i - w - 1] + d2)
				if x < w - 1: v = minf(v, dist[i - w + 1] + d2)
			dist[i] = v
	for y in range(h - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			var i := y * w + x
			var v := dist[i]
			if x < w - 1: v = minf(v, dist[i + 1] + d1)
			if y < h - 1:
				v = minf(v, dist[i + w] + d1)
				if x < w - 1: v = minf(v, dist[i + w + 1] + d2)
				if x > 0: v = minf(v, dist[i + w - 1] + d2)
			dist[i] = v
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var d := dist[y * w + x]
			# a smooth fall into ink (no steps, so no band can read as a line): the painted rock
			# shows in a band near the air and the heart of a mass is nearly solid ink
			var t := clampf((d - DEPTH_NEAR) / (DEPTH_FAR - DEPTH_NEAR), 0.0, 1.0)
			img.set_pixel(x, y, Color(INK, DEPTH_MAX * t * t * (3.0 - 2.0 * t)))
	_shade_rect = Rect2(bounds.position, Vector2(w, h) * _cell)
	return img


## Sets every depth-map cell whose centre lies inside [param r] to [param v].
func _fill(dist: PackedFloat32Array, w: int, h: int, bounds: Rect2, r: Rect2, v: float) -> void:
	var x0 := clampi(int(ceil((r.position.x - bounds.position.x) / _cell - 0.5)), 0, w)
	var x1 := clampi(int(ceil((r.end.x - bounds.position.x) / _cell - 0.5)), 0, w)
	var y0 := clampi(int(ceil((r.position.y - bounds.position.y) / _cell - 0.5)), 0, h)
	var y1 := clampi(int(ceil((r.end.y - bounds.position.y) / _cell - 0.5)), 0, h)
	for y in range(y0, y1):
		for x in range(x0, x1):
			dist[y * w + x] = v


func _on_open_face(p: Vector2, r: Rect2, open: Dictionary) -> bool:
	var tol := WOBBLE + 2.0
	if absf(p.y - r.position.y) <= tol and _in(p.x, open["top"]):
		return true
	if absf(p.y - r.end.y) <= tol and _in(p.x, open["bottom"]):
		return true
	if absf(p.x - r.position.x) <= tol and _in(p.y, open["left"]):
		return true
	if absf(p.x - r.end.x) <= tol and _in(p.y, open["right"]):
		return true
	# rounded corners sit between two open faces
	var near_x := absf(p.x - r.position.x) <= CORNER + 1.0 or absf(p.x - r.end.x) <= CORNER + 1.0
	var near_y := absf(p.y - r.position.y) <= CORNER + 1.0 or absf(p.y - r.end.y) <= CORNER + 1.0
	var inside_corner := p.x > r.position.x + 0.5 and p.x < r.end.x - 0.5 and p.y > r.position.y + 0.5 and p.y < r.end.y - 0.5
	return not inside_corner and near_x and near_y


func _in(t: float, parts: Array) -> bool:
	for q in parts:
		if t >= (q as Vector2).x - 1.0 and t <= (q as Vector2).y + 1.0:
			return true
	return false


func _strip(pts: PackedVector2Array, r: Rect2, side: String, part: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		if side == "top" and absf(p.y - r.position.y) <= WOBBLE + 1.0 and p.x >= part.x - 1.0 and p.x <= part.y + 1.0:
			out.append(p)
	return out


func _edge_strip(top: PackedVector2Array) -> void:
	var ew := edge.get_size().x
	for i in range(top.size() - 1):
		var a := top[i] + Vector2(0, -6)
		var b := top[i + 1] + Vector2(0, -6)
		var quad := PackedVector2Array([a, b, b + Vector2(0, 40), a + Vector2(0, 40)])
		var uv := PackedVector2Array([Vector2(a.x / ew, 0), Vector2(b.x / ew, 0), Vector2(b.x / ew, 1), Vector2(a.x / ew, 1)])
		_edges.convex(quad, Color.WHITE, uv)


## Ceiling growth: hanging roots and threads of ink, placed by world position so they never repeat
## in step with the wall texture. They live in HangingRoots, which sways them and lets the hero and
## his sword push them about; the rock itself is still drawn only once.
func grow_roots() -> void:
	if roots != null:
		return
	roots = HangingRoots.new()
	for r in solids:
		for part in _open_parts(r, "bottom"):
			var p := part as Vector2
			var x := p.x + 18.0
			while x < p.y - 18.0:
				var h := fposmod(sin(x * 12.9898) * 43758.5453, 1.0)
				var h2 := fposmod(sin(x * 78.233) * 12345.678, 1.0)
				if h > 0.22:
					roots.add_root(Vector2(x, r.end.y), h, h2)
				x += 22.0 + h * 46.0
	add_child(roots)


## The passage through a ceiling or floor opening: the same stone, set back and in shadow, with a
## thin fall of light from the far end, so the way on reads as a shaft and never as a flat box.
func _draw_shafts(tsize: Vector2) -> void:
	for sh in shafts:
		var up := sh.end.y <= 1.0   # above the room: light comes from the top
		draw_colored_polygon(PackedVector2Array([sh.position, Vector2(sh.end.x, sh.position.y), sh.end, Vector2(sh.position.x, sh.end.y)]),
			Color(0.55, 0.55, 0.65), _uvs(PackedVector2Array([sh.position, Vector2(sh.end.x, sh.position.y), sh.end, Vector2(sh.position.x, sh.end.y)]), tsize * 0.75), wall)
		var near_y := sh.end.y if up else sh.position.y
		var far_y := sh.position.y if up else sh.end.y
		var cols := PackedColorArray([Color(INK, 0.35), Color(INK, 0.35), Color(INK, 0.92), Color(INK, 0.92)])
		draw_polygon(PackedVector2Array([Vector2(sh.position.x, near_y), Vector2(sh.end.x, near_y), Vector2(sh.end.x, far_y), Vector2(sh.position.x, far_y)]), cols)
		if up:   # a thin fall of pale light down the middle of the shaft
			var cx := sh.get_center().x
			var w := sh.size.x * 0.22
			draw_polygon(PackedVector2Array([Vector2(cx - w * 0.4, far_y), Vector2(cx + w * 0.4, far_y), Vector2(cx + w, near_y), Vector2(cx - w, near_y)]),
				PackedColorArray([Color(1, 0.95, 0.8, 0.0), Color(1, 0.95, 0.8, 0.0), Color(1, 0.95, 0.8, 0.12), Color(1, 0.95, 0.8, 0.12)]))
		# set-back edges: the shaft walls are darker where they turn away
		draw_rect(Rect2(sh.position.x, sh.position.y, 14.0, sh.size.y), Color(INK, 0.6))
		draw_rect(Rect2(sh.end.x - 14.0, sh.position.y, 14.0, sh.size.y), Color(INK, 0.6))


## A ledge standing free in the air is never a plain slab (Dec 21, the owner: "the floating
## platforms are all the same rectangle"). By its position it is hung from the ceiling on chains,
## or a broken chunk of ground with its rock torn ragged underneath, or carried on two corbels.
## Only drawing: the ledge's own shape and footing stay exactly as they were.
func _dress_floating(r: Rect2) -> void:
	var T := WorldPhysics.TILE
	if r.size.y > T * 1.5 or r.size.x > T * 9.0:
		return
	for side in ["top", "bottom", "left", "right"]:
		if not _fully_open(r, side):
			return
	var h := fposmod(sin(r.position.x * 0.0173 + r.position.y * 0.0311) * 43758.5453, 1.0)
	var ceiling := INF
	for o in solids:
		if o.end.y <= r.position.y and o.position.x < r.position.x + 20.0 and o.end.x > r.end.x - 20.0:
			ceiling = minf(ceiling, r.position.y - o.end.y)
	if h < 0.4 and ceiling < T * 14.0:
		_chains(r, ceiling)
	elif h < 0.75:
		_torn_underside(r, h)
	else:
		_corbels(r)
		_torn_underside(r, h * 0.5)


func _chains(r: Rect2, up: float) -> void:
	for x in [r.position.x + 26.0, r.end.x - 26.0]:
		var y := r.position.y + 4.0
		var top := r.position.y - up
		var i := 0
		while y > top:   # oval links, every other one seen edge-on
			var c := Vector2(x, y - 9.0)
			if i % 2 == 0:
				var pts := PackedVector2Array()
				for k in range(13):
					var a := k * TAU / 12.0
					pts.append(c + Vector2(cos(a) * 5.0, sin(a) * 9.0))
				_lines.polyline(pts, INK, 3.5, true)
			else:
				_lines.line(c + Vector2(0, -9), c + Vector2(0, 9), INK, 4.0, true)
			y -= 14.0
			i += 1
		_lines.rect(Rect2(x - 10.0, r.position.y - 4.0, 20.0, 8.0), INK)   # the ring it hangs from
		_lines.line(Vector2(x - 8.0, r.position.y - 3.0), Vector2(x + 8.0, r.position.y - 3.0), Color(1.0, 0.95, 0.8, 0.25), 2.0)


func _torn_underside(r: Rect2, h: float) -> void:
	var y := r.end.y - 2.0
	var x := r.position.x + 10.0
	var k := 0
	while x < r.end.x - 14.0:   # rock and root torn out of the ground hang below the ledge
		var n := fposmod(sin(x * 0.091 + h * 17.0) * 9871.31, 1.0)
		var w := 18.0 + n * 26.0
		var depth := 10.0 + n * n * 46.0 * (1.0 - absf((x - r.get_center().x) / (r.size.x * 0.5)) * 0.6)
		var tip := Vector2(x + w * (0.35 + n * 0.3), y + depth)
		_lines.convex(PackedVector2Array([Vector2(x, y), Vector2(minf(x + w, r.end.x - 6.0), y), tip]), INK)
		if k % 2 == 0:
			_lines.line(Vector2(x + 3.0, y + 2.0), tip.lerp(Vector2(x + 3.0, y), 0.35), Color(1.0, 0.95, 0.8, 0.12), 2.0)
		x += w * (0.7 + n * 0.4)
		k += 1


func _corbels(r: Rect2) -> void:
	for x in [r.position.x + 34.0, r.end.x - 34.0]:
		var s := -1.0 if x < r.get_center().x else 1.0
		var y := r.end.y
		var pts := PackedVector2Array([Vector2(x - 22.0, y), Vector2(x + 22.0, y), Vector2(x + 14.0 * s * 0.0 + 10.0, y + 30.0),
			Vector2(x + 4.0, y + 58.0), Vector2(x - 6.0, y + 34.0)])
		_lines.poly(pts, INK)
		for i in range(3):   # the carved steps of the corbel
			var yy := y + 10.0 + i * 14.0
			_lines.line(Vector2(x - 18.0 + i * 5.0, yy), Vector2(x + 18.0 - i * 4.0, yy), Color(1.0, 0.95, 0.8, 0.14), 2.0)
