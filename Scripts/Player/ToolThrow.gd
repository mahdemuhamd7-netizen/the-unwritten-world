class_name ToolThrow
extends Node2D
## A thrown tool in flight.
##   nib:   straight and fast, 1 damage, trips switches, gone on the first hit or wall.
##   bomb:  lobbed under gravity, bursts on impact or after 1.1 s: 2 damage around it, breaks brittle.
##   snare: short straight throw, binds the first enemy (it reacts as if parried), no damage.

var tool := "nib"
var velocity := Vector2.ZERO
var life := 1.4
var _t := 0.0
var _shape := CircleShape2D.new()
var _dead := false


func _ready() -> void:
	z_index = 58
	_shape.radius = 14.0 if tool != "bomb" else 18.0
	if tool == "bomb":
		life = 1.1
	elif tool == "snare":
		life = 0.45


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_t += delta
	life -= delta
	if tool == "bomb":
		velocity.y += 2200.0 * delta
	global_position += velocity * delta
	queue_redraw()
	if life <= 0.0:
		_finish(true)
		return
	var space := get_world_2d().direct_space_state
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = _shape
	params.transform = Transform2D(0.0, global_position)
	if tool == "nib":   # switches answer a nib like any projectile
		params.collision_mask = WorldPhysics.LAYER_TRIGGERS
		params.collide_with_areas = true
		params.collide_with_bodies = false
		for r in space.intersect_shape(params, 4):
			var area: Object = r["collider"]
			if area.has_method("trigger"):
				area.trigger()
				_finish(false)
				return
	if tool == "snare":
		for n in _enemies_near(46.0):
			if n.has_method("on_parried"):
				n.call("on_parried", global_position - velocity.normalized() * 40.0)
				AudioManager.play("switch", 1.4, -4.0)
				_finish(false)
				return
	elif CombatSystem.strike(self, global_position, Vector2(28, 28), "player", 1.0 if tool == "nib" else 2.0,
			global_position - velocity.normalized() * 10.0, "projectile") > 0:
		_finish(true)
		return
	params.collision_mask = WorldPhysics.LAYER_WORLD
	params.collide_with_areas = false
	params.collide_with_bodies = true
	if not space.intersect_shape(params, 1).is_empty():
		_finish(true)


func _enemies_near(r: float) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for n in get_parent().get_children():
		if n is Node2D and n != self and n.has_method("take_hit") and not (n is PlayerController) \
				and (n as Node2D).global_position.distance_to(global_position) < r + 40.0:
			out.append(n as Node2D)
	return out


## Ends the throw; a bomb bursts wherever it ends.
func _finish(burst: bool) -> void:
	_dead = true
	if tool == "bomb" and burst:
		CombatSystem.strike(self, global_position, Vector2(340, 340), "player", 2.0, global_position, "projectile")
		var room := get_parent()
		if room != null and "brittles" in room:
			for b in room.get("brittles"):
				if is_instance_valid(b) and (b.get("rect") as Rect2).grow(170.0).has_point(position):
					b.call("try_break", 99999.0)
			for w in (room as Room).walls:
				if is_instance_valid(w) and not w.solid and w.rect.grow(170.0).has_point(position):
					w.collapse()
		AudioManager.play("brittle", 0.8)
		var cam := get_viewport().get_camera_2d()
		if cam != null and cam.has_method("shake"):
			cam.call("shake", 10.0, 0.2)
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			_t = k
			queue_redraw(), 0.0, 1.0, 0.35)
		tw.tween_callback(queue_free)
		set_meta("bursting", true)
		return
	AudioManager.play("clang_0", 1.6, -6.0)
	queue_free()


func _draw() -> void:
	if has_meta("bursting"):   # an ink burst: a dark ring and flecks
		var k := _t
		draw_circle(Vector2.ZERO, 170.0 * k, Color(0.08, 0.07, 0.18, 0.5 * (1.0 - k)))
		draw_arc(Vector2.ZERO, 170.0 * k, 0.0, TAU, 40, Color(0.96, 0.77, 0.34, 1.0 - k), 5.0, true)
		for i in range(10):
			var a := i * TAU / 10.0
			draw_circle(Vector2(cos(a), sin(a)) * 150.0 * k, 9.0 * (1.0 - k), Color(0.08, 0.07, 0.18, 1.0 - k))
		return
	var rot := velocity.angle() if tool == "nib" else _t * 14.0
	ToolArt.draw(self, tool, Vector2.ZERO, 0.9, 1.0, rot)
