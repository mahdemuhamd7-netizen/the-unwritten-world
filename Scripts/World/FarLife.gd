class_name FarLife
extends Node2D
## Life in the distance, between the painted sky and the towers: now and then a flock of birds, a
## shoal, or folded paper planes crosses the view, and in the drowned regions something very long
## swims past. Lives in its own slow parallax layer (Room._background).

var region := "city"
var _kind := "birds"
var _col := Color.BLACK
var _flock: Array[Vector2] = []   ## offsets from the leader
var _lead := Vector2.ZERO
var _dir := 1.0
var _speed := 70.0
var _wait := 1.5
var _long := false
var _t := 0.0


func _ready() -> void:
	var look: Array = RegionLook.FOLIAGE.get(region, RegionLook.FOLIAGE["city"])
	_col = Color(Color(String(look[1])).lerp(Color(String(look[2])), 0.12), 0.55)
	_kind = "fish" if region in ["sea", "archive", "gutter"] else ("planes" if region in ["wind", "folded", "postal", "draft", "edge"] else "birds")


func _launch(view: Rect2) -> void:
	_dir = 1.0 if randf() < 0.5 else -1.0
	_long = _kind == "fish" and randf() < 0.4
	_speed = 45.0 if _long else randf_range(65.0, 120.0)
	_lead = Vector2(view.position.x - 150.0 if _dir > 0.0 else view.end.x + 150.0, view.position.y + view.size.y * randf_range(0.12, 0.42))
	_flock.clear()
	for i in range(1 if _long else randi_range(5, 11)):   # a loose wedge behind the leader
		_flock.append(Vector2(-_dir * float(i) * 34.0 + randf_range(-14, 14), (float(i) * 17.0 + randf_range(-9, 9)) * (1.0 if i % 2 == 0 else -1.0)))


func _process(delta: float) -> void:
	_t += delta
	var view := WorldObjects.view_rect(self)
	if _flock.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			_launch(view)
		return
	_lead.x += _dir * _speed * delta
	var gone := 1400.0 if _long else 550.0
	if (_dir > 0.0 and _lead.x > view.end.x + gone) or (_dir < 0.0 and _lead.x < view.position.x - gone):
		_flock.clear()
		_wait = randf_range(3.0, 9.0)
	queue_redraw()


func _draw() -> void:
	if _flock.is_empty():
		return
	if _long:
		var up := PackedVector2Array()
		var down := PackedVector2Array()
		for i in range(33):   # a head, a long body that tapers, one slow wave running down it
			var t := float(i) / 32.0
			var c := _lead + Vector2(-_dir * t * 1100.0, sin(_t * 0.9 - t * 7.0) * 55.0 * (0.25 + t))
			var half := 46.0 * sqrt(minf(t * 7.0, 1.0)) * (1.0 - t * 0.93)
			up.append(c - Vector2(0, half))
			down.append(c + Vector2(0, half))
		down.reverse()
		up.append_array(down)
		if Geometry2D.triangulate_polygon(up).size() > 0:
			draw_colored_polygon(up, Color(_col, 0.42))
		return
	for i in range(_flock.size()):
		var p := _lead + _flock[i] + Vector2(0, sin(_t * 1.1 + i) * 9.0)
		match _kind:
			"birds":
				var beat := sin(_t * 7.0 + i * 1.3)
				draw_polyline(PackedVector2Array([p + Vector2(-13, -6.0 * beat), p + Vector2(-5, -3.0 - beat), p, p + Vector2(5, -3.0 - beat), p + Vector2(13, -6.0 * beat)]), _col, 3.0, true)
			"planes":
				draw_colored_polygon(PackedVector2Array([p + Vector2(_dir * 17, 0), p + Vector2(-_dir * 13, -9), p + Vector2(-_dir * 7, 1), p + Vector2(-_dir * 13, 6)]), _col)
			_:
				var s := sin(_t * 6.0 + i) * 4.0
				draw_primitive(PackedVector2Array([p + Vector2(_dir * 13, 0), p + Vector2(0, -5), p + Vector2(-_dir * 10, 0), p + Vector2(0, 5)]), [_col], [])
				draw_primitive(PackedVector2Array([p + Vector2(-_dir * 6, 0), p + Vector2(-_dir * 16, -5 + s), p + Vector2(-_dir * 16, 5 + s)]), [_col], [])
