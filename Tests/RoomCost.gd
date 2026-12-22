extends Node
## How long entering a room holds the game (the hitch when the hero crosses into the next region):
## the call itself, and the first frame drawn after it. Usage (windowed):
##   godot --path . res://Tests/RoomCost.tscn

## walked in order, as a player would cross from one region into the next
const ROOMS := ["index_hall", "press_gate", "index_hall", "ash_1", "drying_lofts", "garden_8", "wind_shaft", "wind_8", "bindery_shaft", "calligraphy_8", "desk_shaft"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for i in range(5):
		await get_tree().process_frame
	var main: Node = load("res://Scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.call("_new_game", true)
	for i in range(20):
		await get_tree().process_frame
	for r in ROOMS:
		var t0 := Time.get_ticks_usec()
		main.call("enter_room", r)
		var t1 := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		var t2 := Time.get_ticks_usec()
		print("ENTER %s build=%.0fms first_frame=%.0fms" % [r, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0])
		for i in range(90):   # a few seconds in the room, as a player would spend
			await get_tree().process_frame
	get_tree().quit()
