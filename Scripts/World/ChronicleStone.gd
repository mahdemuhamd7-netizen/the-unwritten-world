class_name ChronicleStone
extends Area2D
## A carved stone in each region's first room that tells the story of the region's great building
## (Landmarks.DATA) while the hero stands by it. Reading it is counted among the things found.

var region := "city"
var _tex: Texture2D
var _panel: Control
var _layer: CanvasLayer
var _show := 0.0
var _near := false
var _t := 0.0


func setup(pos: Vector2, p_region: String) -> void:
	position = pos
	region = p_region
	collision_layer = 0
	collision_mask = WorldPhysics.LAYER_PLAYER
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(260, 200)
	cs.shape = sh
	cs.position = Vector2(0, -100)
	add_child(cs)
	z_index = 2
	_tex = ArtLibrary.texture("Landmarks/chronicle_stone.png")
	body_entered.connect(func(b: Node) -> void:
		if b is PlayerController:
			_near = true
			GameState.collect("chronicle_" + region, "chronicle"))
	body_exited.connect(func(b: Node) -> void:
		if b is PlayerController:
			_near = false)


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 20
	add_child(_layer)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UIStyle.box(Color(0.04, 0.03, 0.08, 0.9), Color(UIStyle.GOLD, 0.8), 2, 14))
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.custom_minimum_size = Vector2(1100, 0)
	_panel.offset_left = -550
	_panel.offset_right = 550
	_panel.offset_top = -330
	_panel.offset_bottom = -110
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.modulate.a = 0.0
	_layer.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	var rtl := not Lang.is_english()
	var title := Label.new()
	title.text = Landmarks.name_of(region)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", UIStyle.GOLD)
	box.add_child(title)
	var body := Label.new()
	body.text = Landmarks.story_of(region)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text_direction = Control.TEXT_DIRECTION_RTL if rtl else Control.TEXT_DIRECTION_LTR
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
	body.add_theme_font_size_override("font_size", 28)
	body.add_theme_color_override("font_color", UIStyle.PALE)
	body.custom_minimum_size = Vector2(1040, 0)
	box.add_child(body)


func _process(delta: float) -> void:
	_t += delta
	_show = move_toward(_show, 1.0 if _near else 0.0, delta * 3.0)
	if _panel != null:
		_panel.modulate.a = _show
		_panel.visible = _show > 0.0
	queue_redraw()


func _draw() -> void:
	var glow := 0.5 + 0.5 * sin(_t * 2.2)
	draw_circle(Vector2(0, -150), 46.0 + 8.0 * glow, Color(1.0, 0.85, 0.5, 0.06 + 0.06 * glow + 0.1 * _show))
	if _tex == null:
		draw_rect(Rect2(-36, -140, 72, 140), Color(0.4, 0.38, 0.44))
		return
	draw_texture_rect(_tex, Rect2(Vector2(-160, -304), Vector2(320, 320)), false)
