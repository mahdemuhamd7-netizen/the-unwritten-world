extends Node
## One gameplay shot per room, for checking a region's look.
## Prints GPU milliseconds and draw calls per room; fine=0 turns the RenderRig off for a "before".
## Usage: godot --path . res://Tests/RegionShots.tscn -- out=<folder> rooms=a,b,c [fine=0]

var out_dir := "shots/regions"
var rooms: PackedStringArray = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.substr(4)
		elif a.begins_with("rooms="):
			rooms = a.substr(6).split(",")
		elif a == "fine=0":
			SettingsManager.data[RenderRig.SETTING] = false
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _run() -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await _wait(5)
	var main: Node = load("res://Scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(20)
	main.call("_new_game", true)
	await _wait(40)
	for r in rooms:
		main.call("enter_room", r)
		await _wait(70)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, r])
		print("SHOT %s gpu %.1f ms, %d draws" % [r, RenderingServer.viewport_get_measured_render_time_gpu(vp),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("REGIONS DONE")
	get_tree().quit()
