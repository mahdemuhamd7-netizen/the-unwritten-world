class_name RoomArt
extends Node2D
## Room markers (spikes, anchors). The rock itself is drawn by TerrainArt.
## Falls back to flat ink blocks if the textures are missing.

var solids: Array[Rect2] = []
var spikes: Array[Rect2] = []
var anchors: Array[Rect2] = []
var shafts: Array[Rect2] = []  ## the passage beyond a ceiling or floor opening (drawn as a stone shaft)
var _t := 0.0


var wall_folder := ""   ## region folder with its own wall material (Assets/Art/Environment/<folder>/wall_tile.png)
var _wall: Texture2D
var terrain: TerrainArt
var _edge: Texture2D


func _ready() -> void:
	z_index = 0
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if wall_folder != "":
		_wall = ArtLibrary.texture("Environment/%s/wall_tile.png" % wall_folder)
	if _wall == null:
		_wall = ArtLibrary.texture("Environment/wall_tile.png")
	_edge = ArtLibrary.texture("Environment/surface_edge.png")
	if _wall != null:   # the rock itself is drawn once by TerrainArt, behind the markers
		terrain = TerrainArt.new()
		terrain.solids = solids
		terrain.wall = _wall
		terrain.edge = _edge
		terrain.shafts = shafts
		add_child(terrain)


func _process(delta: float) -> void:
	_t += delta
	if not anchors.is_empty():
		queue_redraw()


func _draw() -> void:
	var fill := Color(0.36, 0.27, 0.2)
	var edge := Color(0.18, 0.12, 0.08)
	if _wall != null:
		_draw_markers()
		return
	for r in solids:
		draw_rect(r, fill)
		draw_rect(r, edge, false, 4.0)
		var step := 28.0
		var x := r.position.x + 10.0
		while x < r.end.x - 4.0:
			draw_line(Vector2(x, r.position.y + 6.0), Vector2(minf(x + 14.0, r.end.x - 4.0), minf(r.position.y + 20.0, r.end.y - 2.0)), Color(0.5, 0.4, 0.3, 0.5), 2.0)
			x += step
	_draw_markers()


func _draw_markers() -> void:
	for r in spikes:
		var x2 := r.position.x
		while x2 < r.end.x:
			draw_colored_polygon(PackedVector2Array([Vector2(x2, r.end.y), Vector2(x2 + 12.0, r.position.y), Vector2(x2 + 24.0, r.end.y)]), Color(0.55, 0.1, 0.1))
			x2 += 24.0
	for r in anchors:
		var c := r.get_center()
		draw_arc(c, 30.0, 0.0, TAU, 24, Color(0.15, 0.55, 0.35), 4.0)
		draw_arc(c, 18.0 + sin(_t * 3.0) * 4.0, 0.0, TAU, 20, Color(0.15, 0.55, 0.35, 0.7), 3.0)
