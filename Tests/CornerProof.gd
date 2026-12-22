extends Node2D
## Proves ceiling corner correction (Celeste-style forgiveness): a jump that clips a ceiling's edge
## by a few pixels slides past it instead of bonking, while a jump squarely under the ceiling still
## stops. Builds its own blocks so no room data is involved.
## Usage: godot --headless --path . res://Tests/CornerProof.tscn   (prints CORNER <case> PASS/FAIL, RESULT)
## Pictures: add -- shots=<dir> (needs a real GL window, e.g. xvfb-run) to save one frame strip per case.

const CEIL_BOTTOM := -250.0
var _fails := 0
var _shots := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			_shots = a.substr(6)
	SettingsManager.set_value("show_touch_controls", false)
	_run.call_deferred()


func _block(rect: Rect2) -> void:
	var b := StaticBody2D.new()
	b.collision_layer = WorldPhysics.LAYER_WORLD
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = rect.size
	c.shape = r
	b.position = rect.get_center()
	b.add_child(c)
	var p := Polygon2D.new()
	var h := rect.size / 2.0
	p.polygon = PackedVector2Array([Vector2(-h.x, -h.y), Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)])
	p.color = Color("2a2440")
	b.add_child(p)
	add_child(b)


## Puts the hero on the floor with his body overlapping the ceiling's right edge by [param overlap]
## pixels, holds jump (and the stick toward [param push]) and returns the highest point of his head.
func _jump(overlap: float, push: String, tag: String) -> float:
	for c in get_children():
		c.queue_free()
	await get_tree().physics_frame
	_block(Rect2(-2000, 0, 4000, 200))                    # floor, top at y = 0
	_block(Rect2(-2000, CEIL_BOTTOM - 200, 2000, 200))    # ceiling, right edge at x = 0
	var cam := Camera2D.new()
	cam.position = Vector2(0, -180)
	add_child(cam)
	cam.make_current()
	var p := PlayerController.new()
	p.position = Vector2(PlayerController.HALF.x - overlap, -PlayerController.HALF.y - 1.0)
	add_child(p)
	if p.camera:
		p.camera.enabled = false
	cam.make_current()
	for i in range(20):
		await get_tree().physics_frame
	var top := INF
	var frames: Array[Image] = []
	Input.action_press("jump")
	if push != "":
		Input.action_press(push)
	for i in range(40):
		await get_tree().physics_frame
		top = minf(top, p.global_position.y - PlayerController.HALF.y)
		if _shots != "" and i % 5 == 0:
			await RenderingServer.frame_post_draw
			frames.append(get_viewport().get_texture().get_image())
	Input.action_release("jump")
	if push != "":
		Input.action_release(push)
	if not frames.is_empty():
		_strip(frames, tag)
	return top


func _strip(frames: Array[Image], tag: String) -> void:
	var w := frames[0].get_width() / 4
	var h := frames[0].get_height() / 2
	var out := Image.create(w * frames.size(), h, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		var f := frames[i]
		f.convert(Image.FORMAT_RGBA8)
		out.blit_rect(f, Rect2i(f.get_width() / 2 - w / 2, f.get_height() / 4, w, h), Vector2i(i * w, 0))
	DirAccess.make_dir_recursive_absolute(_shots)
	out.save_png(_shots.path_join("corner_%s.png" % tag))


func _check(name: String, ok: bool, info: String) -> void:
	print("CORNER %s %s (%s)" % [name, "PASS" if ok else "FAIL", info])
	if not ok:
		_fails += 1


func _run() -> void:
	var clear := CEIL_BOTTOM - 10.0   # head must get clearly above the ceiling's underside
	var t := await _jump(10.0, "", "clip_10px")
	_check("clip_10px_straight_up", t < clear, "head top %.0f" % t)
	t = await _jump(float(PlayerController.CORNER_PX) - 2.0, "", "clip_near_limit")  # exactly CORNER_PX touches the edge (safe margin)
	_check("clip_near_limit_straight_up", t < clear, "head top %.0f" % t)
	t = await _jump(40.0, "", "square_under")
	_check("square_under_still_bonks", t >= CEIL_BOTTOM - 1.0, "head top %.0f" % t)
	print("RESULT %s" % ("PASS" if _fails == 0 else "FAIL %d" % _fails))
	get_tree().quit(1 if _fails else 0)
