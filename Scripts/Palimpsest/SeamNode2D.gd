class_name SeamNode2D
extends Node2D
## A seam: a straight segment on the face of a solid surface (GDD section 4).
## origin = start point p, tangent t, outward normal n (into free space), length L.

const NORMALS := {"top": Vector2.UP, "bottom": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}

var seam_id := ""
var face := "top"
var length := 96.0
var origin := Vector2.ZERO
var normal := Vector2.UP
var tangent := Vector2.RIGHT
var owner_mode := "any"     ## "any", "player" (only the player may write here) or "boss"
var sealed := false         ## a wax seal: no relation may be written
var blocked := false        ## something solid covers it (e.g. a fallen shelf)
var _flash := 0.0
var _pulse := 0.0
var _batch: MeshBatch   ## the whole seam in one mesh a frame (it was a draw call per stitch)


## Tile coordinates of the solid tiles that own the face (same convention as tools/make_rooms.py).
func setup(p_id: String, p_face: String, tile_x: float, tile_y: float, tiles: float, p_owner := "any") -> void:
	seam_id = p_id
	face = p_face
	owner_mode = p_owner
	var T := WorldPhysics.TILE
	length = tiles * T
	normal = NORMALS[face]
	tangent = Vector2(-normal.y, normal.x)
	match face:
		"top":
			origin = Vector2(tile_x * T, tile_y * T)
		"bottom":
			origin = Vector2((tile_x + tiles) * T, (tile_y + 1.0) * T)
		"left":
			origin = Vector2(tile_x * T, (tile_y + tiles) * T)
		"right":
			origin = Vector2((tile_x + 1.0) * T, tile_y * T)
	position = origin
	name = "Seam_" + seam_id
	z_index = 60


func _ready() -> void:
	SeamManager.register_seam(self)


func _exit_tree() -> void:
	SeamManager.unregister_seam(self)


func midpoint() -> Vector2:
	return origin + tangent * length * 0.5


func distance_to_point(p: Vector2) -> float:
	var s := clampf((p - origin).dot(tangent), 0.0, length)
	return p.distance_to(origin + tangent * s)


func flash_blocked() -> void:
	_flash = 0.4
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta
	if _flash > 0.0:
		_flash -= delta
	queue_redraw()


func _draw() -> void:
	var a := normal * 3.0
	var b := tangent * length + normal * 3.0
	var link: SeamLink = SeamManager.graph.link_for(self)
	var reading := SeamManager.reading
	# always readable: a pale gold stitch that breathes, so a player sees where the world can be
	# rewritten before ever pressing the eye (it was a dark line lost on the purple stone)
	var col := Color(0.98, 0.82, 0.45, 0.55 + 0.2 * sin(_pulse * 2.2))
	var width := 5.0
	if reading:
		col = Color(0.95, 0.85, 0.45, 0.9 + 0.1 * sin(_pulse * 8.0))
		width = 7.0
	if owner_mode == "player":
		col = col.lerp(Color(0.55, 0.3, 0.8), 0.5)
	if link != null:
		col = WorldPhysics.KIND_COLORS[link.kind]
		width = 6.0
		if not link.is_active():
			col.a = 0.4 + 0.6 * absf(sin(_pulse * 12.0))
	if blocked or sealed:
		col = Color(0.6, 0.12, 0.1, 0.8)
	if _flash > 0.0:
		col = Color(1, 1, 1)
	if link != null:   # a linked seam is a sewn thread of its relation's colour, not a lit outline
		col = Color(col.lerp(Color(0.98, 0.84, 0.5), 0.35), col.a)
	if _batch == null:
		_batch = MeshBatch.new(self)
	_batch.begin()
	# a soft glow that fades out from the thread (one quad pair, no hard edge)
	var glow := Color(col, col.a * 0.22)
	var clear := Color(col, 0.0)
	var o := normal * (width + 9.0)
	_batch.quad4(a, b, b + o, a + o, glow, glow, clear, clear)
	_batch.quad4(a, b, b - o, a - o, glow, glow, clear, clear)
	# the thread itself wavers a little, like a line drawn by hand
	var pts := PackedVector2Array()
	var n := maxi(2, int(length / 12.0) + 1)
	for i in range(n):
		var t := float(i) / float(n - 1)
		var w := sin(t * length * 0.075 + _pulse * 1.4) * 1.6
		pts.append(a + tangent * length * t + normal * w)
	_batch.polyline(pts, Color(0.035, 0.025, 0.06, 0.55 * col.a), width + 3.0, true)
	_batch.polyline(pts, col, width, true)
	# cross stitches along it, as if the world were sewn shut there
	var marks := int(length / 24.0)
	for i in range(marks):
		var c := tangent * (12.0 + i * 24.0) + normal * 3.0
		var d1 := normal * 8.0 + tangent * 5.0
		var d2 := normal * 8.0 - tangent * 5.0
		_batch.line(c - d1, c + d1, Color(col, col.a * 0.75), 2.5, true)
		_batch.line(c - d2, c + d2, Color(col, col.a * 0.45), 2.0, true)
	_batch.flush(true)
	if sealed:
		draw_circle(tangent * length * 0.5 + normal * 10.0, 12.0, Color(0.7, 0.1, 0.1))
