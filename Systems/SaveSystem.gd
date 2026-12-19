extends Node
## Reliable JSON saving for Android and iOS: write to a temp file, keep a backup, then swap.


func write_json_atomic(path: String, value: Variant) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Save failed (%s): %s" % [path, FileAccess.get_open_error()])
		return false
	f.store_string(JSON.stringify(value, "\t"))
	f.flush()
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
		DirAccess.remove_absolute(path)
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		push_error("Save rename failed (%s): %d" % [path, err])
		return false
	return true


## Reads a JSON dictionary, falling back to the backup if the main file is missing or corrupt.
func read_json(path: String) -> Dictionary:
	for p in [path, path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			return parsed
		push_warning("Corrupt save file, trying backup: " + p)
	return {}
