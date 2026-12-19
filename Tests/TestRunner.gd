extends Node
## Automated tests for the PALIMPSEST math. Run from a terminal:
##   godot --headless res://Tests/TestRunner.tscn
## Exit code 0 = all passed. Same checks as tools/palimpsest_sim.py.

var failures := 0
var _nodes: Array[Node] = []


func _ready() -> void:
	_test_speed_and_involution()
	_test_gravity_reanchor()
	_test_recurrence_translation()
	_test_crossing_rules()
	_test_validation()
	for n in _nodes:
		n.free()
	print("RESULT: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(failures)


func _seam(face: String, x: float, y: float, tiles: float) -> SeamNode2D:
	var s := SeamNode2D.new()
	s.setup("t", face, x, y, tiles)
	_nodes.append(s)
	return s


func _check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _test_speed_and_involution() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var faces := ["top", "bottom", "left", "right"]
	for i in range(400):
		var a := _seam(faces[rng.randi() % 4], rng.randi_range(0, 20), rng.randi_range(0, 20), rng.randi_range(1, 4))
		var b := _seam(faces[rng.randi() % 4], rng.randi_range(0, 20), rng.randi_range(0, 20), rng.randi_range(1, 4))
		var kind := SurfaceResolver.Kind.CONTINUITY if i % 2 == 0 else SurfaceResolver.Kind.INVERSION
		if SurfaceResolver.validate(a, b, kind) != "":
			continue
		var v := Vector2(rng.randf_range(-3000, 3000), rng.randf_range(-3000, 3000))
		var v2 := SurfaceResolver.map_vector(v, a, b, kind)
		_check(absf(v2.length() - v.length()) < 0.01, "speed preserved")
		_check(SurfaceResolver.map_vector(v2, b, a, kind).distance_to(v) < 0.01, "travelling back undoes the relation")
		if v.dot(a.normal) < 0.0:
			_check(v2.dot(b.normal) > 0.0, "exit leaves along the destination normal")
		var s := rng.randf_range(0.0, a.length)
		_check(absf(SurfaceResolver.map_s(SurfaceResolver.map_s(s, a, b, kind), b, a, kind) - s) < 0.01, "position mapping is reversible")


func _test_gravity_reanchor() -> void:
	var floor_seam := _seam("top", 0, 5, 3)
	var ceiling := _seam("bottom", 0, 0, 3)
	var g := SurfaceResolver.map_gravity(Vector2.DOWN, floor_seam, ceiling)
	_check(g.distance_to(Vector2.UP) < 0.001, "inversion floor->ceiling makes gravity point up")


func _test_recurrence_translation() -> void:
	var a := _seam("top", 0, 9, 3)
	var b := _seam("bottom", 0, 1, 3)
	for s in [40.0, 144.0, 250.0]:
		var c: Vector2 = a.origin + a.tangent * float(s)
		var s2: float = SurfaceResolver.map_s(float(s), a, b, SurfaceResolver.Kind.RECURRENCE)
		var c2: Vector2 = b.origin + b.tangent * s2
		_check(absf(c2.x - c.x) < 0.01, "recurrence keeps the horizontal position")
	_check(SurfaceResolver.map_vector(Vector2(120, 900), a, b, SurfaceResolver.Kind.RECURRENCE) == Vector2(120, 900), "recurrence keeps velocity")


func _test_crossing_rules() -> void:
	var half := Vector2(30, 65)
	var floor_seam := _seam("top", 0, 5, 3)
	var above := Vector2(144, 5 * 96 - 65.0)
	# standing still on a floor seam never drops you through
	_check(SurfaceResolver.crossing(floor_seam, above, Vector2(0, 60), Vector2(0, 1), half, Vector2.DOWN).is_empty(), "standing on a floor seam is safe")
	# falling onto it does
	_check(not SurfaceResolver.crossing(floor_seam, above, Vector2(0, 900), Vector2(0, 15), half, Vector2.DOWN).is_empty(), "falling enters a floor seam")
	# a body wider than the seam is stopped like a wall
	var thin := _seam("left", 10, 2, 1)
	var c := Vector2(10 * 96 - 30.0, 2.5 * 96)
	_check(SurfaceResolver.crossing(thin, c, Vector2(330, 0), Vector2(5.5, 0), half, Vector2.DOWN).is_empty(), "a tall body does not fit a one-tile wall seam")
	var ball := Vector2(10 * 96 - 12.0, 2.5 * 96)
	_check(not SurfaceResolver.crossing(thin, ball, Vector2(600, 0), Vector2(10, 0), Vector2(12, 12), Vector2.DOWN).is_empty(), "a projectile fits a one-tile wall seam")


func _test_validation() -> void:
	var a := _seam("top", 0, 9, 3)
	var b := _seam("top", 5, 9, 3)
	_check(SurfaceResolver.validate(a, b, SurfaceResolver.Kind.RECURRENCE) != "", "recurrence rejects parallel seams facing the same way")
	_check(SurfaceResolver.validate(a, a, SurfaceResolver.Kind.CONTINUITY) != "", "a seam cannot link to itself")
	var long := _seam("top", 0, 3, 7)
	_check(SurfaceResolver.validate(a, long, SurfaceResolver.Kind.CONTINUITY) != "", "length ratio limit")
