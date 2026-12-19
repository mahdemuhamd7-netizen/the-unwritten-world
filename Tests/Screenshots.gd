extends Node
## Takes real screenshots of the running game for review (run in CI under a virtual display):
## title menu, gameplay with HUD and touch buttons, pause menu, settings page and the world map.
## Usage: godot --path . res://Tests/Screenshots.tscn -- out=<folder> size=<W>x<H>

var out_dir := "shots"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.substr(4)
		elif a.begins_with("size="):
			var p := a.substr(5).split("x")
			DisplayServer.window_set_size(Vector2i(int(p[0]), int(p[1])))
	DirAccess.make_dir_recursive_absolute(out_dir)
	SettingsManager.set_value("show_touch_controls", true)
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, name])
	print("SHOT ", out_dir, "/", name, " ", img.get_size())


func _wait(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _run() -> void:
	await _wait(5)
	var main: Node = load("res://Scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(20)
	await _shot("1_menu")
	var intro_layer := CanvasLayer.new()
	intro_layer.layer = 50
	add_child(intro_layer)
	for lang in ["ar", "en"]:
		SettingsManager.set_value("language", lang)
		var intro := IntroScene.new()
		intro_layer.add_child(intro)
		await _wait(2)
		for m in range(5):
			intro.set("_i", m)
			intro.set("_t", [3.2, 3.6, 3.0, 5.6, 4.5][m])
			intro.queue_redraw()
			await _wait(3)
			await _shot("0_intro_%s_%d" % [lang, m + 1])
		intro.queue_free()
	SettingsManager.set_value("language", "ar")
	intro_layer.queue_free()
	main.call("_new_game", true)
	await _wait(60)
	await _shot("2_game")
	main.call("enter_room", "enemies")
	await _wait(60)
	await _shot("3_game_enemies")
	var hud: Node = main.get("hud")
	hud.call("toggle_pause")
	await _wait(10)
	await _shot("4_pause")
	hud.call("_show_settings", true)
	await _wait(10)
	await _shot("5_settings")
	hud.call("toggle_pause")
	main.call("enter_room", "boss_calligrapher")
	await _wait(90)
	await _shot("6_boss")
	main.call("enter_room", "movement", Vector2(20.0 * 96.0, 9.0 * 96.0))
	await _wait(30)
	await _shot("15_guide_pulse")
	MobileInputManager.read_latched = true
	await _wait(40)
	await _shot("16_guide_reading")
	MobileInputManager.read_latched = false
	await _wait(10)
	main.call("enter_room", "movement")
	await _wait(30)
	Input.action_press("attack")
	await _wait(2)
	Input.action_release("attack")
	await _wait(4)
	await _shot("10_attack_swing")
	GameState.coins = 27
	main.call("enter_room", "first_line_gallery", Vector2(12.5 * 96.0, 4.0 * 96.0))
	await _wait(60)
	await _shot("11_vendor")
	hud = main.get("hud")
	hud.call("_open_shop")
	await _wait(10)
	await _shot("12_shop")
	hud.call("_close_shop")
	SettingsManager.set_value("language", "en")
	main.call("enter_room", "movement")
	await _wait(240)   # stands still long enough to look around
	await _shot("13_look_english")
	hud = main.get("hud")
	hud.call("toggle_pause")
	hud.call("_show_settings", true)
	await _wait(8)
	await _shot("14_settings_english")
	hud.call("toggle_pause")
	SettingsManager.set_value("language", "ar")
	for t in ["nib", "bomb", "snare"]:
		GameState.give_tool(t)
	main.call("enter_room", "enemies", Vector2(9.0 * 96.0, 7.0 * 96.0))
	await _wait(30)
	GameState.belt_active = 1   # the bomb
	(main.get("player") as Node).call("use_tool")
	await _wait(14)
	await _shot("18_tool_bomb")
	hud = main.get("hud")
	hud.call("toggle_pause")
	hud.call("_show_tools")
	await _wait(10)
	await _shot("19_tools_page")
	hud.call("toggle_pause")
	main.call("enter_room", "paper_chimney")
	await _wait(60)
	await _shot("17_chimney_no_zoom")
	main.call("enter_room", "page_storm")
	await _wait(90)
	await _shot("8_archive_storm")
	main.call("enter_room", "archive_stacks")
	await _wait(60)
	await _shot("9_archive_stacks")
	main.call("enter_room", "type_foundry")
	await _wait(70)
	await _shot("20_press_foundry")
	main.call("enter_room", "printing_line")
	await _wait(80)
	await _shot("21_press_line")
	main.call("enter_room", "garden_2")
	await _wait(60)
	await _shot("22_garden")
	main.call("enter_room", "tower_3")
	await _wait(60)
	await _shot("23_tower")
	main.call("enter_room", "ash_2")
	await _wait(60)
	await _shot("24_ash")
	main.call("enter_room", "glass_4")
	await _wait(60)
	await _shot("25_glass")
	main.call("enter_room", "clock_3")
	await _wait(60)
	await _shot("26_clock")
	main.call("enter_room", "theatre_2")
	await _wait(60)
	await _shot("27_theatre")
	main.call("enter_room", "draft_4")
	await _wait(60)
	await _shot("28_draft")
	main.call("enter_room", "sea_5")
	await _wait(60)
	await _shot("29_sea")
	main.call("show_map")
	await _wait(10)
	await _shot("7_map")
	print("SHOTS DONE")
	get_tree().quit(0)
