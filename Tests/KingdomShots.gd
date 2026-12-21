extends Node
## The kingdom's landmarks and chronicle stones: in each region's first room, the hero is set by
## its chronicle stone and the screen is shot, the story panel open. Also checks every region has a
## stone. Usage: godot --path . res://Tests/KingdomShots.tscn -- out=<folder> [all]

var out_dir := "shots/kingdom"
const SHOW := ["city", "press", "tower", "clock", "sea", "theatre"]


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
	await _wait(30)
	var missing := 0
	var list: Array = Landmarks.DATA.keys() if OS.get_cmdline_user_args().has("all") else SHOW
	for reg in list:
		var rid := Room._first_room(String(reg))
		if rid == "":
			print("NO ROOM ", reg)
			missing += 1
			continue
		main.call("enter_room", rid)
		await _wait(10)
		var stone: ChronicleStone = null
		for n in (main.get("room") as Node).get_children():
			if n is ChronicleStone:
				stone = n
		if stone == null:
			print("NO STONE ", reg, " ", rid)
			missing += 1
			continue
		var pl := main.get("player") as Node2D
		pl.global_position = stone.global_position + Vector2(-140, -60)
		pl.reset_physics_interpolation()
		await _wait(60)
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%s.png" % [out_dir, reg])
		print("STONE ", reg, " ", rid)
	print("KINGDOM missing=", missing)
	get_tree().quit()
