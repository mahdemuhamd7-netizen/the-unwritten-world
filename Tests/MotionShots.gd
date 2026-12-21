extends Node
## Motion and interaction check (art pass Dec 21): landing dust and grass flung by the landing,
## footstep dust while running, a sword swing gusting the grass, and the hero pushing through
## hanging roots. Usage: godot --path . res://Tests/MotionShots.tscn -- out=<folder>

var out_dir := "shots/motion"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


var _pl: Node2D


## Saves the whole frame and a close crop around the hero, where the motion effects are.
func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, name])
	if _pl != null:
		var sp := _pl.get_global_transform_with_canvas().origin * (Vector2(img.get_size()) / get_viewport().get_visible_rect().size)
		var r := Rect2i(Vector2i(sp) - Vector2i(450, 300), Vector2i(900, 450))
		r.position = r.position.clamp(Vector2i.ZERO, img.get_size() - r.size)
		img.get_region(r).save_png("%s/%s_close.png" % [out_dir, name])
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
	# a heavy landing on the grass
	main.call("enter_room", "archive_stacks", Vector2(3.0 * 96.0, 2.0 * 96.0))
	var pl := main.get("player") as PlayerController
	_pl = pl
	await _wait(2)
	while not pl.is_on_floor():
		await get_tree().physics_frame
	await _wait(3)
	await _shot("land_dust")
	# running: footstep dust and ink from the scarf
	Input.action_press("move_right")
	await _wait(22)
	await _shot("run_dust")
	Input.action_release("move_right")
	await _wait(30)
	# a swing into the grass
	pl.facing = -1   # swing back into the open grass, away from the wall
	var ev := InputEventAction.new()
	ev.action = "attack"
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().physics_frame
	await get_tree().physics_frame
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await _wait(1)
	await _shot("swing_gust")
	# a swing straight into the wall: the arc stops at the rock, steel-on-stone sparks
	pl.facing = 1
	Input.action_press("move_right")
	await _wait(25)
	Input.action_release("move_right")
	await _wait(10)
	var ev2 := InputEventAction.new()
	ev2.action = "attack"
	ev2.pressed = true
	Input.parse_input_event(ev2)
	await get_tree().physics_frame
	await get_tree().physics_frame
	ev2 = ev2.duplicate()
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await _wait(2)
	await _shot("swing_wall_clip")
	await _wait(30)
	# hurt: he must stay visible through the whole safe time
	pl.take_hit(1.0, pl.global_position + Vector2(60, 0))
	await _wait(3)
	await _shot("hurt_flash")
	await _wait(12)
	await _shot("hurt_after")
	await _wait(40)
	# pushing through hanging roots
	var room: Node = main.get("room")
	var terrain: TerrainArt = (room.get("art") as RoomArt).terrain if room != null else null
	if terrain != null and terrain.roots != null and not terrain.roots.roots.is_empty():
		var best: Dictionary = terrain.roots.roots[0]
		var rs: Vector2 = (room as Room).room_size
		for r in terrain.roots.roots:
			var tp: Vector2 = r["top"]
			if float(r["len"]) > 40.0 and tp.y > 300.0 and tp.y < rs.y - 300.0 and tp.x > 300.0 and tp.x < rs.x - 300.0:
				best = r
				break
		print("ROOT ", best["top"], " len ", best["len"])
		var top: Vector2 = terrain.roots.to_global(best["top"])
		pl.set_physics_process(false)   # hold him among the roots while the camera arrives
		pl.global_position = top + Vector2(14.0, float(best["len"]) * 0.5 + 40.0)
		await _wait(40)
		print("HERO ", pl.global_position, " screen ", pl.get_global_transform_with_canvas().origin)
		await _shot("roots_push")
	print("MOTION DONE")
	get_tree().quit()
