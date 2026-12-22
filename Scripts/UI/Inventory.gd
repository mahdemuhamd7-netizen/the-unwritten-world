class_name Inventory
extends Control
## The satchel (Dec 21, the owner: one button for everything the hero carries): four pages,
## Tools (put them in the belt's two slots), Relations (choose the four on the reading wheel),
## Items (what was found and what it does) and Belongings (golden ink, maps by region, bosses).
## The game holds still while it is open.

signal closed

const PAGES := ["inv_tools", "inv_relations", "inv_items", "inv_upgrades", "inv_general"]
var at_lectern := false   ## upgrades are bought only while resting at a lectern
var page := 0
var _body: VBoxContainer
var _tabs: Array[Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UIStyle.theme()
	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.015, 0.04, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -760
	panel.offset_right = 760
	panel.offset_top = -470
	panel.offset_bottom = 470
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.draw.connect(func() -> void: UIStyle.arch_frame(panel, Rect2(Vector2.ZERO, panel.size)))
	add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 70 if side != "top" else 110)
	panel.add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 16)
	margin.add_child(outer)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 12)
	if not Lang.is_english():
		tabs.layout_direction = Control.LAYOUT_DIRECTION_RTL
	outer.add_child(tabs)
	for i in range(PAGES.size()):
		var b := Button.new()
		b.text = Lang.t(PAGES[i])
		b.custom_minimum_size = Vector2(0, 76)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 32)
		b.pressed.connect(show_page.bind(i))
		tabs.add_child(b)
		_tabs.append(b)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	scroll.add_child(_body)
	var back := Button.new()
	back.text = Lang.t("back")
	back.custom_minimum_size = Vector2(0, 76)
	back.add_theme_font_size_override("font_size", 32)
	back.pressed.connect(func() -> void: closed.emit())
	outer.add_child(back)
	show_page(page)


func show_page(i: int) -> void:
	page = i
	for t in range(_tabs.size()):
		if t == i:
			_tabs[t].add_theme_stylebox_override("normal", UIStyle.box(Color(0.3, 0.22, 0.08, 0.95), UIStyle.GOLD, 3, 10))
		else:
			_tabs[t].remove_theme_stylebox_override("normal")
	for c in _body.get_children():
		c.queue_free()
	match i:
		0: _tools()
		1: _relations()
		2: _items()
		3: _upgrades()
		_: _general()


func _row(icon_draw: Callable, title: String, text: String, trailing: Array = []) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	if not Lang.is_english():
		row.layout_direction = Control.LAYOUT_DIRECTION_RTL
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(96, 96)
	icon.draw.connect(icon_draw.bind(icon))
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 32)
	t.add_theme_color_override("font_color", UIStyle.PALE)
	words.add_child(t)
	if text != "":
		var d := Label.new()
		d.text = text
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.add_theme_font_size_override("font_size", 24)
		d.add_theme_color_override("font_color", UIStyle.MUTED)
		words.add_child(d)
	row.add_child(words)
	for c in trailing:
		row.add_child(c)
	return row


func _small(text: String, action: Callable, lit := false, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(130, 76)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 28)
	b.disabled = not enabled
	if lit:
		b.add_theme_stylebox_override("normal", UIStyle.box(Color(0.3, 0.22, 0.08, 0.95), UIStyle.GOLD, 3, 10))
	b.pressed.connect(action)
	return b


func _empty(key: String) -> void:
	var l := Label.new()
	l.text = Lang.t(key)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", UIStyle.MUTED)
	_body.add_child(l)


func _tools() -> void:
	if GameState.tools_owned.is_empty():
		_empty("tools_none")
		return
	_empty("tools_help")
	for t in GameState.tools_owned:
		var tool := String(t)
		var info := ItemCatalog.info("tool_" + tool)
		var slots: Array = []
		for slot in range(2):
			slots.append(_small(Lang.t("slot_%d" % (slot + 1)), func() -> void:
				GameState.equip(tool, slot)
				show_page(0), String(GameState.belt[slot]) == tool))
		var charges := "  %d/%d" % [int(GameState.tool_charges.get(tool, 0)), GameState.max_charges(tool)]
		_body.add_child(_row(func(ic: Control) -> void:
			UIStyle.diamond(ic, Vector2(48, 48), 44.0, Color(0.05, 0.04, 0.13), UIStyle.GOLD, 2.0)
			ToolArt.draw(ic, tool, Vector2(48, 48), 1.1, 1.0, -PI * 0.25 if tool == "nib" else 0.0),
			String(info["title"]) + charges, String(info["text"]), slots))


func _relations() -> void:
	_empty("inv_wheel_help")
	var on := GameState.equipped_kinds()
	for k in GameState.unlocked_kinds:
		var kind := int(k)
		var text := Lang.t("kind_desc_0") if kind == 0 else String(ItemCatalog.info("seal_" + WorldPhysics.KIND_KEYS[kind]).get("text", ""))
		var col: Color = WorldPhysics.KIND_COLORS[kind]
		var trailing: Array = []
		if kind != 0:
			trailing.append(_small(Lang.t("inv_on") if on.has(kind) else Lang.t("inv_off"), func() -> void:
				GameState.toggle_equipped(kind)
				show_page(1), on.has(kind), on.has(kind) or on.size() < GameState.WHEEL_SLOTS))
		_body.add_child(_row(func(ic: Control) -> void:
			var tex := ArtLibrary.texture("Items/wax_seal_%s_0.png" % WorldPhysics.KIND_KEYS[kind]) if kind != 0 else null
			if tex != null:
				ic.draw_texture_rect(tex, Rect2(Vector2.ZERO, Vector2(96, 96)), false)
			else:
				UIStyle.diamond(ic, Vector2(48, 48), 40.0, Color(col, 0.9), UIStyle.GOLD, 3.0),
			Lang.kind(kind), text, trailing))


func _items() -> void:
	var rows := [["heart_shard", GameState.heart_shards, "  %d/4" % (GameState.heart_shards % 4)],
		["ink_vessel", GameState.ink_vessels, "  ×%d" % GameState.ink_vessels],
		["line", GameState.original_lines, "  ×%d" % GameState.original_lines],
		["quill", 1 if GameState.has_quill else 0, ""]]
	var any := false
	for r in rows:
		if int(r[1]) <= 0:
			continue
		any = true
		var info := ItemCatalog.info(String(r[0]))
		var sprite := String(info.get("sprite", ""))
		_body.add_child(_row(func(ic: Control) -> void:
			var tex := ArtLibrary.texture("Items/%s_0.png" % sprite) if sprite != "" else null
			if tex != null:
				ic.draw_texture_rect(tex, Rect2(Vector2.ZERO, Vector2(96, 96)), false)
			else:
				UIStyle.diamond(ic, Vector2(48, 48), 36.0, Color(0.05, 0.04, 0.13), UIStyle.GOLD, 2.0),
			String(info["title"]) + String(r[2]), String(info["text"])))
	if not any:
		_empty("inv_items_none")


func _upgrades() -> void:
	_empty("inv_upgrades_help" if at_lectern else "inv_upgrades_away")
	var rows: Array = [["sword", Lang.t("upg_sword") % (GameState.sword_level + 1), Lang.t("upg_sword_text")]]
	for t in GameState.tools_owned:
		rows.append([String(t), "%s  %d" % [ToolArt.tool_name(String(t)), GameState.max_charges(String(t))], Lang.t("upg_tool_text")])
	for r in rows:
		var what := String(r[0])
		var cost := GameState.upgrade_cost(what)
		var b := _small(Lang.t("price") % cost if cost >= 0 else Lang.t("upg_max"), func() -> void:
			if GameState.buy_upgrade(what):
				AudioManager.play("item_get")
				show_page(3), false, at_lectern and cost >= 0 and GameState.coins >= cost)
		b.custom_minimum_size.x = 260
		_body.add_child(_row(func(ic: Control) -> void:
			UIStyle.diamond(ic, Vector2(48, 48), 44.0, Color(0.05, 0.04, 0.13), UIStyle.GOLD, 2.0)
			if what == "sword":
				ic.draw_line(Vector2(26, 70), Vector2(72, 24), UIStyle.PALE, 6.0)
				ic.draw_line(Vector2(30, 52), Vector2(44, 66), UIStyle.GOLD, 5.0)
			else:
				ToolArt.draw(ic, what, Vector2(48, 48), 1.1, 1.0, -PI * 0.25 if what == "nib" else 0.0),
			String(r[1]), String(r[2]), [b]))


func _general() -> void:
	_body.add_child(_row(func(ic: Control) -> void:
		ic.draw_circle(Vector2(48, 48), 30.0, Color(0.96, 0.77, 0.34))
		ic.draw_circle(Vector2(48, 48), 20.0, Color(0.7, 0.5, 0.15)),
		Lang.t("have") % GameState.coins, Lang.t("inv_coins_text")))
	var charted := PackedStringArray()
	for reg in GameState.maps:
		charted.append(Lang.region(String(reg)))
	_body.add_child(_row(func(ic: Control) -> void:
		var tex := ArtLibrary.texture("UI/shop_map.png")
		if tex != null:
			ic.draw_texture_rect(tex, Rect2(Vector2.ZERO, Vector2(96, 96)), false),
		Lang.t("inv_maps") % GameState.maps.size(),
		("، " if not Lang.is_english() else ", ").join(charted) if not charted.is_empty() else Lang.t("inv_maps_none")))
	_body.add_child(_row(func(ic: Control) -> void:
		UIStyle.diamond(ic, Vector2(48, 48), 40.0, Color(0.4, 0.08, 0.1), UIStyle.GOLD, 3.0),
		Lang.t("inv_bosses") % GameState.bosses_defeated.size(), Lang.t("completion") % int(floor(GameState.completion_percent()))))
