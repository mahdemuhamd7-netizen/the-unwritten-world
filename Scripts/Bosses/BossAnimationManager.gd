class_name BossAnimationManager
extends Node2D
## Visuals for the blind calligrapher (frames from Assets/Art, drawn fallback) and all attack telegraphs.
## Telegraphs are drawn on a top-level layer above the phase-3 darkness so they stay readable.

const FOLDER := "Bosses/BlindCalligrapher"

var boss: BossController
var telegraphs: TelegraphLayer
var _t := 0.0
var flash := 0.0
var _push := Vector2.ZERO   ## the lurch of a blow, on a spring
var _push_vel := Vector2.ZERO
var _bleed := 0.0


func _ready() -> void:
	InkMaterial.apply(self)   # painterly texture on the body
	z_index = 40
	telegraphs = TelegraphLayer.new()
	telegraphs.boss = boss
	add_child(telegraphs)


func _process(delta: float) -> void:
	_t += delta
	flash = maxf(flash - delta, 0.0)
	var dt := minf(delta, 1.0 / 30.0)   # a stiff spring blows up on a long frame
	_push_vel += (-_push * 420.0 - _push_vel * 17.0) * dt
	_push += _push_vel * dt
	# no gauge on screen: his wound tells how far he is, ink runs from the cracked head ever faster
	var lost := 1.0 - boss.health_sys.ratio()
	_bleed -= delta
	if lost > 0.15 and boss.fsm.state != "dead" and _bleed <= 0.0:
		_bleed = lerpf(1.1, 0.14, lost)
		var head := boss.position + boss.inkwell_pos() - boss.global_position + Vector2(randf_range(-40.0, 40.0), 30.0)
		InkFX.splash(boss.get_parent(), head, head - Vector2(0, 30), 2 + int(lost * 4.0), Color(0.07, 0.06, 0.24), 200.0)
	queue_redraw()


## A blow lands: he flashes, is knocked away from it and squashes for an instant.
func recoil(from: Vector2) -> void:
	flash = 0.12
	_push_vel = Vector2(signf(boss.global_position.x - from.x + 0.01) * 520.0, 420.0)


## Frames from Assets/Art/Bosses/BlindCalligrapher: 640x880, shown at 0.5, feet at y = 870.
var _last_step_frame := -1


func _draw_frames() -> bool:
	var state := boss.fsm.state
	var anim := "idle"
	var tex: Texture2D = null
	match state:
		"dead":
			anim = "dead"
		"stunned":
			anim = "stunned"
		"telegraph":
			anim = "raise"
			var list := ArtLibrary.frames(FOLDER, "raise")
			if boss.current_attack != null and not list.is_empty():
				var p := 1.0 - boss.fsm.time_left / maxf(boss.current_attack.telegraph, 0.01)
				tex = list[clampi(int(p * list.size()), 0, list.size() - 1)]
		"active":
			anim = "slam"
		_:
			if absf(boss.velocity.x) > 10.0:
				anim = "walk"
	if tex == null:
		var fps := 10.0 if anim == "walk" else (12.0 if anim == "slam" else 7.0)
		tex = ArtLibrary.frame_at(ArtLibrary.frames(FOLDER, anim), _t, fps, anim != "slam")
		if anim == "walk":   # heavy footfalls on the two contact frames of the walk cycle
			var f := int(_t * fps) % 8
			if (f == 0 or f == 4) and f != _last_step_frame:
				AudioManager.play("boss_step", 1.0, -2.0)
				boss.shake(3.0)
			_last_step_frame = f
		else:
			_last_step_frame = -1
	if tex == null:
		return false
	var o := ArtLibrary.orient(boss.traveler.gravity_dir, boss.facing)
	var squash := clampf(_push.y * 0.006, -0.08, 0.12)
	draw_set_transform(Vector2(_push.x, BossController.HALF.y * squash), o.x, Vector2(o.y * (1.0 + squash), 1.0 - squash) * 0.5)
	var mod := Color(1, 1, 1) if flash <= 0.0 else Color(2.0, 2.0, 2.0)
	draw_texture(tex, Vector2(-320.0, BossController.HALF.y / 0.5 - 870.0), mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


func _draw() -> void:
	if _draw_frames():
		return
	var h := BossController.HALF
	var f := float(boss.facing)
	var state := boss.fsm.state
	var body := Color(0.16, 0.13, 0.12) if flash <= 0.0 else Color(0.9, 0.9, 0.9)
	if state == "dead":
		body = Color(0.3, 0.27, 0.25, 0.6)
	var hunch := 30.0 * f
	var pts := PackedVector2Array([
		Vector2(-h.x * 0.7, h.y), Vector2(h.x * 0.7, h.y),
		Vector2(h.x * 0.8 + hunch, -h.y * 0.2), Vector2(h.x * 0.3 + hunch, -h.y + 70.0),
		Vector2(-h.x * 0.5 + hunch, -h.y + 60.0), Vector2(-h.x * 0.9, -h.y * 0.1),
	])
	draw_colored_polygon(pts, body)
	# scrolls on the back
	for i in range(4):
		draw_line(Vector2(-h.x * 0.6 - f * 10.0, -h.y * 0.4 + i * 50.0), Vector2(-h.x * 0.9, -h.y * 0.3 + i * 50.0 + 20.0), Color(0.85, 0.78, 0.6), 10.0)
	# head: an upside-down inkwell, the weak point
	var head := Vector2(hunch * 0.6, -h.y + 40.0)
	draw_rect(Rect2(head - Vector2(60, 34), Vector2(120, 68)), Color(0.1, 0.1, 0.22))
	draw_rect(Rect2(head - Vector2(60, 34), Vector2(120, 68)), Color(0.85, 0.7, 0.3), false, 3.0)
	draw_line(head + Vector2(-34, 0), head + Vector2(-6, 0), Color(0.85, 0.7, 0.3), 3.0)
	draw_line(head + Vector2(6, 0), head + Vector2(34, 0), Color(0.85, 0.7, 0.3), 3.0)
	# arms ending in reed pens
	var raise := 0.0
	if state == "telegraph" and boss.current_attack != null:
		raise = 1.0 - boss.fsm.time_left / maxf(boss.current_attack.telegraph, 0.01)
	var shoulder := Vector2(h.x * 0.5 * f + hunch, -h.y * 0.35)
	var hand := shoulder + Vector2(f * 150.0, 120.0 - raise * 220.0)
	draw_line(shoulder, hand, body, 18.0)
	draw_line(hand, hand + Vector2(f * 70.0, 40.0 - raise * 90.0), Color(0.75, 0.65, 0.4), 8.0)
	if state == "stunned":
		for i in range(3):
			var a := _t * 4.0 + i * TAU / 3.0
			draw_circle(head + Vector2(cos(a) * 70.0, -50.0 + sin(a) * 14.0), 8.0, Color(0.95, 0.85, 0.4))
