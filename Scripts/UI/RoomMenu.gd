class_name RoomMenu
extends Control
## Title menu: continue the journey or start a new one. The world itself is one connected map.

signal continue_game
signal new_game


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UIStyle.theme()   # under a CanvasLayer the window's theme does not reach this menu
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
	var logo_tex := ArtLibrary.texture("UI/logo.png")
	if logo_tex != null:   # the game's own mark: the arch being written, its star and the quill
		var logo := TextureRect.new()
		logo.texture = logo_tex
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.custom_minimum_size = Vector2(0, get_viewport_rect().size.y * 0.42)
		logo.size_flags_horizontal = Control.SIZE_FILL
		box.add_child(logo)
	else:
		var title := Label.new()
		title.text = "PALIMORIA"
		title.add_theme_font_size_override("font_size", 86)
		title.add_theme_color_override("font_color", UIStyle.PALE)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(title)
	var sub := Label.new()
	sub.text = Lang.t("subtitle")
	sub.add_theme_font_size_override("font_size", 40)
	sub.add_theme_color_override("font_color", UIStyle.GOLD)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 20)
	box.add_child(gap)
	var has_save := not GameState.visited_rooms.is_empty()
	if has_save:
		var cont := Button.new()
		cont.text = Lang.t("continue_journey")
		cont.custom_minimum_size = Vector2(620, 84)
		cont.add_theme_font_size_override("font_size", 36)
		cont.pressed.connect(func() -> void: continue_game.emit())
		box.add_child(cont)
	var fresh := Button.new()
	fresh.text = Lang.t("new_journey") if has_save else Lang.t("begin")
	fresh.custom_minimum_size = Vector2(620, 84)
	fresh.add_theme_font_size_override("font_size", 36)
	fresh.pressed.connect(func() -> void: new_game.emit())
	box.add_child(fresh)
	# the first choice carries a gold diamond marker, as in the art direction's menu
	var first: Button = null
	for ch in box.get_children():
		if ch is Button:
			first = ch as Button
			break
	if first != null:
		first.draw.connect(func() -> void:
			UIStyle.diamond(first, Vector2(48, first.size.y * 0.5), 20.0, Color(0.05, 0.04, 0.13), UIStyle.GOLD, 2.5)
			UIStyle.bead(first, Vector2(48, first.size.y * 0.5), 7.0))
	var explored := Label.new()
	explored.text = Lang.t("explored") % [GameState.visited_rooms.size(), RoomData.ROOMS.size()]
	explored.add_theme_font_size_override("font_size", 26)
	explored.add_theme_color_override("font_color", UIStyle.MUTED)
	explored.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(explored)
	var info := Label.new()
	var unlocked := []
	for k in GameState.unlocked_kinds:
		unlocked.append(Lang.kind(int(k)))
	info.text = Lang.t("info_line") % [("، " if not Lang.is_english() else ", ").join(PackedStringArray(unlocked)), GameState.original_lines]
	info.add_theme_font_size_override("font_size", 24)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(info)
