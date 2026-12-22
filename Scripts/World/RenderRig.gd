class_name RenderRig
extends Node2D
## The light and finish of a room: ambient tone per region, a warm light carried by the hero, a real
## light at every painted lantern, bloom and colour grading. Everything hangs on one player setting
## (SETTING); turned off, the picture is exactly the plain painted one. Do not turn on use_hdr_2d for
## the bloom: it blends in linear space, which changes every painted transparency and the HUD.

const SETTING := "fine_graphics"
## Regions painted on white or sky: they are only touched lightly, or the paper would turn grey.
const BRIGHT: Array[String] = ["edge", "draft", "glacier", "wind", "tower"]
const LAMP := Color(1.0, 0.74, 0.42)
const REACH := 1700.0   # only lamps this near the hero are lit: Godot lights one item with at most 16

static var _soft: GradientTexture2D = null

var region := "city"
var player: Node2D
var architecture: Architecture
var _on := false
var _ambient := CanvasModulate.new()
var _hero := PointLight2D.new()
var _lamps: Array[PointLight2D] = []
var _env := WorldEnvironment.new()
var _t := 0.0


static func wanted() -> bool:
	return bool(SettingsManager.get_value(SETTING, true))


func _ready() -> void:
	var bright := region in BRIGHT
	var look: Array = RegionLook.FOLIAGE.get(region, RegionLook.FOLIAGE["city"])
	var tone := Color(String(look[2]))
	_ambient.color = Color.WHITE.lerp(tone, 0.06) if bright else Color(0.68, 0.7, 0.82).lerp(tone, 0.1)
	add_child(_ambient)
	_setup_light(_hero, Color(1.0, 0.9, 0.74), 0.0 if bright else 0.6, 760.0)
	var e := Environment.new()
	e.background_mode = Environment.BG_CANVAS
	e.background_canvas_max_layer = 5   # the near painted layer glows with the world, the HUD (10) does not
	e.glow_enabled = not bright
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.glow_intensity = 0.9
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 0.7
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.03
	e.adjustment_saturation = 1.06
	_env.environment = e
	_apply(wanted())


func _setup_light(l: PointLight2D, c: Color, energy: float, radius: float) -> void:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color.BLACK)
		g.add_point(0.45, Color(0.35, 0.35, 0.35))
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 256
		_soft.height = 256
	l.texture = _soft
	l.texture_scale = radius / 128.0
	l.color = c
	l.energy = energy
	add_child(l)


## The lit air around a flame. A light only brightens the surfaces it falls on, and the arches are open.
func _halo() -> Sprite2D:
	var h := Sprite2D.new()
	h.texture = _soft
	h.scale = Vector2.ONE * 2.2
	h.modulate = Color(LAMP * 0.42, 1.0)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	h.material = m
	return h


func _apply(on: bool) -> void:
	_on = on
	visible = on
	if on and _env.get_parent() == null:
		add_child(_env)
	elif not on and _env.get_parent() != null:
		remove_child(_env)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _env.get_parent() == null:
		_env.free()


func _process(delta: float) -> void:
	if wanted() != _on:
		_apply(not _on)
	if not _on or player == null:
		return
	_t += delta
	_hero.position = _hero.position.lerp(player.position, minf(1.0, delta * 9.0)) if _t > delta else player.position
	if architecture == null:
		return
	var at := architecture.lamp_positions()
	while _lamps.size() < at.size():   # the lanterns are known once the arches are drawn
		var l := PointLight2D.new()
		_setup_light(l, LAMP, 0.0, 560.0)
		l.add_child(_halo())
		_lamps.append(l)
	for i in range(_lamps.size()):   # a flame, not a bulb: each flickers on its own beat
		_lamps[i].position = at[i]
		_lamps[i].enabled = absf(at[i].x - player.position.x) < REACH
		_lamps[i].energy = 0.75 + 0.1 * sin(_t * 2.1 + i * 1.7) + 0.05 * sin(_t * 9.0 + i * 2.9)
