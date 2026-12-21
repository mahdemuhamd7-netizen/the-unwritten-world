class_name MeshBatch
extends RefCounted
## Many shapes as one mesh, one draw call (godot-optimization skill: every draw_colored_polygon,
## draw_polyline, draw_line, draw_circle and draw_arc is a draw call of its own, frame after frame;
## a room drew 2000 to 6800 of them a frame). Shapes are collected with a colour per vertex, and
## optionally texture coordinates, then drawn with one draw_mesh. A batch for a texture holds only
## shapes of that texture. Order inside a batch is the order shapes were added.
##
## Kept drawings call flush() once from _draw. Drawings redrawn every frame call begin() at the top
## of _draw and flush() at the end: the same ArrayMesh is refilled, so nothing piles up.
## Lines are quads with mitred joints; an antialiased line gets a soft feather, as the engine's do.

var ci: CanvasItem
var texture: Texture2D
var _v := PackedVector2Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _i := PackedInt32Array()
var _mesh: ArrayMesh
var _kept: Array[ArrayMesh] = []


func _init(on: CanvasItem, tex: Texture2D = null) -> void:
	ci = on
	texture = tex


func begin() -> void:
	_v.clear()
	_c.clear()
	_uv.clear()
	_i.clear()


func is_empty() -> bool:
	return _i.is_empty()


## A simple polygon in one colour (draw_colored_polygon); uvs given for a textured batch.
func poly(pts: PackedVector2Array, col: Color, uvs := PackedVector2Array()) -> void:
	var idx := Geometry2D.triangulate_polygon(pts)
	if idx.is_empty():
		return
	var base := _v.size()
	_v.append_array(pts)
	for k in pts.size():
		_c.append(col)
	if texture != null:
		_uv.append_array(uvs if uvs.size() == pts.size() else pts)
	for j in idx:
		_i.append(base + j)


## A convex quad or triangle without triangulation (cheap, for per-frame use).
func convex(pts: PackedVector2Array, col: Color, uvs := PackedVector2Array()) -> void:
	var n := pts.size()
	if n < 3:
		return
	var base := _v.size()
	_v.append_array(pts)
	for k in n:
		_c.append(col)
	if texture != null:
		_uv.append_array(uvs if uvs.size() == n else pts)
	for k in range(1, n - 1):
		_i.append_array(PackedInt32Array([base, base + k, base + k + 1]))


func rect(r: Rect2, col: Color) -> void:
	convex(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), col)


## draw_rect's outline (filled = false): four pieces meeting at mitred corners, none overlapping.
func rect_line(r: Rect2, col: Color, width: float) -> void:
	var hw := width * 0.5
	rect(Rect2(r.position.x - hw, r.position.y - hw, r.size.x + width, width), col)
	rect(Rect2(r.position.x - hw, r.end.y - hw, r.size.x + width, width), col)
	rect(Rect2(r.position.x - hw, r.position.y + hw, width, r.size.y - width), col)
	rect(Rect2(r.end.x - hw, r.position.y + hw, width, r.size.y - width), col)


## draw_circle's disc, with fewer sides for small ones.
func disc(at: Vector2, r: float, col: Color, sides := 0) -> void:
	if r <= 0.0:
		return
	var n := sides if sides > 0 else 64   # the engine's draw_circle is a 64-sided fan
	var pts := PackedVector2Array()
	pts.resize(n)
	for k in n:
		pts[k] = at + Vector2(cos(TAU * k / n), sin(TAU * k / n)) * r
	convex(pts, col)


## Four points, a colour each (a feather edge fades to alpha 0).
func quad4(a: Vector2, b: Vector2, c: Vector2, d: Vector2, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	var base := _v.size()
	_v.append(a); _v.append(b); _v.append(c); _v.append(d)
	_c.append(ca); _c.append(cb); _c.append(cc); _c.append(cd)
	if texture != null:
		_uv.append(a); _uv.append(b); _uv.append(c); _uv.append(d)
	_i.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))


## draw_line's thick line as one quad; [param aa] adds the engine's soft feather on both sides.
func line(a: Vector2, b: Vector2, col: Color, width: float, aa := false) -> void:
	polyline(PackedVector2Array([a, b]), col, width, aa)


## A strip between two point rows (left[i] faces right[i]): a tapered root, a ribbon.
func strip(left: PackedVector2Array, right: PackedVector2Array, col: Color) -> void:
	for i in range(mini(left.size(), right.size()) - 1):
		quad4(left[i], left[i + 1], right[i + 1], right[i], col, col, col, col)


const FEATHER := 1.0   ## how far an antialiased line's soft edge reaches past its width

## draw_polyline's line: a quad a piece between mitred joints, square ends; [param aa] adds a
## feather that fades to clear, as the engine's antialiased lines do.
func polyline(pts: PackedVector2Array, col: Color, width: float, aa := false) -> void:
	var n := pts.size()
	if n < 2:
		return
	var hw := width * 0.5
	var clear := Color(col, 0.0)
	var pl := Vector2.ZERO
	var pr := Vector2.ZERO
	var plf := Vector2.ZERO
	var prf := Vector2.ZERO
	for i in n:
		var dir: Vector2
		var scale := 1.0
		if i == 0:
			dir = (pts[1] - pts[0]).normalized().orthogonal()
		elif i == n - 1:
			dir = (pts[i] - pts[i - 1]).normalized().orthogonal()
		else:
			var na := (pts[i] - pts[i - 1]).normalized().orthogonal()
			dir = (na + (pts[i + 1] - pts[i]).normalized().orthogonal()).normalized()
			scale = 1.0 / maxf(0.25, dir.dot(na))
		var l := pts[i] + dir * hw * scale
		var r := pts[i] - dir * hw * scale
		var lf := pts[i] + dir * (hw + FEATHER) * scale
		var rf := pts[i] - dir * (hw + FEATHER) * scale
		if i > 0:
			quad4(pl, l, r, pr, col, col, col, col)
			if aa:
				quad4(plf, lf, l, pl, clear, clear, col, col)
				quad4(pr, r, rf, prf, col, col, clear, clear)
		pl = l; pr = r; plf = lf; prf = rf


## draw_arc's line.
func arc(at: Vector2, r: float, a0: float, a1: float, points: int, col: Color, width: float, aa := false) -> void:
	var pts := PackedVector2Array()
	for i in points:
		var t := a0 + (a1 - a0) * float(i) / float(maxi(points - 1, 1))
		pts.append(at + Vector2(cos(t), sin(t)) * r)
	polyline(pts, col, width, aa)


## Draws what was collected as one mesh. For a redrawn-every-frame batch the same mesh is refilled.
func flush(keep_one := false) -> void:
	if _i.is_empty():
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_COLOR] = _c
	if texture != null:
		arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_INDEX] = _i
	var mesh: ArrayMesh
	if keep_one:
		if _mesh == null:
			_mesh = ArrayMesh.new()
		_mesh.clear_surfaces()
		mesh = _mesh
	else:
		mesh = ArrayMesh.new()
		_kept.append(mesh)   # the canvas holds only the mesh's id: keep it alive with the node
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ci.draw_mesh(mesh, texture)
	begin()
