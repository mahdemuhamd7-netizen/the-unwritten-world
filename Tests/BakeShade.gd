extends Node
## Works out every room's rock shading once and saves it to Assets/Shade, so entering a room
## never stops to do it. Run after the rooms change (tools/make_rooms.py), then import:
##   godot --headless --path . res://Tests/BakeShade.tscn
## With "-- check" it saves nothing and fails if any baked picture is missing or differs.

func _ready() -> void:
	var check := OS.get_cmdline_user_args().has("check")
	DirAccess.make_dir_recursive_absolute(TerrainArt.SHADE_DIR)
	var keys := {}
	var bad := 0
	for d: Dictionary in RoomData.ROOMS:
		var room := Room.new()
		add_child(room)
		room.build(d)
		var ta := room.art.terrain
		if ta != null and not ta.solids.is_empty():
			var key := ta.shade_key()
			keys[key + ".png"] = true
			var path := TerrainArt.SHADE_DIR + key + ".png"
			var img := ta.depth_image()
			if check:
				var t := load(path) as Texture2D if ResourceLoader.exists(path) else null
				if t == null or t.get_image().get_data() != img.get_data():
					bad += 1
					print("STALE ", d["id"])
			elif not FileAccess.file_exists(path):
				img.save_png(path)
		room.free()
	if not check:   # pictures of rooms that no longer exist go
		for f in DirAccess.get_files_at(TerrainArt.SHADE_DIR):
			if f.ends_with(".png") and not keys.has(f):
				DirAccess.remove_absolute(TerrainArt.SHADE_DIR + f)
	print("BAKE rooms=%d stale=%d" % [keys.size(), bad])
	print("RESULT: ", "PASS" if bad == 0 else "FAIL")
	get_tree().quit(0 if bad == 0 else 1)
