extends Node
## Before/after look check: one gameplay shot in each of a few regions, plus a sword swing into a
## wall. Usage: godot --path . res://Tests/LookShots.tscn -- out=<folder>

var out_dir := "shots/look"
const ROOMS := ["movement", "boss_calligrapher", "archive_stacks", "type_foundry", "tower_3", "theatre_2", "garden_2", "glass_4",
	"ash_3", "sea_6", "clock_2", "calligraphy_3", "draft_4", "edge_3", "desk_2", "bindery_3"]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out_dir)
	SettingsManager.set_value("show_touch_controls", true)
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, name])
	print("SHOT ", out_dir, "/", name)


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
	for r in ROOMS:
		main.call("enter_room", r)
		await _wait(70)
		await _shot(r)
	main.call("enter_room", "enemies", Vector2(19.0 * 96.0, 7.0 * 96.0))
	await _wait(60)
	await _shot("enemies_ceiling_gate")
	# swing into the left wall of the first room
	main.call("enter_room", "movement", Vector2(1.6 * 96.0, 9.0 * 96.0))
	await _wait(40)
	(main.get("player") as Node).set("facing", -1)
	var pl := main.get("player") as Node2D
	pl.call("_strike_stone", Vector2.DOWN, false)
	await _wait(4)
	await _shot("swing_wall")
	pl.global_position = Vector2(7.0 * 96.0, 9.0 * 96.0)
	await _wait(20)
	for f in get_tree().get_nodes_in_group(Foliage.GROUP):
		(f as Foliage).cut(Rect2(pl.global_position + Vector2(20, -100), Vector2(160, 120)))
	await _wait(6)
	await _shot("grass_cut")
	print("LOOK DONE")
	get_tree().quit()
