class_name MarginMoth
extends CharacterBody2D
## عُثّ الهامش (GDD section 9): eats relations, curls and rolls at the player,
## and shows its ink sac when it walks upside down or is flipped by an inversion.

signal defeated

const HALF := Vector2(48, 24)
const CRAWL := 70.0
const ROLL := 400.0
const SIGHT := 5.0 * WorldPhysics.TILE
const SMELL := 6.0 * WorldPhysics.TILE
enum S { PATROL, SEEK, EAT, CURL, ROLL, FLIPPED, DEAD }

var state := S.PATROL
var dir := -1
var traveler := SeamTraveler2D.new()
var health := HealthComponent.new()
var timer := 0.0
var eaten := 0
var target_link: SeamLink = null
var target_seam: SeamNode2D = null
var roll_dir := 1
var visual_t := 0.0
var _hurt_flash := 0.0
var _push := 0.0   ## what is left of the last blow's shove
var _squash := Vector2.ONE   ## squash and stretch, springs back to one


func _ready() -> void:
	InkMaterial.apply(self)   # painterly texture on the body
	collision_layer = WorldPhysics.LAYER_ENEMIES
	collision_mask = WorldPhysics.LAYER_WORLD | WorldPhysics.LAYER_ENEMY_WALL
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = HALF * 2.0
	cs.shape = r
	add_child(cs)
	var hb := Hurtbox2D.new()
	hb.setup(self, "enemy", HALF * 2.0)
	add_child(hb)
	health.setup(3.0)
	health.died.connect(_die)
	EventBus.link_removed.connect(_on_link_removed)


func exposed() -> bool:
	return state == S.FLIPPED or traveler.is_inverted()


func _physics_process(delta: float) -> void:
	if state == S.DEAD:
		return
	if state != S.ROLL:   # a rolling coil is not stopped by a blow
		_push = CombatSystem.knock(self, _push, HALF, delta)
	visual_t += delta
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 10.0))
	if state == S.CURL:   # a trembling coil warns that it is about to roll
		_squash = Vector2(1.0 + sin(visual_t * 60.0) * 0.06, 1.0 - sin(visual_t * 60.0) * 0.06)
	traveler.tick(delta)
	var g := traveler.gravity_dir
	up_direction = -g
	var axis := PlayerController.move_axis(g)
	var v_along := velocity.dot(axis)
	var v_g := velocity.dot(g)
	timer -= delta
	var player := _player()
	match state:
		S.PATROL:
			v_along = dir * CRAWL
			if _edge_ahead(axis, g) or is_on_wall():
				dir = -dir
			if not _smell():
				_look(player, axis)
		S.SEEK:
			if target_link == null or not SeamManager.graph.links.has(target_link) or not is_instance_valid(target_seam):
				state = S.PATROL
			else:
				var dx := (target_seam.midpoint() - global_position).dot(axis)
				if absf(dx) < 16.0 and is_on_floor():
					state = S.EAT
					timer = 2.0
					v_along = 0.0
					AudioManager.play("eat")
				else:
					dir = 1 if dx > 0.0 else -1
					v_along = dir * CRAWL * 1.3
					if is_on_wall() or _edge_ahead(axis, g):
						state = S.PATROL
		S.EAT:
			v_along = 0.0
			if target_link == null or not SeamManager.graph.links.has(target_link):
				state = S.PATROL
			elif timer <= 0.0:
				SeamManager.remove_link(target_link, "eaten")
				eaten += 1
				target_link = null
				state = S.PATROL
		S.CURL:
			v_along = 0.0
			if timer <= 0.0:
				state = S.ROLL
		S.ROLL:
			v_along = roll_dir * ROLL
			if is_on_wall():
				state = S.PATROL
				dir = -roll_dir
		S.FLIPPED:
			v_along = move_toward(v_along, 0.0, 1500.0 * delta)
			if timer <= 0.0:
				state = S.PATROL
	v_g = minf(v_g + WorldPhysics.GRAVITY_FALL * delta, traveler.terminal_speed())
	velocity = axis * v_along + g * v_g
	var t := traveler.step(self, global_position, velocity, HALF, delta)
	if not t.is_empty():
		global_position = t["pos"]
		reset_physics_interpolation()   # a seam crossing is a jump, not a slide
		velocity = t["vel"]
		if (t["link"] as SeamLink).kind == SurfaceResolver.Kind.INVERSION:
			state = S.FLIPPED
			timer = 3.0
	var pre := velocity
	move_and_slide()
	for i in range(get_slide_collision_count()):
		var c := get_slide_collision(i)
		if c.get_collider() is Brittle and state == S.ROLL:
			(c.get_collider() as Brittle).try_break(pre.dot(-c.get_normal()) * 2.5)
	if player != null and not player.dead and CombatSystem.rects_touch(global_position, HALF, player.global_position, PlayerController.HALF):
		player.take_hit(0.5, global_position)
	queue_redraw()


## Frames from Assets/Art/Enemies/MarginMoth: 224x112, shown at 0.5, ground line at y = 100.
func _draw_frames() -> bool:
	var anim := "crawl"
	var fps := 12.0
	match state:
		S.EAT:
			anim = "eat"
		S.CURL:
			anim = "curl"
			fps = 6.0
		S.ROLL:
			anim = "roll"
			fps = 20.0
		S.FLIPPED:
			anim = "flipped"
			fps = 8.0
		S.SEEK:
			fps = 18.0
	var tex := ArtLibrary.frame_at(ArtLibrary.frames("Enemies/MarginMoth", anim), visual_t, fps)
	if tex == null:
		return false
	var face := dir if state != S.ROLL and state != S.CURL else roll_dir
	var o := ArtLibrary.orient(traveler.gravity_dir, face)
	var sc := 0.5 / ArtLibrary.K
	# a soft ink shadow under the body, then the frame squashed from the feet
	var feet := traveler.gravity_dir * HALF.y
	draw_set_transform(feet, traveler.gravity_dir.angle() - PI / 2.0, Vector2(1.0, 0.2))
	draw_circle(Vector2.ZERO, 44.0 * _squash.x, Color(0.02, 0.02, 0.07, 0.3))
	draw_set_transform(feet - feet * _squash.y, o.x, Vector2(o.y * _squash.x, _squash.y) * sc)
	var mod := Color(1, 1, 1) if _hurt_flash <= 0.0 else Color(1.8, 1.8, 1.8)
	if exposed():
		mod = mod * Color(0.85, 0.9, 1.25)
	draw_texture(tex, Vector2(-128.0 * ArtLibrary.K, HALF.y / sc - 100.0 * ArtLibrary.K), mod)   # 256x128 frame, body centre x=128, ground y=100
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state == S.EAT:
		draw_arc(Vector2(0, -HALF.y - 16.0), 22.0, 0.0, TAU * (1.0 - timer / 2.0), 20, Color(0.8, 0.2, 0.2), 4.0)
	return true


func _player() -> PlayerController:
	var p := get_tree().get_first_node_in_group("player")
	return p as PlayerController


func _edge_ahead(axis: Vector2, g: Vector2) -> bool:
	if not is_on_floor():
		return false
	var space := get_world_2d().direct_space_state
	var from := global_position + axis * dir * (HALF.x + 8.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + g * (HALF.y + 30.0), WorldPhysics.LAYER_WORLD)
	return space.intersect_ray(q).is_empty()


## Smell the nearest active relation lying on a surface it can walk to (same floor).
func _smell() -> bool:
	var best: SeamLink = null
	var best_seam: SeamNode2D = null
	var best_d := SMELL
	for l in SeamManager.graph.links:
		if not l.is_active():
			continue
		for s in [l.a, l.b]:
			var seam := s as SeamNode2D
			if seam.normal.dot(traveler.gravity_dir) > -0.5:
				continue
			var d := seam.midpoint().distance_to(global_position)
			var level := absf((seam.origin - global_position).dot(traveler.gravity_dir) - HALF.y)
			if d < best_d and level < 20.0:
				best_d = d
				best = l
				best_seam = seam
	if best != null:
		target_link = best
		target_seam = best_seam
		state = S.SEEK
		return true
	return false


func _look(player: PlayerController, axis: Vector2) -> void:
	if player == null or player.dead:
		return
	var rel := player.global_position - global_position
	var along := rel.dot(axis)
	var across := absf(rel.dot(traveler.gravity_dir))
	if absf(along) < SIGHT and across < WorldPhysics.TILE * 1.2:
		state = S.CURL
		timer = 0.6
		roll_dir = 1 if along > 0.0 else -1
		AudioManager.play("cycle", 0.5)


func _on_link_removed(link: SeamLink, _reason: String) -> void:
	if link == target_link:
		target_link = null


## Parried by the hero: thrown back and turned over, its ink sac open to a counter-cut.
func on_parried(from: Vector2) -> void:
	if state == S.DEAD:
		return
	state = S.FLIPPED
	timer = 1.6
	velocity = Vector2(signf(global_position.x - from.x) * 420.0, -300.0)


func take_hit(damage: float, _from_pos: Vector2, _kind := "body", _source := "melee") -> bool:
	if state == S.DEAD:
		return false
	var amount := damage * (2.0 if exposed() else 1.0)
	health.damage(amount)
	_hurt_flash = 0.15
	_squash = Vector2(1.3, 0.7)
	_push = signf(global_position.x - _from_pos.x + 0.01) * 400.0
	InkFX.splash(get_parent(), position, position - (global_position - _from_pos), 12)
	InkFX.hit_stop(get_tree())
	AudioManager.play("hit")
	if state == S.EAT:
		state = S.PATROL
	return true


func _die() -> void:
	state = S.DEAD
	collision_layer = 0
	if eaten >= 3:
		SeamManager.grant_bonus_ink(20.0)
		pass   # no words on screen: the world shows it
	InkCoin.spill(get_parent(), position, 3)
	InkFX.splash(get_parent(), position, position, 26, Color(0.12, 0.12, 0.32), 640.0)
	InkFX.scraps(get_parent(), position, 10)
	defeated.emit()
	var tw := create_tween()
	tw.tween_property(self, "_squash", Vector2(1.6, 0.25), 0.25)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)


func _draw() -> void:
	if _draw_frames():
		return
	# fallback art: segmented parchment body, ink sac on the back
	var g := traveler.gravity_dir
	var up := -g
	var side := Vector2(-up.y, up.x)
	var body_col := Color(0.82, 0.76, 0.62) if _hurt_flash <= 0.0 else Color(1, 1, 1)
	var flipped := state == S.FLIPPED
	var curl := state == S.CURL or state == S.ROLL
	if curl:
		draw_circle(Vector2.ZERO, HALF.y + 4.0, body_col)
		draw_arc(Vector2.ZERO, HALF.y - 6.0, visual_t * 12.0, visual_t * 12.0 + 4.0, 10, Color(0.4, 0.3, 0.2), 4.0)
		return
	for i in range(5):
		var x := (-36.0 + i * 18.0)
		var wob := sin(visual_t * 10.0 + i) * 2.0
		draw_circle(side * x + up * wob, 16.0, body_col.darkened(0.08 * (i % 2)))
	var sac_dir := g if flipped else up
	var sac := Color(0.15, 0.15, 0.35, 0.85)
	if exposed():
		sac = Color(0.3, 0.3, 0.9)
	draw_circle(sac_dir * 14.0, 13.0 + sin(visual_t * 4.0) * 2.0, sac)
	draw_line(side * 42.0 * dir + up * 6.0, side * 58.0 * dir + up * 22.0, Color(0.3, 0.25, 0.2), 2.0)
	if state == S.EAT:
		draw_arc(Vector2.ZERO, 40.0, 0.0, TAU * (1.0 - timer / 2.0), 20, Color(0.8, 0.2, 0.2), 3.0)
