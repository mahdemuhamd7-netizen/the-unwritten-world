extends Node
## The satchel's four pages, a region cartographer's shop, the map with a bought region, and a
## room's stashes before and after breaking. Usage: godot --path . res://Tests/InvShots.tscn -- out=<dir>

var out_dir := "shots/inv"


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


func _f(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _all(n: Node, cls: String, out: Array) -> void:
	for c in n.get_children():
		if c.get_script() != null and c.get_script().get_global_name() == cls:
			out.append(c)
		_all(c, cls, out)


func _run() -> void:
	await _f(5)
	var main: Node = load("res://Scenes/Main.tscn").instantiate()
	add_child(main)
	await _f(10)
	main.call("_new_game", true)
	GameState.give_tool("nib")
	GameState.give_tool("bomb")
	GameState.unlock_kind(SurfaceResolver.Kind.INVERSION)
	GameState.unlock_kind(SurfaceResolver.Kind.REBOUND)
	GameState.unlock_kind(SurfaceResolver.Kind.FEATHER)
	GameState.heart_shards = 3
	GameState.ink_vessels = 1
	GameState.original_lines = 4
	GameState.coins = 60
	main.call("enter_room", "garden_1")
	await _f(40)
	var stashes: Array = []
	_all(main, "Stash", stashes)
	print("STASHES ", stashes.size())
	if not stashes.is_empty():
		var p := get_tree().get_first_node_in_group("player") as PlayerController
		var st := stashes[0] as Node2D
		p.global_position = st.global_position + Vector2(-160 if st.global_position.x > 500.0 else 160, -60)
		p.reset_physics_interpolation()
		p.controls_locked = 99.0
		await _f(30)
		await _shot("stash_whole")
		for s in stashes:
			for i in range(3):
				if is_instance_valid(s):
					(s as Stash).take_hit(1.0, (s as Node2D).global_position + Vector2(-60, -40))
		await _f(25)
		await _shot("stash_broken")
	var hud: HUD = main.get("hud")
	for i in range(5):
		hud.open_inventory()
		await _f(3)
		hud._inventory.show_page(i)
		await _f(4)
		await _shot("inventory_%d" % i)
		hud._inventory.closed.emit()
		await _f(3)
	GameState.buy_map("garden")
	main.call("show_map")
	await _f(10)
	await _shot("map_garden")
	get_tree().quit()
