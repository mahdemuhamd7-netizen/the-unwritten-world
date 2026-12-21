class_name HUD
extends CanvasLayer
## Health, ink, current relation, reading meter, boss bar, messages, hints and the pause menu.
## Kept to the screen edges so it never covers attacks (fairness rule).

var main: Node
var touch: TouchControls
var room_data: Dictionary = {}
var _shop_map_label: Label
var health := 10
var health_max := 10
var ink_used := 0
var ink_max := 1
var reading := false
var read_ratio := 1.0
var boss_ratio := -1.0
var boss_name := ""
var _draw_layer: Control
var _message: Label
var _hint: Label
var _title: Label
var _kind_label: Label
var hurt_shake := 0.0   ## the head that just lost ink shakes for a moment
var coin_pulse := 0.0   ## a short glow on the gold ink counter after a pickup
var _msg_time := 0.0
var _pause_panel: PanelContainer
var _pause_dim: ColorRect
var _main_page: VBoxContainer
var _settings_page: VBoxContainer
var _tools_page: VBoxContainer
var _value_labels := {}   # setting key -> Label showing its value
var _edit_done: Button
var safe := Vector4(24, 18, 24, 18)   ## left, top, right, bottom margins kept clear (notches, corners)


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	safe = UIStyle.safe_margins(get_viewport())
	_draw_layer = HudDraw.new()
	_draw_layer.hud = self
	add_child(_draw_layer)
	_title = _label(28, Vector2(0, 0))
	_place(_title, Control.PRESET_CENTER_TOP, Vector2(-500, safe.y + 4), Vector2(1000, 40))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kind_label = _label(26, Vector2(safe.x + 24, safe.y + 200))
	_kind_label.visible = false   # the relation diamonds in the status block show this now
	_message = _label(40, Vector2.ZERO)
	_place(_message, Control.PRESET_CENTER, Vector2(-700, -300), Vector2(1400, 120))
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = _label(24, Vector2.ZERO)
	_place(_hint, Control.PRESET_CENTER_BOTTOM, Vector2(-450, -70 - safe.w), Vector2(900, 60))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var pause_btn := Button.new()
	pause_btn.text = "II"
	pause_btn.add_theme_font_size_override("font_size", 34)
	pause_btn.text = ""   # drawn as a gold diamond by HudDraw; the button is an invisible touch area
	for st in ["normal", "pressed", "hover", "focus"]:
		pause_btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_place(pause_btn, Control.PRESET_TOP_RIGHT, Vector2(-100 - safe.z, safe.y), Vector2(96, 96))
	pause_btn.pressed.connect(toggle_pause)
	add_child(pause_btn)
	_build_pause_menu()
	_build_shop()
	EventBus.coins_changed.connect(func(_t: int) -> void: coin_pulse = 0.35)
	EventBus.player_health_changed.connect(_on_health)
	EventBus.ink_changed.connect(_on_ink)
	EventBus.relation_type_changed.connect(_on_kind)
	EventBus.reading_changed.connect(_on_reading)
	EventBus.boss_health_changed.connect(_on_boss_health)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.boss_bar.connect(func(n: String, r: float) -> void:
		boss_name = n
		boss_ratio = r)
	EventBus.message.connect(show_message)
	EventBus.link_rejected.connect(_on_rejected)
	EventBus.item_collected.connect(_on_item)


## Item banner: the icon, the name and one line about what it does, centre screen for 3 seconds.
func _on_item(kind: String, title: String, text: String) -> void:
	var info := ItemCatalog.info(kind)
	var panel := PanelContainer.new()
	var frame := ArtLibrary.texture("UI/panel.png")
	if frame != null:
		var sb := StyleBoxTexture.new()
		sb.texture = frame
		sb.texture_margin_left = 48
		sb.texture_margin_right = 48
		sb.texture_margin_top = 48
		sb.texture_margin_bottom = 48
		sb.content_margin_left = 36
		sb.content_margin_right = 36
		sb.content_margin_top = 24
		sb.content_margin_bottom = 24
		panel.add_theme_stylebox_override("panel", sb)
	_place(panel, Control.PRESET_CENTER, Vector2(-430, -150), Vector2(860, 300))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	panel.add_child(row)
	var icon := TextureRect.new()
	var frames := ArtLibrary.frames("Items", String(info["sprite"]))
	if not frames.is_empty():
		icon.texture = frames[0]
	icon.custom_minimum_size = Vector2(160, 160)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 46)
	t.add_theme_color_override("font_color", Color(0.25, 0.15, 0.08))
	col.add_child(t)
	var d := Label.new()
	d.text = text
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 28)
	d.add_theme_color_override("font_color", Color(0.3, 0.24, 0.2))
	col.add_child(d)
	add_child(panel)
	panel.modulate.a = 0.0
	panel.pivot_offset = Vector2(430, 150)
	panel.scale = Vector2(0.85, 0.85)
	var tw := panel.create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.25)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var out := panel.create_tween()
	out.tween_interval(3.0)
	out.tween_property(panel, "modulate:a", 0.0, 0.5)
	out.tween_callback(panel.queue_free)


func _on_health(c: int, m: int) -> void:
	if c < health:
		hurt_shake = 0.35
	health = c
	health_max = m


func _on_ink(u: int, m: int) -> void:
	ink_used = u
	ink_max = m


func _on_reading(on: bool, r: float) -> void:
	reading = on
	read_ratio = r


func _on_boss_health(c: float, m: float) -> void:
	boss_ratio = c / m


func _on_boss_defeated(_id: String) -> void:
	boss_ratio = -1.0


func _on_rejected(reason: String) -> void:
	show_message(reason, 1.6)

func setup(data: Dictionary, player: PlayerController, p_touch: TouchControls) -> void:
	room_data = data
	touch = p_touch
	_player = player
	# a platformer tells nothing in words: no room names, no puzzle numbers, no hints on screen
	_title.visible = false
	_hint.visible = false
	health = int(player.health.current * 2.0)
	health_max = int(player.health.maximum * 2.0)
	ink_used = SeamManager.player_ink_used()
	ink_max = SeamManager.ink_total()
	if data.has("boss"):
		boss_name = Lang.t("boss_calligrapher")
	_on_kind(SeamManager.current_kind)


## Anchors a control to a preset and offsets it from that anchor point (works on any screen size).
func _place(c: Control, preset: int, offset: Vector2, box: Vector2) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = offset.x
	c.offset_top = offset.y
	c.offset_right = offset.x + box.x
	c.offset_bottom = offset.y + box.y


func _label(font_size: int, pos: Vector2) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)   # colours come from UIStyle (pale on a dark outline)
	l.add_theme_constant_override("outline_size", 8)
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _on_kind(kind: int) -> void:
	if SeamManager.allowed_kinds.is_empty():
		_kind_label.text = ""
		return
	_kind_label.text = Lang.kind(kind)   # hidden label; the relation diamonds show it
	_kind_label.add_theme_color_override("font_color", WorldPhysics.KIND_COLORS[kind].lightened(0.35))


func show_message(text: String, seconds: float) -> void:
	_message.text = text
	_message.modulate.a = 1.0
	_msg_time = seconds


func _process(delta: float) -> void:
	var real_dt := delta / maxf(Engine.time_scale, 0.01)
	coin_pulse = maxf(coin_pulse - real_dt, 0.0)
	_tick_say(real_dt)
	hurt_shake = maxf(hurt_shake - real_dt, 0.0)
	if _msg_time > 0.0:
		_msg_time -= real_dt
		_message.modulate.a = clampf(_msg_time / 0.5, 0.0, 1.0)
	if Input.is_action_just_pressed("pause"):
		toggle_pause()
	elif Input.is_action_just_pressed("map") and not get_tree().paused:
		main.show_map()
	elif Input.is_action_just_pressed("inventory") and not get_tree().paused:
		open_inventory()
	_draw_layer.queue_redraw()


var _inventory: Inventory


## The satchel: tools, relations, items and belongings, over a paused world.
func open_inventory() -> void:
	if _inventory != null or (touch != null and touch.editing):
		return
	get_tree().paused = true
	_inventory = Inventory.new()
	_inventory.at_lectern = _lectern != null and is_instance_valid(_lectern)
	if _inventory.at_lectern:
		_inventory.page = 3   # resting at a lectern: the satchel opens on the upgrades
	_inventory.closed.connect(func() -> void:
		_inventory.queue_free()
		_inventory = null
		get_tree().paused = false
		if not room_data.is_empty():
			SeamManager.set_allowed(Room.relation_kinds(room_data))
		EventBus.tools_changed.emit())
	add_child(_inventory)


func toggle_pause() -> void:
	if touch != null and touch.editing:
		return
	var p := not get_tree().paused
	get_tree().paused = p
	_pause_panel.visible = p
	_pause_dim.visible = p
	if touch != null:   # thumbs off the glass while the menu is open
		touch.modulate.a = 0.0 if p else 1.0
	_draw_layer.modulate.a = 0.35 if p else 1.0
	if p:
		_show_settings(false)
		_completion_label.text = Lang.t("completion") % int(floor(GameState.completion_percent()))


var _completion_label: Label


func _build_pause_menu() -> void:
	var view := get_viewport().get_visible_rect().size
	var h := minf(860.0, view.y - safe.y - safe.w - 60.0)
	_pause_dim = ColorRect.new()   # the world sinks into night behind the menu
	_pause_dim.color = Color(0.015, 0.015, 0.04, 0.78)
	_pause_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_dim.visible = false
	add_child(_pause_dim)
	_pause_panel = PanelContainer.new()
	_place(_pause_panel, Control.PRESET_CENTER, Vector2(-400, -h * 0.5), Vector2(800, h))
	_pause_panel.visible = false
	_pause_panel.theme = UIStyle.theme()   # a CanvasLayer does not pass the window's theme down
	_pause_panel.draw.connect(func() -> void: UIStyle.arch_frame(_pause_panel, Rect2(Vector2.ZERO, _pause_panel.size)))
	add_child(_pause_panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	_pause_panel.add_child(outer)
	var head := Label.new()
	head.text = Lang.t("paused")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 44)
	head.add_theme_color_override("font_color", UIStyle.GOLD)
	outer.add_child(head)
	_completion_label = Label.new()   # the whole game's completion, refreshed each time the menu opens
	_completion_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_completion_label.add_theme_font_size_override("font_size", 26)
	_completion_label.add_theme_color_override("font_color", UIStyle.MUTED)
	outer.add_child(_completion_label)
	var rule := ColorRect.new()
	rule.color = Color(UIStyle.GOLD, 0.6)
	rule.custom_minimum_size = Vector2(0, 2)
	outer.add_child(rule)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pages)
	_main_page = VBoxContainer.new()
	_main_page.add_theme_constant_override("separation", 12)
	pages.add_child(_main_page)
	for it in [[Lang.t("continue"), toggle_pause], [Lang.t("tools"), _show_tools], [Lang.t("map"), _menu_map], [Lang.t("restart"), _menu_restart],
			[Lang.t("settings"), _show_settings.bind(true)], [Lang.t("main_menu"), _menu_rooms]]:
		_main_page.add_child(_menu_button(String(it[0]), it[1] as Callable, 64))
	_tools_page = VBoxContainer.new()
	_tools_page.add_theme_constant_override("separation", 10)
	_tools_page.visible = false
	pages.add_child(_tools_page)
	_settings_page = VBoxContainer.new()
	_settings_page.add_theme_constant_override("separation", 10)
	_settings_page.visible = false
	pages.add_child(_settings_page)
	_settings_page.add_child(_value_row(Lang.t("button_size"), "button_scale", 0.1, 0.6, 1.6, 1.0))
	_settings_page.add_child(_value_row(Lang.t("button_opacity"), "button_opacity", 0.1, 0.15, 1.0, 0.55))
	_settings_page.add_child(_value_row(Lang.t("volume"), "master_volume", 0.1, 0.0, 1.0, 1.0))
	_settings_page.add_child(_toggle_row(Lang.t("vibration"), "vibration", true))
	_settings_page.add_child(_toggle_row(Lang.t("touch_buttons"), "show_touch_controls", true))
	_settings_page.add_child(_menu_button(Lang.t("edit_layout"), _start_edit, 58))
	_settings_page.add_child(_menu_button(Lang.t("reset_layout"), _reset_layout, 58))
	_settings_page.add_child(_menu_button(Lang.t("language"), _switch_language, 58))
	_settings_page.add_child(_menu_button(Lang.t("back"), _show_settings.bind(false), 58))
	_edit_done = Button.new()
	_edit_done.text = Lang.t("edit_done")
	_edit_done.add_theme_font_size_override("font_size", 34)
	_place(_edit_done, Control.PRESET_CENTER_TOP, Vector2(-170, safe.y + 120), Vector2(340, 84))
	_edit_done.visible = false
	_edit_done.pressed.connect(_end_edit)
	add_child(_edit_done)


func _menu_button(text: String, action: Callable, height: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 32)
	if action.is_valid():
		b.pressed.connect(action)
	return b


## One settings line: name, then [-] value [+]. Big touch targets.
func _value_row(title: String, key: String, step: float, lo: float, hi: float, dflt: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var name_l := Label.new()
	name_l.text = title
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.add_theme_font_size_override("font_size", 30)
	var minus := _menu_button("−", _step.bind(key, -step, lo, hi, dflt), 60)
	minus.custom_minimum_size.x = 80
	minus.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var val := Label.new()
	val.custom_minimum_size = Vector2(110, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.add_theme_font_size_override("font_size", 30)
	val.add_theme_color_override("font_color", UIStyle.GOLD)
	_value_labels[key] = [val, dflt]
	var plus := _menu_button("+", _step.bind(key, step, lo, hi, dflt), 60)
	plus.custom_minimum_size.x = 80
	plus.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for c in [name_l, minus, val, plus]:
		row.add_child(c)
	_refresh_value(key)
	return row


func _toggle_row(title: String, key: String, dflt: bool) -> Button:
	var b := _menu_button("", Callable(), 58)
	b.pressed.connect(func() -> void:
		SettingsManager.set_value(key, not bool(SettingsManager.get_value(key, dflt)))
		b.text = "%s: %s" % [title, Lang.t("on") if bool(SettingsManager.get_value(key, dflt)) else Lang.t("off")])
	b.text = "%s: %s" % [title, Lang.t("on") if bool(SettingsManager.get_value(key, dflt)) else Lang.t("off")]
	return b


func _step(key: String, step: float, lo: float, hi: float, dflt: float) -> void:
	SettingsManager.set_value(key, clampf(float(SettingsManager.get_value(key, dflt)) + step, lo, hi))
	_refresh_value(key)


func _refresh_value(key: String) -> void:
	var entry: Array = _value_labels[key]
	(entry[0] as Label).text = "%d%%" % int(round(float(SettingsManager.get_value(key, entry[1])) * 100.0))


func _show_settings(on: bool) -> void:
	_main_page.visible = not on
	_settings_page.visible = on
	_tools_page.visible = false


## The Tools page: every tool found, with its charges, and two buttons that put it in belt slot
## 1 or 2. The player builds his own loadout; the slot a tool already sits in is lit gold.
func _show_tools() -> void:
	_main_page.visible = false
	_settings_page.visible = false
	_tools_page.visible = true
	for c in _tools_page.get_children():
		c.queue_free()
	var help := Label.new()
	help.text = Lang.t("tools_help") if not GameState.tools_owned.is_empty() else Lang.t("tools_none")
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_font_size_override("font_size", 26)
	help.add_theme_color_override("font_color", UIStyle.MUTED)
	_tools_page.add_child(help)
	for t in GameState.tools_owned:
		var tool := String(t)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(70, 70)
		icon.draw.connect(func() -> void:
			UIStyle.diamond(icon, Vector2(35, 35), 32.0, Color(0.05, 0.04, 0.13), UIStyle.GOLD, 2.0)
			ToolArt.draw(icon, tool, Vector2(35, 35), 0.9, 1.0, -PI * 0.25 if tool == "nib" else 0.0))
		row.add_child(icon)
		var name_l := Label.new()
		name_l.text = "%s  %d/%d" % [ToolArt.tool_name(tool), int(GameState.tool_charges.get(tool, 0)), GameState.max_charges(tool)]
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.add_theme_font_size_override("font_size", 28)
		row.add_child(name_l)
		for slot in range(2):
			var b := _menu_button(Lang.t("slot_%d" % (slot + 1)), Callable(), 64)
			b.custom_minimum_size.x = 80
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			if String(GameState.belt[slot]) == tool:
				b.add_theme_stylebox_override("normal", UIStyle.box(Color(0.3, 0.22, 0.08, 0.95), UIStyle.GOLD, 3, 10))
			b.pressed.connect(func() -> void:
				GameState.equip(tool, slot)
				_show_tools())
			row.add_child(b)
		_tools_page.add_child(row)
	_tools_page.add_child(_menu_button(Lang.t("back"), _show_settings.bind(false), 58))


func _menu_restart() -> void:
	get_tree().paused = false
	main.restart_room()


## A context button (rest at a lectern, shop at the cartographer): a dark pill with a gold edge, a
## gold diamond holding a small drawing on the leading side, and a slow breathing glow.
func _prompt_button(text: String, glyph: String) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 36)
	b.add_theme_color_override("font_color", UIStyle.PALE)
	var pad := Vector2(30, 10)
	var normal := UIStyle.box(Color(0.04, 0.035, 0.1, 0.92), UIStyle.GOLD, 2, 46, pad)
	normal.content_margin_left = 92.0
	var pressed := UIStyle.box(Color(0.2, 0.15, 0.32, 0.98), UIStyle.GOLD, 3, 46, pad)
	pressed.content_margin_left = 92.0
	for st in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(st, normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.draw.connect(func() -> void:
		var tt := Time.get_ticks_msec() / 1000.0
		var c := Vector2(48, b.size.y * 0.5)
		b.draw_circle(c, 40.0 + 3.0 * sin(tt * 2.5), Color(1.0, 0.8, 0.4, 0.12 + 0.06 * sin(tt * 2.5)))
		UIStyle.diamond(b, c, 32.0, Color(0.06, 0.05, 0.14), UIStyle.GOLD, 2.5)
		if glyph == "candle":
			b.draw_rect(Rect2(c + Vector2(-6, -4), Vector2(12, 18)), UIStyle.PALE)
			var fl := 1.0 + 0.15 * sin(tt * 11.0)
			b.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -20 * fl), c + Vector2(6, -8), c + Vector2(0, -4), c + Vector2(-6, -8)]), Color(1.0, 0.75, 0.3))
			b.draw_circle(c + Vector2(0, -10), 10.0, Color(1.0, 0.85, 0.4, 0.3))
		else:
			b.draw_rect(Rect2(c + Vector2(-14, -9), Vector2(26, 18)), UIStyle.PALE)
			b.draw_circle(c + Vector2(-14, 0), 9.0, UIStyle.PALE.darkened(0.1))
			b.draw_arc(c + Vector2(-14, 0), 9.0, 0.0, TAU, 14, Color(0.08, 0.07, 0.15), 2.0, true)
			b.draw_polyline(PackedVector2Array([c + Vector2(-4, 4), c + Vector2(2, -3), c + Vector2(8, 2)]), Color(0.8, 0.25, 0.2), 2.0, true)
		# gold beads at both ends of the pill
		UIStyle.bead(b, Vector2(b.size.x - 4, b.size.y * 0.5), 6.0))
	b.set_process(true)
	var redraw := Timer.new()   # keeps the glow breathing
	redraw.wait_time = 0.05
	redraw.autostart = true
	redraw.timeout.connect(b.queue_redraw)
	b.add_child(redraw)
	return b


func _switch_language() -> void:
	Lang.toggle()
	_pause_panel.queue_free()
	_edit_done.queue_free()
	_build_pause_menu()
	_pause_panel.visible = true
	_show_settings(true)
	_shop_btn.text = Lang.t("shop")
	_rest_btn.text = Lang.t("rest")


func _menu_map() -> void:
	toggle_pause()
	main.show_map()


# --- the cartographer's shop ------------------------------------------------------------------
var _shop_btn: Button
var _shop_panel: PanelContainer
var _shop_status: Label
var _shop_buy: Button
var _shop_say: Label
var _shop_rows: Array[Button] = []
var _say_lines := PackedStringArray()
var _say_i := 0
var _say_t := 0.0
var _met_cartographer := false
var _rest_btn: Button
var _lectern: Node = null
var _player: PlayerController


## The cartographer speaks: lines appear letter by letter; tapping the line shows the next one.
func _say(key: String) -> void:
	_say_lines = Lang.lines(key)
	_say_i = 0
	_say_t = 0.0


func _tick_say(dt: float) -> void:
	if _shop_say == null or not _shop_panel.visible or _say_i >= _say_lines.size():
		return
	_say_t += dt
	var line := _say_lines[_say_i]
	var n := mini(line.length(), int(_say_t * 40.0))
	_shop_say.text = line.substr(0, n)
	if n >= line.length() and _say_t > line.length() / 40.0 + 2.2 and _say_i < _say_lines.size() - 1:
		_say_i += 1
		_say_t = 0.0


func _build_shop() -> void:
	_shop_btn = _prompt_button(Lang.t("shop"), "map")
	_place(_shop_btn, Control.PRESET_CENTER_BOTTOM, Vector2(-160, -160 - safe.w), Vector2(320, 92))
	_shop_btn.visible = false
	_shop_btn.pressed.connect(_open_shop)
	add_child(_shop_btn)
	_shop_panel = PanelContainer.new()
	_place(_shop_panel, Control.PRESET_CENTER, Vector2(-600, -360), Vector2(1200, 720))
	_shop_panel.visible = false
	_shop_panel.theme = UIStyle.theme()
	_shop_panel.draw.connect(func() -> void: UIStyle.arch_frame(_shop_panel, Rect2(Vector2.ZERO, _shop_panel.size)))
	add_child(_shop_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 34)
	_shop_panel.add_child(row)
	# her face, close: the cracked half-mask in the lamplight
	var face := TextureRect.new()
	face.texture = ArtLibrary.texture("NPC/cartographer_portrait.png")
	face.custom_minimum_size = Vector2(300, 300)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	face.draw.connect(func() -> void:
		face.draw_rect(Rect2(Vector2(-6, -6), face.size + Vector2(12, 12)), UIStyle.GOLD, false, 2.5)
		face.draw_rect(Rect2(Vector2(4, 4), face.size - Vector2(8, 8)), Color(UIStyle.GOLD, 0.45), false, 1.5)
		UIStyle.bead(face, Vector2(face.size.x * 0.5, -6), 7.0)
		UIStyle.bead(face, Vector2(face.size.x * 0.5, face.size.y + 6), 7.0))
	row.add_child(face)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)
	var head := Label.new()
	head.text = Lang.t("cartographer")
	head.add_theme_font_size_override("font_size", 44)
	head.add_theme_color_override("font_color", UIStyle.GOLD)
	box.add_child(head)
	_shop_say = Label.new()
	_shop_say.add_theme_font_size_override("font_size", 28)
	_shop_say.add_theme_color_override("font_color", UIStyle.PALE)
	_shop_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shop_say.custom_minimum_size = Vector2(0, 84)
	box.add_child(_shop_say)
	var goods: Array = [["UI/shop_map.png", "shop_map_title", "map_desc", GameState.map_price(_region()), _buy_map],
		["Items/tool_spool.png", "refill_title", "refill_desc", GameState.REFILL_PRICE, _buy_refill]]
	_shop_rows.clear()
	for g: Array in goods:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 18)
		var icon := TextureRect.new()
		icon.texture = ArtLibrary.texture(String(g[0]))
		icon.custom_minimum_size = Vector2(92, 92)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		line.add_child(icon)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t := Label.new()
		t.text = Lang.t(String(g[1])) if String(g[1]) != "shop_map_title" else Lang.t("shop_map_title") % Lang.region(_region())
		if String(g[1]) == "shop_map_title":
			_shop_map_label = t
		t.add_theme_font_size_override("font_size", 32)
		words.add_child(t)
		var d := Label.new()
		d.text = Lang.t(String(g[2]))
		d.add_theme_font_size_override("font_size", 24)
		d.add_theme_color_override("font_color", UIStyle.MUTED)
		words.add_child(d)
		line.add_child(words)
		var buy := _menu_button(Lang.t("price") % int(g[3]), g[4], 84.0)
		buy.custom_minimum_size.x = 250
		buy.size_flags_horizontal = Control.SIZE_SHRINK_END
		line.add_child(buy)
		box.add_child(line)
		_shop_rows.append(buy)
	_shop_status = Label.new()
	_shop_status.add_theme_font_size_override("font_size", 26)
	_shop_status.add_theme_color_override("font_color", UIStyle.MUTED)
	box.add_child(_shop_status)
	_shop_buy = _shop_rows[0]
	box.add_child(_menu_button(Lang.t("back"), _close_shop, 80.0))
	EventBus.vendor_near.connect(func(near: bool) -> void: _shop_btn.visible = near and not _shop_panel.visible)
	_rest_btn = _prompt_button(Lang.t("rest"), "candle")
	_place(_rest_btn, Control.PRESET_CENTER_BOTTOM, Vector2(-160, -160 - safe.w), Vector2(320, 92))
	_rest_btn.visible = false
	_rest_btn.pressed.connect(func() -> void:
		if _lectern != null and is_instance_valid(_lectern) and _player != null:
			_lectern.call("rest", _player)
			_rest_btn.visible = false)
	add_child(_rest_btn)
	EventBus.lectern_near.connect(func(l: Node) -> void:
		_lectern = l
		_rest_btn.visible = l != null)


func _refresh_shop() -> void:
	_shop_status.text = Lang.t("have") % GameState.coins
	var region := _region()
	if _shop_map_label != null:
		_shop_map_label.text = Lang.t("shop_map_title") % Lang.region(region)
	_shop_rows[0].disabled = GameState.has_region_map(region) or GameState.coins < GameState.map_price(region)
	_shop_rows[0].text = Lang.t("have_map") if GameState.has_region_map(region) else Lang.t("price") % GameState.map_price(region)
	var full := true
	for t in GameState.tools_owned:
		if int(GameState.tool_charges.get(t, 0)) < GameState.max_charges(String(t)):
			full = false
	_shop_rows[1].disabled = full or GameState.coins < GameState.REFILL_PRICE
	_shop_rows[1].text = Lang.t("refill_none") if full else Lang.t("price") % GameState.REFILL_PRICE


func _open_shop() -> void:
	get_tree().paused = true
	_shop_btn.visible = false
	_refresh_shop()
	if GameState.has_region_map(_region()):
		_say("cartographer_after")
	elif not _met_cartographer:
		_say("cartographer_greet")
	elif GameState.coins < GameState.map_price(_region()):
		_say("cartographer_poor")
	else:
		_say("cartographer_greet")
	_met_cartographer = true
	_shop_panel.visible = true


func _close_shop() -> void:
	_shop_panel.visible = false
	get_tree().paused = false
	_shop_btn.visible = true


func _buy_refill() -> void:
	if GameState.buy_refill():
		AudioManager.play("item_get")
		_say("cartographer_thanks")
	_refresh_shop()


func _region() -> String:
	return String(room_data.get("region", "city")) if room_data != null else "city"


func _buy_map() -> void:
	if GameState.buy_map(_region()):
		AudioManager.play("item_get")
		_say("cartographer_thanks")
	_refresh_shop()


func _menu_rooms() -> void:
	get_tree().paused = false
	main.show_menu()


func _reset_layout() -> void:
	if touch != null:
		touch.reset_layout()


func _start_edit() -> void:
	if touch == null:
		return
	touch.editing = true
	_pause_panel.visible = false
	_edit_done.visible = true


func _end_edit() -> void:
	touch.editing = false
	SettingsManager.save()
	_edit_done.visible = false
	_pause_panel.visible = true
