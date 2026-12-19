class_name InkMaterial
extends RefCounted
## Shared painterly material for characters (Assets/Shaders/ink_texture.gdshader).

static var _mat: ShaderMaterial = null


static func get_material() -> ShaderMaterial:
	if _mat == null:
		var sh := load("res://Assets/Shaders/ink_texture.gdshader") as Shader
		if sh == null:
			return null
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat


static func apply(ci: CanvasItem) -> void:
	var m := get_material()
	if m != null:
		ci.material = m
