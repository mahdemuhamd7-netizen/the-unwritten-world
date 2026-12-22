class_name BossOrb
extends Projectile2D
## What the region bosses throw. The arena is an empty box, so it needs no physics queries: it tests
## the hero and the walls by itself. A sword stroke cuts it down (Foliage.GROUP calls cut()), and one
## that passes through a relation the player wrote turns on its master.

var boss: Node2D
var glyph := "drop"
var wait := 0.0          ## hangs in the air this long, then flies (tracking the hero until it goes)
var aim_speed := 0.0     ## with wait: the speed it leaves with, at the hero
var gravity := 0.0
var bounce := 0.0        ## keeps this much of its speed off the floor and walls
var home := 0.0          ## turns after the hero, radians per second
var back := 0.0          ## boomerang: pull towards its master, pixels per second squared
var stay := 0.0          ## sticks where it lands for this long, then flies home
var spin := 0.0
var strong := false      ## too heavy for the sword
var _stuck := -1.0
var _t := 0.0
var _rot := 0.0
var _trail: Array[Vector2] = []


func _ready() -> void:
	super()
	z_index = 54
	add_to_group(BossHazard.GROUP)
	add_to_group(Foliage.GROUP)
	_rot = velocity.angle()


func dispel() -> void:
	InkFX.splash(get_parent(), position, position, 4, color, 300.0)
	queue_free()


func cut(rect: Rect2) -> int:
	if returned or strong or not rect.grow(radius).has_point(global_position):
		return 0
	AudioManager.play("clang", 1.5, -10.0)
	InkFX.splash(get_parent(), position, position, 6, color.lightened(0.2), 420.0)
	queue_free()
	return 1


func _hero() -> PlayerController:
	return get_tree().get_first_node_in_group("player") as PlayerController


func _physics_process(delta: float) -> void:
	_t += delta
	life -= delta
	queue_redraw()
	if life <= 0.0 or not is_instance_valid(boss):
		queue_free()
		return
	var p := _hero()
	if wait > 0.0:
		wait -= delta
		if p != null and aim_speed > 0.0:
			_rot = lerp_angle(_rot, (p.position - position).angle(), minf(1.0, delta * 12.0))
			if wait <= 0.0:
				velocity = (p.position - position).normalized() * aim_speed
				_rot = velocity.angle()
		return
	if _stuck >= 0.0:
		_stuck -= delta
		_rot += sin(_t * 60.0) * 0.02
		if _stuck < 0.0:
			velocity = (boss.position - position).normalized() * 900.0
			stay = 0.0
			life = 1.6
		return
	_fly(delta, p)
	var area: Rect2 = boss.get("area")
	_walls(area)
	if is_queued_for_deletion():
		return
	if returned:
		var body: Vector2 = boss.get("half")
		if absf(position.x - boss.position.x) < body.x and absf(position.y - boss.position.y) < body.y:
			boss.call("take_hit", 2.0, position, "body", "returned")
			queue_free()
	elif p != null and _t > 0.12:
		var q := (p.position - position).abs() - PlayerController.HALF + Vector2(8, 8)
		if maxf(q.x, 0.0) * maxf(q.x, 0.0) + maxf(q.y, 0.0) * maxf(q.y, 0.0) < radius * radius * 0.6:
			if p.take_hit(1.0, position - velocity * 0.02) and not strong:
				dispel()


func _fly(delta: float, p: PlayerController) -> void:
	velocity.y += gravity * delta
	if home > 0.0 and p != null:
		velocity = velocity.rotated(clampf(velocity.angle_to(p.position - position), -home * delta, home * delta))
	if back > 0.0:
		velocity += (boss.position - position).normalized() * back * delta
		if _t > 0.9 and position.distance_to(boss.position) < 90.0:
			queue_free()
	_rot = _rot + spin * delta if spin != 0.0 else velocity.angle()
	_trail.append(position)
	if _trail.size() > 7:
		_trail.pop_front()
	if SeamManager.graph.links.is_empty():
		position += velocity * delta
		return
	traveler.tick(delta)
	var s := traveler.step(self, global_position, velocity, Vector2(radius, radius), delta)
	if s.is_empty():
		position += velocity * delta
		return
	global_position = s["pos"]
	reset_physics_interpolation()
	velocity = s["vel"]
	_trail.clear()
	if (s["link"] as SeamLink).owner_tag == "player":
		returned = true
		strong = false
		home = 0.0
		color = Color(0.35, 0.55, 1.0)
		velocity = (boss.position - position).normalized() * maxf(velocity.length(), 900.0)
		gravity = 0.0


func _walls(area: Rect2) -> void:
	var out_x := position.x < area.position.x + radius or position.x > area.end.x - radius
	var out_y := position.y > area.end.y - radius or position.y < area.position.y + radius
	if not out_x and not out_y:
		return
	if bounce > 0.0:
		if out_x:
			velocity.x = -velocity.x if signf(velocity.x) == signf(position.x - area.get_center().x) else velocity.x
		if out_y and signf(velocity.y) == signf(position.y - area.get_center().y):
			velocity.y *= -bounce
			AudioManager.play("land", 0.7, -8.0)
		position = position.clamp(area.position + Vector2(radius, radius), area.end - Vector2(radius, radius))
	elif stay > 0.0 and _t > 0.1:
		_stuck = stay
		position = position.clamp(area.position, area.end)
	elif not area.grow(radius * 2.0).has_point(position):
		dispel()


func _draw() -> void:
	for i in range(_trail.size()):
		var k := float(i) / 7.0
		draw_circle(_trail[i] - position, radius * (0.25 + 0.5 * k), Color(color, 0.28 * k))
	var grow_in := clampf(_t * 6.0, 0.1, 1.0)
	BossGlyph.draw(self, glyph, Vector2.ZERO, radius * 1.25 * grow_in, _rot, color, 0.9 if _stuck < 0.0 else 0.35)
