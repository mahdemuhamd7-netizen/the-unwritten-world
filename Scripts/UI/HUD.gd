class_name HUD
extends CanvasLayer
## Health, ink, current relation, reading meter, boss bar, messages, hints and the pause menu.
## Kept to the screen edges so it never covers attacks (fairness rule).

var main: Node
var touch: TouchControls
var room_data: Dictionary = {}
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
var _msg_time := 0.0
var _pause_panel: PanelContainer
var _edit_done: Button


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_draw_layer = HudDraw.new()
	_draw_layer.hud = self
	add_child(_draw_layer)
	_title = _label(28, Vector2(0, 0))
	_place(_title, Control.PRESET_CENTER_TOP, Vector2(-500, 18), Vector2(1000, 40))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kind_label = _label(30, Vector2(30, 120))
	_message = _label(40, Vector2.ZERO)
	_place(_message, Control.PRESET_CENTER, Vector2(-700, -300), Vector2(1400, 120))
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = _label(24, Vector2.ZERO)
	_place(_hint, Control.PRESET_CENTER_BOTTOM, Vector2(-560, -70), Vector2(1120, 60))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var pause_btn := Button.new()
	pause_btn.text = "| |"
	pause_btn.add_theme_font_size_override("font_size", 34)
	_place(pause_btn, Control.PRESET_TOP_RIGHT, Vector2(-120, 20), Vector2(96, 80))
	pause_btn.pressed.connect(toggle_pause)
	add_child(pause_btn)
	_build_pause_menu()
	EventBus.player_health_changed.connect(_on_health)
	EventBus.ink_changed.connect(_on_ink)
	EventBus.relation_type_changed.connect(_on_kind)
	EventBus.reading_changed.connect(_on_reading)
	EventBus.boss_health_changed.connect(_on_boss_health)
	EventBus.boss_defeated.connect(_on_boss_defeated)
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
	_title.text = String(data.get("title", ""))
	_hint.text = String(data.get("hint", ""))
	_hint.visible = bool(SettingsManager.get_value("show_hints", true))
	health = int(player.health.current * 2.0)
	health_max = int(player.health.maximum * 2.0)
	ink_used = SeamManager.player_ink_used()
	ink_max = SeamManager.ink_total()
	if data.has("boss"):
		boss_name = "الخطّاط الأعمى"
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
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(0.12, 0.09, 0.07))
	l.add_theme_color_override("font_outline_color", Color(0.98, 0.95, 0.88))
	l.add_theme_constant_override("outline_size", 8)
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _on_kind(kind: int) -> void:
	if SeamManager.allowed_kinds.is_empty():
		_kind_label.text = ""
		return
	_kind_label.text = "العلاقة: " + WorldPhysics.KIND_NAMES[kind]
	_kind_label.add_theme_color_override("font_color", WorldPhysics.KIND_COLORS[kind].darkened(0.2))


func show_message(text: String, seconds: float) -> void:
	_message.text = text
	_message.modulate.a = 1.0
	_msg_time = seconds


func _process(delta: float) -> void:
	var real_dt := delta / maxf(Engine.time_scale, 0.01)
	if _msg_time > 0.0:
		_msg_time -= real_dt
		_message.modulate.a = clampf(_msg_time / 0.5, 0.0, 1.0)
	if Input.is_action_just_pressed("pause"):
		toggle_pause()
	elif Input.is_action_just_pressed("map") and not get_tree().paused:
		main.show_map()
	_draw_layer.queue_redraw()


func toggle_pause() -> void:
	if touch != null and touch.editing:
		return
	var p := not get_tree().paused
	get_tree().paused = p
	_pause_panel.visible = p


func _build_pause_menu() -> void:
	_pause_panel = PanelContainer.new()
	_place(_pause_panel, Control.PRESET_CENTER, Vector2(-380, -440), Vector2(760, 880))
	_pause_panel.visible = false
	var frame := ArtLibrary.texture("UI/panel.png")
	if frame != null:
		var sb := StyleBoxTexture.new()
		sb.texture = frame
		sb.texture_margin_left = 48
		sb.texture_margin_right = 48
		sb.texture_margin_top = 48
		sb.texture_margin_bottom = 48
		sb.content_margin_left = 30
		sb.content_margin_right = 30
		sb.content_margin_top = 24
		sb.content_margin_bottom = 24
		_pause_panel.add_theme_stylebox_override("panel", sb)
	add_child(_pause_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_pause_panel.add_child(box)
	var items := [
		["متابعة", toggle_pause],
		["الخريطة", _menu_map],
		["العودة لآخر مدخل", _menu_restart],
		["القائمة الرئيسية", _menu_rooms],
		["أزرار أكبر", _change.bind("button_scale", 0.1, 0.6, 1.6)],
		["أزرار أصغر", _change.bind("button_scale", -0.1, 0.6, 1.6)],
		["شفافية أقل", _change.bind("button_opacity", 0.1, 0.15, 1.0)],
		["شفافية أكثر", _change.bind("button_opacity", -0.1, 0.15, 1.0)],
		["تعديل مواضع الأزرار", _start_edit],
		["إعادة المواضع الافتراضية", _reset_layout],
		["إظهار أو إخفاء التلميحات", _toggle_hints],
		["إظهار أو إخفاء أزرار اللمس", _toggle_touch],
		["الصوت أعلى", _change.bind("master_volume", 0.1, 0.0, 1.0)],
		["الصوت أخفض", _change.bind("master_volume", -0.1, 0.0, 1.0)],
	]
	for it in items:
		var b := Button.new()
		b.text = String(it[0])
		b.custom_minimum_size = Vector2(700, 56)
		b.add_theme_font_size_override("font_size", 30)
		b.pressed.connect(it[1] as Callable)
		box.add_child(b)
	_edit_done = Button.new()
	_edit_done.text = "إنهاء التعديل"
	_edit_done.add_theme_font_size_override("font_size", 34)
	_place(_edit_done, Control.PRESET_CENTER_TOP, Vector2(-160, 150), Vector2(320, 80))
	_edit_done.visible = false
	_edit_done.pressed.connect(_end_edit)
	add_child(_edit_done)


func _menu_restart() -> void:
	get_tree().paused = false
	main.restart_room()


func _menu_map() -> void:
	toggle_pause()
	main.show_map()


func _menu_rooms() -> void:
	get_tree().paused = false
	main.show_menu()


func _reset_layout() -> void:
	if touch != null:
		touch.reset_layout()


func _toggle_touch() -> void:
	SettingsManager.set_value("show_touch_controls", not bool(SettingsManager.get_value("show_touch_controls", true)))


func _change(key: String, step: float, lo: float, hi: float) -> void:
	SettingsManager.set_value(key, clampf(float(SettingsManager.get_value(key, 1.0)) + step, lo, hi))


func _toggle_hints() -> void:
	var on := not bool(SettingsManager.get_value("show_hints", true))
	SettingsManager.set_value("show_hints", on)
	_hint.visible = on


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
