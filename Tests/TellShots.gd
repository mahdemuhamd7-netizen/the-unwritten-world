extends Node
## Attack tells and the title menu, caught in the act: for each kind of attack, the hero is put
## near one creature and the frame is taken when its wind-up is three quarters done.
## Usage: godot --path . res://Tests/TellShots.tscn -- out=<folder>

var out_dir := "shots/tells"
const CASES := [["bindery_2", "needle_darter"], ["bindery_1", "stitch_spider"], ["garden_2", "bloom_spitter"], ["garden_1", "seed_moth"]]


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


func _all(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Creature:
			out.append(c)
		_all(c, out)


func _run() -> void:
	await _wait(5)
	var main: Node = load("res://Scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(30)
	await _shot("menu")
	var menu := _find_menu(main)
	if menu != null:
		menu.call("_show_settings", true)
		await _wait(5)
		await _shot("menu_settings")
	main.call("_new_game", true)
	await _wait(30)
	for c in CASES:
		main.call("enter_room", String(c[0]))
		await _wait(20)
		var cs: Array = []
		_all(main, cs)
		var target: Creature = null
		for cr in cs:
			if (cr as Creature).kind == String(c[1]):
				target = cr
		if target == null:
			print("NO ", c)
			continue
		var p := get_tree().get_first_node_in_group("player") as PlayerController
		p.invuln = 99.0
		target.cool = 0.0
		var side := -1.0 if target.global_position.x > 600.0 else 1.0
		p.global_position = target.global_position + Vector2(side * 330.0, 0.0 if target.flies() else -10.0)
		p.reset_physics_interpolation()
		var got := false
		for i in range(400):
			await get_tree().physics_frame
			if target.state == Creature.S.WINDUP and target._tell > 0.72:
				got = true
				break
		await _shot("tell_%s%s" % [String(c[1]), "" if got else "_nowindup"])
	get_tree().quit()


func _find_menu(n: Node) -> Node:
	for c in n.get_children():
		if c is RoomMenu:
			return c
		var f := _find_menu(c)
		if f != null:
			return f
	return null
