extends TerrainArt
## Proves the depth shading written from bytes equals the old cell-by-cell set_pixel, for every
## room. Usage: godot --headless --path . res://Tests/ShadeProof.tscn


func _ready() -> void:
	var bad := 0
	var n := 0
	var slow := 0.0
	var fast := 0.0
	for d: Dictionary in RoomData.ROOMS:
		var id := String(d["id"])
		solids.clear()
		for s in d["solids"]:
			solids.append(Rect2(Vector2(float(s[0]), float(s[1])) * WorldPhysics.TILE, Vector2(float(s[2]), float(s[3])) * WorldPhysics.TILE))
		var t0 := Time.get_ticks_usec()
		var a := old_depth()
		var t1 := Time.get_ticks_usec()
		var b := _depth_texture()
		var t2 := Time.get_ticks_usec()
		slow += (t1 - t0) / 1000.0
		fast += (t2 - t1) / 1000.0
		n += 1
		print("ROOM %s old=%.0f new=%.0f" % [id, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0])
		if a == null and b == null:
			continue
		if a.get_image().get_data() != b.get_image().get_data():
			bad += 1
			print("DIFF ", id)
	print("SHADE rooms=%d differ=%d old_ms=%.0f new_ms=%.0f" % [n, bad, slow, fast])
	print("RESULT: ", "PASS" if bad == 0 else "FAIL")
	get_tree().quit(0 if bad == 0 else 1)


func old_depth() -> ImageTexture:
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
	return ImageTexture.create_from_image(img)


