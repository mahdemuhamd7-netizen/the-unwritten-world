extends Node
## One gameplay shot per room, for checking a region's look.
## Usage: godot --path . res://Tests/RegionShots.tscn -- out=<folder> rooms=a,b,c

var out_dir := "shots/regions"
var rooms: PackedStringArray = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.substr(4)
		elif a.begins_with("rooms="):
			rooms = a.substr(6).split(",")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _run() -> void:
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
		print("SHOT ", r)
	print("REGIONS DONE")
	get_tree().quit()
