class_name RoomMenu
extends Control
## Title menu: continue the journey or start a new one, and the settings, right from the start.
## The world itself is one connected map.

signal continue_game
signal new_game

var _main_box: VBoxContainer
var _settings_box: VBoxContainer
var _value_labels := {}


func _ready() -> void:
	_build()


func _build() -> void:
	for c in get_children():
		c.queue_free()
	_value_labels.clear()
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
	_main_box = box
	var logo_tex := ArtLibrary.texture("UI/logo.png")
	if logo_tex != null:   # the game's own mark: the arch being written, its star and the quill
		var logo := TextureRect.new()
		logo.texture = logo_tex
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.custom_minimum_size = Vector2(0, get_viewport_rect().size.y * 0.34)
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
	var sett := Button.new()
	sett.text = Lang.t("settings")
	sett.custom_minimum_size = Vector2(620, 84)
	sett.add_theme_font_size_override("font_size", 36)
	sett.pressed.connect(_show_settings.bind(true))
	box.add_child(sett)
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
	var done := Label.new()
	done.text = Lang.t("completion") % int(floor(GameState.completion_percent()))
	done.add_theme_font_size_override("font_size", 26)
	done.add_theme_color_override("font_color", UIStyle.MUTED)
	done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(done)
	var info := Label.new()
	var unlocked := []
	for k in GameState.unlocked_kinds:
		unlocked.append(Lang.kind(int(k)))
	info.text = Lang.t("info_line") % [("، " if not Lang.is_english() else ", ").join(PackedStringArray(unlocked)), GameState.original_lines]
	info.add_theme_font_size_override("font_size", 24)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(info)
	_build_settings(center)
	_show_settings(false)


## The settings page, the same choices as in the pause menu (the button layout is moved in play).
func _build_settings(center: CenterContainer) -> void:
	_settings_box = VBoxContainer.new()
	_settings_box.add_theme_constant_override("separation", 14)
	_settings_box.custom_minimum_size = Vector2(900, 0)
	center.add_child(_settings_box)
	var head := Label.new()
	head.text = Lang.t("settings")
	head.add_theme_font_size_override("font_size", 52)
	head.add_theme_color_override("font_color", UIStyle.GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settings_box.add_child(head)
	_settings_box.add_child(_value_row(Lang.t("volume"), "master_volume", 0.1, 0.0, 1.0, 1.0))
	_settings_box.add_child(_value_row(Lang.t("button_size"), "button_scale", 0.1, 0.6, 1.6, 1.0))
	_settings_box.add_child(_value_row(Lang.t("button_opacity"), "button_opacity", 0.1, 0.15, 1.0, 0.55))
	_settings_box.add_child(_toggle_row(Lang.t("vibration"), "vibration", true))
	_settings_box.add_child(_toggle_row(Lang.t("touch_buttons"), "show_touch_controls", true))
	_settings_box.add_child(_button(Lang.t("language"), func() -> void:
		Lang.toggle()
		_build()
		_show_settings(true)))
	_settings_box.add_child(_button(Lang.t("back"), _show_settings.bind(false)))


func _show_settings(on: bool) -> void:
	_main_box.visible = not on
	_settings_box.visible = on


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 76)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 32)
	if action.is_valid():
		b.pressed.connect(action)
	return b


func _value_row(title: String, key: String, step: float, lo: float, hi: float, dflt: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	if not Lang.is_english():   # Arabic reads from the right: the name first, on the right
		row.layout_direction = Control.LAYOUT_DIRECTION_RTL
	var name_l := Label.new()
	name_l.text = title
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.add_theme_font_size_override("font_size", 32)
	var val := Label.new()
	val.custom_minimum_size = Vector2(120, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.add_theme_font_size_override("font_size", 32)
	val.add_theme_color_override("font_color", UIStyle.GOLD)
	_value_labels[key] = [val, dflt]
	var minus := _button("−", func() -> void: _step(key, -step, lo, hi, dflt))
	var plus := _button("+", func() -> void: _step(key, step, lo, hi, dflt))
	for b in [minus, plus]:
		b.custom_minimum_size.x = 90
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for c in [name_l, minus, val, plus]:
		row.add_child(c)
	_refresh(key)
	return row


func _toggle_row(title: String, key: String, dflt: bool) -> Button:
	var b := _button("", Callable())
	var label := func() -> String:
		return "%s: %s" % [title, Lang.t("on") if bool(SettingsManager.get_value(key, dflt)) else Lang.t("off")]
	b.text = label.call()
	b.pressed.connect(func() -> void:
		SettingsManager.set_value(key, not bool(SettingsManager.get_value(key, dflt)))
		b.text = label.call())
	return b


func _step(key: String, step: float, lo: float, hi: float, dflt: float) -> void:
	SettingsManager.set_value(key, clampf(float(SettingsManager.get_value(key, dflt)) + step, lo, hi))
	_refresh(key)


func _refresh(key: String) -> void:
	var entry: Array = _value_labels[key]
	(entry[0] as Label).text = "%d%%" % int(round(float(SettingsManager.get_value(key, entry[1])) * 100.0))
