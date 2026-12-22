extends Node2D
## Every region guardian standing in a row on a plain wall, one picture: to judge their drawing
## side by side. Usage: godot --path . res://Tests/BossPortraits.tscn -- out=<dir>

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.42, 0.38, 0.33)
	bg.size = Vector2(2400, 1080)
	add_child(bg)
	var row := Node2D.new()
	row.scale = Vector2(0.5, 0.5)
	row.z_index = 10
	add_child(row)
	var ids: Array = RegionBoss.BOSSES.keys()
	for i in range(ids.size()):
		var b := RegionBoss.new()
		b.setup(String(ids[i]))
		var line := 900.0 + int(i / 10) * 1060.0   # every guardian stood on one floor line
		var hy := RegionBoss.size_of(String(ids[i])).y * RegionBoss.K
		b.position = Vector2(260 + (i % 10) * 470, line - hy if not RegionBoss.RIG[String(ids[i])].get("fly", false) else line - hy - 120.0)
		row.add_child(b)
		b.set_physics_process(false)   # after entering: the tree turns it back on
	for k in range(10):
		await get_tree().process_frame
	var out := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	get_viewport().get_texture().get_image().save_png(out + "/bosses.png")
	print("SAVED")
	get_tree().quit()
