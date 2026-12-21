class_name RoomArt
extends Node2D
## Room markers (seals, gates, spikes, anchors, goal). The rock itself is drawn by TerrainArt.
## Falls back to flat ink blocks if the textures are missing.

var solids: Array[Rect2] = []
var spikes: Array[Rect2] = []
var anchors: Array[Rect2] = []
var goal := Rect2()
var seal := Rect2()        ## a sealed page across the exit; burns away when the puzzle is solved
var gates: Array[Rect2] = []   ## ability gates: a red-ink seal that waits for a relation
var shafts: Array[Rect2] = []  ## the passage beyond a ceiling or floor opening (drawn as a stone shaft)
var _seal_fade := 1.0
var _opening := false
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
	if _opening:
		_seal_fade = maxf(0.0, _seal_fade - delta * 1.5)
		if _seal_fade <= 0.0:
			seal = Rect2()
			_opening = false
	if not anchors.is_empty() or goal.size != Vector2.ZERO or seal.size != Vector2.ZERO or not gates.is_empty():
		queue_redraw()


func open_seal() -> void:
	_opening = true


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


func _draw_seal() -> void:
	if seal.size == Vector2.ZERO:
		return
	var a := _seal_fade
	# a sealed decree hung across the passage: a long sheet of old vellum between two wooden
	# rollers, ragged at the sides, ruled with script, a wax seal at its heart. Drawn well inside
	# the opening so the screen edge never cuts it.
	var r := seal.grow_individual(-24.0, -10.0, -24.0, -10.0)
	var sheet := PackedVector2Array()
	var steps := 10
	for i in range(steps + 1):   # left edge, top to bottom, slightly torn
		var y := lerpf(r.position.y + 14.0, r.end.y - 14.0, float(i) / steps)
		sheet.append(Vector2(r.position.x + 4.0 * sin(i * 2.3), y))
	for i in range(steps, -1, -1):
		var y := lerpf(r.position.y + 14.0, r.end.y - 14.0, float(i) / steps)
		sheet.append(Vector2(r.end.x - 4.0 * sin(i * 1.7 + 1.0), y))
	draw_colored_polygon(sheet, Color(0.62, 0.53, 0.38, a))
	draw_rect(Rect2(r.position + Vector2(r.size.x * 0.55, 14), Vector2(r.size.x * 0.45, r.size.y - 28)), Color(0.25, 0.18, 0.1, 0.35 * a))   # the sheet curls away from the light
	var ring := sheet.duplicate()
	ring.append(sheet[0])
	draw_polyline(ring, Color(0.1, 0.07, 0.05, a), 2.5, true)
	var k := 0.0
	while k < r.size.y - 60.0:   # ruled lines of script on the decree
		var y := r.position.y + 34.0 + k
		draw_line(Vector2(r.position.x + 9, y), Vector2(r.end.x - 9, y + 2), Color(0.22, 0.15, 0.1, 0.65 * a), 2.0)
		k += 20.0
	for y in [r.position.y + 7.0, r.end.y - 7.0]:   # the two rollers, dark wood with brass caps
		draw_rect(Rect2(Vector2(r.position.x - 8, y - 8), Vector2(r.size.x + 16, 16)), Color(0.2, 0.12, 0.07, a))
		draw_rect(Rect2(Vector2(r.position.x - 8, y - 8), Vector2(r.size.x + 16, 5)), Color(0.42, 0.28, 0.16, a))
		draw_circle(Vector2(r.position.x - 10, y), 7.0, Color(0.72, 0.55, 0.25, a))
		draw_circle(Vector2(r.end.x + 10, y), 7.0, Color(0.72, 0.55, 0.25, a))
	var c := r.get_center()
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	draw_circle(c, 26.0 + pulse * 4.0, Color(1.0, 0.78, 0.3, 0.25 * a))
	draw_circle(c, 18.0, Color(0.72, 0.16, 0.14, a))
	draw_arc(c, 18.0, 0.0, TAU, 24, Color(0.95, 0.75, 0.35, a), 3.0)


func _draw_gates_and_pickups() -> void:
	for g in gates:
		var pulse := 0.5 + 0.5 * sin(_t * 2.0)
		# a living membrane of red ink stretched across the passage, not a flat box: torn wavering
		# rims, darker folds, veins that run to the sigil, and the sigil's glow breathing in its heart
		var c := g.get_center()
		var pts := PackedVector2Array()
		var n := 28
		for i in range(n):
			var a := TAU * float(i) / float(n)
			var dir := Vector2(cos(a), sin(a))
			var k := minf(g.size.x * 0.5 / maxf(absf(dir.x), 0.001), g.size.y * 0.5 / maxf(absf(dir.y), 0.001))
			var wob := 1.0 + 0.04 * sin(a * 5.0 + _t * 1.3) + 0.03 * sin(a * 11.0 - _t * 0.9)
			pts.append(c + dir * k * 0.98 * wob)
		draw_colored_polygon(pts, Color(0.32, 0.04, 0.07, 0.94))
		var inner := PackedVector2Array()
		for p in pts:
			inner.append(c + (p - c) * 0.72)
		draw_colored_polygon(inner, Color(0.5, 0.08, 0.1, 0.55 + 0.15 * pulse))
		for i in range(0, n, 3):   # veins
			var q := pts[i]
			draw_line(q, c + (q - c) * 0.25, Color(0.12, 0.01, 0.03, 0.75), 3.0, true)
		var rim := pts.duplicate()
		rim.append(pts[0])
		draw_polyline(rim, Color(0.07, 0.03, 0.06), 6.0, true)
		draw_circle(c, 34.0 + pulse * 6.0, Color(0.95, 0.25, 0.2, 0.16))
		# the inversion seal itself, the same sigil you will be given by the boss
		var tex := ArtLibrary.frame_at(ArtLibrary.frames("Items", "wax_seal_inversion"), _t, 4.0)
		if tex != null:
			draw_set_transform(c, 0.0, Vector2(0.45, 0.45) / ArtLibrary.K)
			draw_texture(tex, Vector2(-80, -80) * ArtLibrary.K, Color(1, 1, 1, 0.75 + 0.25 * pulse))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_markers() -> void:
	_draw_seal()
	_draw_gates_and_pickups()
	for r in spikes:
		var x2 := r.position.x
		while x2 < r.end.x:
			draw_colored_polygon(PackedVector2Array([Vector2(x2, r.end.y), Vector2(x2 + 12.0, r.position.y), Vector2(x2 + 24.0, r.end.y)]), Color(0.55, 0.1, 0.1))
			x2 += 24.0
	for r in anchors:
		var c := r.get_center()
		draw_arc(c, 30.0, 0.0, TAU, 24, Color(0.15, 0.55, 0.35), 4.0)
		draw_arc(c, 18.0 + sin(_t * 3.0) * 4.0, 0.0, TAU, 20, Color(0.15, 0.55, 0.35, 0.7), 3.0)
	if goal.size != Vector2.ZERO:
		var a := 0.5 + 0.3 * sin(_t * 2.0)
		draw_rect(goal, Color(0.95, 0.85, 0.45, a * 0.4))
		draw_rect(goal, Color(0.85, 0.6, 0.15, a), false, 4.0)
