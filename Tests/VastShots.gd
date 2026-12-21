extends Node
## The vast cavern of a few regions (Dec 21): the walkway at the top, the drop, and the floor of the
## depths. Usage: godot --path . res://Tests/VastShots.tscn -- out=<folder>

var out_dir := "shots/vast"
const SPOTS := [["garden_4", Vector2(8, 5)], ["garden_4", Vector2(20, 29)], ["garden_4", Vector2(40, 15)],
	["sea_4", Vector2(30, 29)], ["glass_4", Vector2(36, 13)], ["theatre_4", Vector2(50, 5)]]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.substr(4)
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
	var i := 0
	for s in SPOTS:
		if RoomData.get_room(String(s[0])).is_empty():
			print("VAST missing ", s[0])
			continue
		main.call("enter_room", String(s[0]), (s[1] as Vector2) * 96.0 - Vector2(0, 60))
		await _wait(70)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%d_%s.png" % [out_dir, i, s[0]])
		print("SHOT ", s[0])
		i += 1
	print("VAST DONE")
	get_tree().quit()
