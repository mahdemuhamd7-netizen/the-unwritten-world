extends Node
## Player settings, saved separately from progress.

const PATH := "user://settings.json"

var data := {
	"button_scale": 1.0,
	"button_opacity": 0.55,
	"show_hints": true,
	"show_touch_controls": true,
	"master_volume": 0.8,
	"layout": {},
}


func _ready() -> void:
	var loaded := SaveSystem.read_json(PATH)
	for k in loaded.keys():
		data[k] = loaded[k]
	apply_volume()


func get_value(key: String, default: Variant = null) -> Variant:
	return data.get(key, default)


func set_value(key: String, value: Variant) -> void:
	data[key] = value
	if key == "master_volume":
		apply_volume()
	save()


func save() -> void:
	SaveSystem.write_json_atomic(PATH, data)


func apply_volume() -> void:
	var v := clampf(float(data.get("master_volume", 0.8)), 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.001)))
