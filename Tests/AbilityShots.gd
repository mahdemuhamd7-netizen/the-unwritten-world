extends Node
## Pictures for the abilities change: the opening puzzles as they now read, and the two hidden
## seals in their caverns. Usage: godot --path . res://Tests/AbilityShots.tscn -- out=<folder>

var out_dir := "shots/abilities"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out_dir)
	SettingsManager.set_value("show_touch_controls", true)
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, name])
	print("SHOT ", name)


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
	var rooms := [["puzzle_3", Vector2(3, 7.5)], ["puzzle_4", Vector2(2, 3.5)], ["garden_4", Vector2(4, 24.5)], ["clock_4", Vector2(4, 24.5)]]
	if OS.get_environment("WHEEL") != "":
		for k in [SurfaceResolver.Kind.DASH, SurfaceResolver.Kind.SPRING, SurfaceResolver.Kind.PAUSE]:
			GameState.unlock_kind(k)
		rooms = [["puzzle_2", Vector2(3, 10.5)], ["glass_4", Vector2(4, 24.5)], ["tower_4", Vector2(4, 24.5)]]
	for r in rooms:
		main.call("enter_room", r[0], (r[1] as Vector2) * 96.0)
		await _wait(80)
		await _shot(String(r[0]))
	get_tree().quit()
