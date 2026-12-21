class_name Weather
extends CPUParticles2D
## What falls, rises or blows through a region's air (RegionLook.WEATHER): petals, ash, snow, embers,
## bubbles, flying paper. The emitter follows the camera, so a huge room is as full as a small one.

var region := "city"


func _ready() -> void:
	var w: Array = RegionLook.WEATHER.get(region, RegionLook.WEATHER["city"])
	var tint := Color(String(w[1]))
	var kind := String(w[0])
	texture = ArtLibrary.texture("FX/dust_mote.png" if kind in ["snow", "ember"] else "FX/paper_bit.png")
	if texture == null:
		return
	amount = int(w[2])
	lifetime = 8.0
	preprocess = 8.0
	local_coords = false
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = Vector2(1300, 750)
	gravity = Vector2.ZERO
	spread = 25.0
	z_index = 41
	var px := maxf(texture.get_width(), 1.0)   # sizes below are pixels on screen
	match kind:
		"petal":
			_move(Vector2(-0.5, 1.0), 40.0, 95.0, 9.0 / px, 17.0 / px)
			angular_velocity_min = -120.0
			angular_velocity_max = 120.0
		"snow":
			_move(Vector2(-0.25, 1.0), 45.0, 120.0, 7.0 / px, 20.0 / px)
		"ember":
			_move(Vector2(0.25, -1.0), 50.0, 150.0, 7.0 / px, 18.0 / px)
			var glow := CanvasItemMaterial.new()
			glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			material = glow
		"blow":
			_move(Vector2(1.0, 0.12), 260.0, 520.0, 10.0 / px, 22.0 / px)
			lifetime = 5.0
			angular_velocity_min = -260.0
			angular_velocity_max = 260.0
	tangential_accel_min = -14.0
	tangential_accel_max = 14.0
	angle_max = 360.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(tint, 0.0))
	ramp.set_color(1, Color(tint, 0.0))
	ramp.add_point(0.15, Color(tint, 0.85))
	ramp.add_point(0.8, Color(tint, 0.7))
	color_ramp = ramp


func _move(dir: Vector2, slow: float, fast: float, small: float, large: float) -> void:
	direction = dir
	initial_velocity_min = slow
	initial_velocity_max = fast
	scale_amount_min = small
	scale_amount_max = large


func _process(_delta: float) -> void:
	var view := WorldObjects.view_rect(get_parent())
	global_position = view.get_center()
	emission_rect_extents = view.size * 0.65   # the arena camera sees further
