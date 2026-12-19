class_name RoomMenu
extends Control
## Title menu: continue the journey or start a new one. The world itself is one connected map.

signal continue_game
signal new_game


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.07, 0.15)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var art := ArtLibrary.texture("UI/title_bg.png")
	if art != null:
		var tr := TextureRect.new()
		tr.texture = art
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(tr)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var frame := ArtLibrary.texture("UI/panel.png")
	if frame != null:
		var sb := StyleBoxTexture.new()
		sb.texture = frame
		sb.texture_margin_left = 48
		sb.texture_margin_right = 48
		sb.texture_margin_top = 48
		sb.texture_margin_bottom = 48
		sb.content_margin_left = 40
		sb.content_margin_right = 40
		sb.content_margin_top = 30
		sb.content_margin_bottom = 30
		panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "THE UNWRITTEN WORLD"
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(0.15, 0.1, 0.08))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := Label.new()
	sub.text = "مدينة الهوامش"
	sub.add_theme_font_size_override("font_size", 28)
	sub.add_theme_color_override("font_color", Color(0.35, 0.28, 0.22))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var has_save := not GameState.visited_rooms.is_empty()
	if has_save:
		var cont := Button.new()
		var last := RoomData.get_room(GameState.last_room)
		cont.text = "أكمل الرحلة  ·  " + String(last.get("title", ""))
		cont.custom_minimum_size = Vector2(880, 90)
		cont.add_theme_font_size_override("font_size", 36)
		cont.pressed.connect(func() -> void: continue_game.emit())
		box.add_child(cont)
	var fresh := Button.new()
	fresh.text = "رحلة جديدة" if has_save else "ابدأ الرحلة"
	fresh.custom_minimum_size = Vector2(880, 90)
	fresh.add_theme_font_size_override("font_size", 36)
	fresh.pressed.connect(func() -> void: new_game.emit())
	box.add_child(fresh)
	var explored := Label.new()
	explored.text = "المناطق المكتشفة: %d من %d" % [GameState.visited_rooms.size(), RoomData.ROOMS.size()]
	explored.add_theme_font_size_override("font_size", 26)
	explored.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(explored)
	var info := Label.new()
	var unlocked := []
	for k in GameState.unlocked_kinds:
		unlocked.append(WorldPhysics.KIND_NAMES[int(k)])
	info.text = "العلاقات المفتوحة: %s   ·   السطور الأصلية: %d" % ["، ".join(PackedStringArray(unlocked)), GameState.original_lines]
	info.add_theme_font_size_override("font_size", 24)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(info)
