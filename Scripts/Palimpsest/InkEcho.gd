class_name InkEcho
extends Node2D
## REPETITION (تكرار, the press region's relation, Docs/Design/db/abilities.yaml): leaving the seam,
## an ink copy of the hero stands up where you went in and does again the last three seconds you
## did, cut for cut. Its cuts land as yours do (a little weaker), on foes, switches and anything
## else a blade can strike: fight beside yourself, or leave yourself behind to hold a lever.

const LIFE := WorldPhysics.ECHO_TIME
var frames: Array[Dictionary] = []   ## PlayerVisual.history copied when the hero went through
var damage := 1.0
var tint := Color(0.3, 0.3, 0.4)
var _t := 0.0
var _i := 0
var _start := 0.0
var _cur: Dictionary = {}
var _cut := 0.0


func _ready() -> void:
	z_index = 4
	top_level = true
	if not frames.is_empty():
		_start = float(frames[0]["at"])
		_cur = frames[0]
	AudioManager.play("tell_now", 0.7, -8.0)


func _physics_process(delta: float) -> void:
	_t += delta
	_cut = maxf(_cut - delta, 0.0)
	while _i < frames.size() and float(frames[_i]["at"]) - _start <= _t:
		_cur = frames[_i]
		if _cur.has("strike"):   # the copy cuts where you cut
			var s: Array = _cur["strike"]
			var at: Vector2 = _cur["pos"]
			CombatSystem.strike(self, at + (s[0] as Vector2), s[1], "player", damage, at)
			AudioManager.play("attack", 0.8, -6.0)
			_cut = 0.14
		_i += 1
	if _i >= frames.size() or _t > LIFE + 0.3:
		set_physics_process(false)
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.35)
		tw.tween_callback(queue_free)
	queue_redraw()


func _draw() -> void:
	if _cur.is_empty():
		return
	var list := ArtLibrary.frames(PlayerVisual.FOLDER, String(_cur["anim"]))
	var tex := ArtLibrary.frame_at(list, float(_cur["time"]), PlayerVisual.FPS.get(String(_cur["anim"]), 8.0), not PlayerVisual.ONE_SHOT.has(String(_cur["anim"])))
	var at: Vector2 = _cur["pos"]
	var flick := 0.8 + 0.2 * sin(_t * 40.0)
	if tex != null:
		var o: Vector2 = _cur["turn"]
		var sq: Vector2 = _cur["sq"]
		var turn := o.x + float(_cur["lean"])
		var feet_local := Vector2(0.0, PlayerController.HALF.y).rotated(o.x)
		var feet_y := PlayerController.HALF.y / PlayerVisual.SCALE
		for k in range(2):   # a wet ink body with a rim of the seam's colour
			var push := Vector2(0, 0) if k == 1 else Vector2(3, 3).rotated(_t * 9.0)
			draw_set_transform(at + push + feet_local - Vector2(0.0, PlayerController.HALF.y * sq.y).rotated(turn), turn, Vector2(o.y * sq.x, sq.y) * PlayerVisual.SCALE)
			draw_texture(tex, Vector2(-176.0 * ArtLibrary.K, feet_y - 314.0 * ArtLibrary.K), Color(tint, 0.55 * flick) if k == 0 else Color(0.03, 0.02, 0.06, 0.72 * flick))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k in range(3):   # ink running off it
		var y := fposmod(_t * 160.0 + k * 40.0, 120.0)
		draw_circle(at + Vector2((k - 1) * 14.0, -40.0 + y), 4.0 * (1.0 - y / 120.0), Color(0.03, 0.02, 0.06, 0.7))
	if _cut > 0.0 and _cur.has("strike"):
		var s: Array = _cur["strike"]
		var c := at + (s[0] as Vector2)
		draw_arc(c, 56.0, -1.2, 1.2, 16, Color(tint.lerp(Color.WHITE, 0.5), _cut / 0.14), 8.0)
