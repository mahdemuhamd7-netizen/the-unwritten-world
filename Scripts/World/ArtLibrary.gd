class_name ArtLibrary
extends RefCounted
## Loads animation frames and textures from res://Assets/Art (made by tools/make_art.py).
## Frames are named <folder>/<anim>_<index>.png. Missing files simply return empty lists,
## so every visual keeps its drawn fallback.

## Characters, enemies and items are drawn at 1.5x the old frame size (tools/make_art_v3.py, make_items.py)
## so they stay crisp on high-density phone screens. Code divides by K to keep their size in the world.
const K := 1.5

static var _cache := {}


static func frames(folder: String, anim: String) -> Array[Texture2D]:
	var key := folder + "/" + anim
	if _cache.has(key):
		return _cache[key]
	var list: Array[Texture2D] = []
	var i := 0
	while i < 64:
		var path := "res://Assets/Art/%s/%s_%d.png" % [folder, anim, i]
		if not ResourceLoader.exists(path):
			break
		var t := load(path) as Texture2D
		if t == null:
			break
		list.append(t)
		i += 1
	_cache[key] = list
	return list


static var _pending := {}


static func texture(path: String) -> Texture2D:
	var full := "res://Assets/Art/" + path
	if _cache.has(full):
		return _cache[full]
	var t: Texture2D = null
	if _pending.has(full):   # already loading in the background: take it (waits only for the rest)
		_pending.erase(full)
		t = ResourceLoader.load_threaded_get(full) as Texture2D
	elif ResourceLoader.exists(full):
		t = load(full) as Texture2D
	_cache[full] = t
	return t


## Starts loading [param path] on a background thread, so that a later texture() finds it ready.
## (Dec 21: each region's painted backdrop, three 3776x2304 paintings, held the game for most of a
## second the moment the hero walked into the next region.)
static func prefetch(path: String) -> void:
	var full := "res://Assets/Art/" + path
	if _cache.has(full) or _pending.has(full) or not ResourceLoader.exists(full):
		return
	if ResourceLoader.load_threaded_request(full, "Texture2D") == OK:
		_pending[full] = true


## Lets go of the region backdrops whose folders are not in [param keep], so the paintings of
## every region visited do not pile up in a phone's memory.
static func release_backdrops(keep: Array) -> void:
	for key in _cache.keys():
		var k := String(key)
		if k.begins_with("res://Assets/Art/Environment/") and k.get_file().begins_with("bg_"):
			if not keep.has(k.get_base_dir().get_file()):
				_cache.erase(key)


## Pick the frame of an animation running at fps, from elapsed time.
static func frame_at(list: Array[Texture2D], time: float, fps: float, loop := true) -> Texture2D:
	if list.is_empty():
		return null
	var idx := int(time * fps)
	if loop:
		idx = idx % list.size()
	else:
		idx = mini(idx, list.size() - 1)
	return list[idx]


## Rotation and horizontal flip so art stands on whatever surface personal gravity points to,
## while still facing the same way on screen.
static func orient(gravity_dir: Vector2, facing: int) -> Vector2:
	var up := -gravity_dir
	var angle := up.angle() + PI / 2.0
	var sx := float(facing)
	if cos(angle) < -0.5:
		sx = -sx
	return Vector2(angle, sx)
