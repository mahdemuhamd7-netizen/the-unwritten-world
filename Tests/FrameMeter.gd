extends Node
## Frame meter (godot-optimization): the real game in fixed rooms, the hero running right, V-Sync
## off and no fps cap. Prints per room: average, p95 and worst frame time, the process step, draw
## calls and canvas items drawn. Usage (windowed, Compatibility renderer):
##   godot --rendering-method gl_compatibility --path . res://Tests/FrameMeter.tscn [-- hide=<group>]

const ROOMS := ["garden_2", "archive_stacks", "glass_4", "theatre_2", "boss_calligrapher"]
const CENSUS_ROOMS := ["garden_2", "glass_4"]
var main: Node
var hide := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("hide="):
			hide = a.substr(5)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	SettingsManager.set_value("show_touch_controls", true)
	_run.call_deferred()


## Which kinds of node cost the draw calls: count them, then hide each kind in turn.
func _census() -> void:
	var by := {}
	for n in _all(get_tree().root):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
			var key := _kind(n)
			by[key] = int(by.get(key, 0)) + 1
	await _frames(3)
	var base := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("CENSUS base calls=", base)
	for key in by.keys():
		var hidden: Array[CanvasItem] = []
		for n in _all(get_tree().root):
			if n is CanvasItem and _kind(n) == key and (n as CanvasItem).visible:
				(n as CanvasItem).visible = false
				hidden.append(n)
		await _frames(3)
		var c := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		print("CENSUS %-28s nodes=%4d calls_saved=%6.0f" % [key, by[key], base - c])
		for n in hidden:
			n.visible = true


func _kind(n: Node) -> String:
	var sc: Script = n.get_script()
	if sc != null and sc.get_global_name() != "":
		return String(sc.get_global_name())
	return n.get_class()


func _all(n: Node) -> Array[Node]:
	var out: Array[Node] = [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _run() -> void:
	await _frames(5)
	main = load("res://Scenes/Main.tscn").instantiate()
	add_child(main)
	await _frames(20)
	main.call("_new_game", true)
	await _frames(30)
	for r in ROOMS:
		main.call("enter_room", r)
		await _frames(60)
		if hide == "census":
			await _census()
			continue
		if hide != "":
			for n in get_tree().get_nodes_in_group(hide):
				(n as CanvasItem).visible = false
		var times: Array[float] = []
		var proc := 0.0
		var calls := 0.0
		var items := 0.0
		Input.action_press("move_right")
		var last := Time.get_ticks_usec()
		for f in range(300):
			if f % 40 == 5:
				Input.action_press("jump")
			if f % 40 == 18:
				Input.action_release("jump")
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
			proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			items += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		Input.action_release("move_right")
		Input.action_release("jump")
		times.sort()
		var avg := 0.0
		for t in times:
			avg += t
		avg /= times.size()
		print("METER %s avg=%.2f p95=%.2f worst=%.2f process=%.2f calls=%.0f items=%.0f" % [r, avg, times[int(times.size() * 0.95)], times[-1], proc / 300.0, calls / 300.0, items / 300.0])
	get_tree().quit()
