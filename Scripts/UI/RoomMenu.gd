class_name RoomMenu
extends Control
## Title menu: continue the journey or start a new one. The world itself is one connected map.

signal continue_game
signal new_game


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.07, 0.15)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var art := ArtLibrary.texture("UI/title_bg.png")
	if art != null:
		var tr := TextureRect.new()
		tr.texture = art
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(tr)
	var shade := ColorRect.new()   # darken the painting so the menu reads
	shade.color = Color(0.03, 0.02, 0.1, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)
	box.draw.connect(func() -> void: UIStyle.ornate_frame(box, Rect2(Vector2(-56, -40), box.size + Vector2(112, 80))))
	var title := Label.new()
	title.text = "THE UNWRITTEN WORLD"
	title.add_theme_font_size_override("font_size", 86)
	title.add_theme_color_override("font_color", UIStyle.PALE)
	title.add_theme_constant_override("outline_size", 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := Label.new()
	sub.text = "العالم غير المكتوب"
	sub.add_theme_font_size_override("font_size", 44)
	sub.add_theme_color_override("font_color", UIStyle.GOLD)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var rule := ColorRect.new()
	rule.color = Color(UIStyle.GOLD, 0.7)
	rule.custom_minimum_size = Vector2(520, 3)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(rule)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 20)
	box.add_child(gap)
	var has_save := not GameState.visited_rooms.is_empty()
	if has_save:
		var cont := Button.new()
		var last := RoomData.get_room(GameState.last_room)
		cont.text = "أكمل الرحلة  ·  " + String(last.get("title", ""))
		cont.custom_minimum_size = Vector2(720, 96)
		cont.add_theme_font_size_override("font_size", 36)
		cont.pressed.connect(func() -> void: continue_game.emit())
		box.add_child(cont)
	var fresh := Button.new()
	fresh.text = "رحلة جديدة" if has_save else "ابدأ الرحلة"
	fresh.custom_minimum_size = Vector2(720, 96)
	fresh.add_theme_font_size_override("font_size", 36)
	fresh.pressed.connect(func() -> void: new_game.emit())
	box.add_child(fresh)
	# the first choice carries a gold diamond marker, as in the art direction's menu
	var first: Button = box.get_child(4) as Button
	if first != null:
		first.draw.connect(func() -> void:
			UIStyle.diamond(first, Vector2(48, first.size.y * 0.5), 20.0, Color(0.05, 0.04, 0.13), UIStyle.GOLD, 2.5)
			UIStyle.bead(first, Vector2(48, first.size.y * 0.5), 7.0))
	var explored := Label.new()
	explored.text = "المناطق المكتشفة: %d من %d" % [GameState.visited_rooms.size(), RoomData.ROOMS.size()]
	explored.add_theme_font_size_override("font_size", 26)
	explored.add_theme_color_override("font_color", UIStyle.MUTED)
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
