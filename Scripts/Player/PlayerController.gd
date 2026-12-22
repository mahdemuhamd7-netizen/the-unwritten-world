class_name PlayerController
extends CharacterBody2D
## مِداد: walk, one jump, quill strikes and PALIMPSEST transit. No other movement ability exists.

const HALF := Vector2(30, 65)

var tuning: PlayerTuning = preload("res://Resources/PlayerTuning.tres")
var traveler := SeamTraveler2D.new()
var last_ground_pos := Vector2.INF   ## last place he stood on normal ground: the golden ink pool goes here
var health := HealthComponent.new()
var abilities: PlayerAbilities
var visual: PlayerVisual
var motion_fx: HeroMotionFX   ## dust, landing rings, ink shaken from the scarf, gusts on the grass
var camera: CameraController
var hurtbox: Hurtbox2D

var facing := 1
var coyote := 0.0
var jump_buffer := 0.0
var jumping := false
var attack_cooldown := 0.0
var parry_window := 0.0   ## a blow from the front landing inside this window after a swing is parried
var swing_lock := 0.0     ## while > 0 the hero keeps facing the side he is cutting
const PARRY_TIME := 0.18
var combo := 0
var combo_window := 0.0
var invuln := 0.0
var controls_locked := 0.0
var spawn_point := Vector2.ZERO
var dead := false
var was_on_floor := false
var step_timer := 0.0
var _fall_speed := 0.0


func _ready() -> void:
	traveler.is_player = true
	traveler.gravity_restored.connect(func() -> void: AudioManager.play("anchor"))
	collision_layer = WorldPhysics.LAYER_PLAYER
	collision_mask = WorldPhysics.LAYER_WORLD
	floor_max_angle = deg_to_rad(50.0)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = HALF * 2.0
	cs.shape = rect
	add_child(cs)
	hurtbox = Hurtbox2D.new()
	hurtbox.setup(self, "player", HALF * 2.0 - Vector2(10, 10))
	add_child(hurtbox)
	visual = PlayerVisual.new()
	visual.player = self
	add_child(visual)
	motion_fx = HeroMotionFX.new()
	motion_fx.player = self
	add_child(motion_fx)
	abilities = PlayerAbilities.new()
	abilities.player = self
	add_child(abilities)
	camera = CameraController.new()
	add_child(camera)
	health.changed.connect(func(c: float, m: float) -> void: EventBus.player_health_changed.emit(int(ceil(c * 2.0)), int(m * 2.0)))
	health.died.connect(_on_died)
	health.setup(tuning.max_health + GameState.bonus_masks())
	spawn_point = global_position
	add_to_group("player")


func _physics_process(delta: float) -> void:
	if dead:
		return
	traveler.tick(delta)
	invuln = maxf(invuln - delta, 0.0)
	if is_on_floor() and invuln <= 0.0 and traveler.gravity_dir.y > 0.5:
		last_ground_pos = position
	controls_locked = maxf(controls_locked - delta, 0.0)
	var g := traveler.gravity_dir
	up_direction = -g
	var axis := move_axis(g)
	var input_x := 0.0
	if controls_locked <= 0.0:
		input_x = Input.get_axis("move_left", "move_right")
	var v_along := velocity.dot(axis)
	var v_g := velocity.dot(g)
	var on_floor := is_on_floor()

	var target := input_x * tuning.run_speed
	var accel := tuning.ground_accel if on_floor else tuning.air_accel
	if not on_floor and traveler.momentum_timer > 0.0:
		accel *= 0.15   # a dash or a rebound carries the body; the stick only steers
	if on_floor and absf(target) < 1.0:
		accel = tuning.ground_friction
	v_along = move_toward(v_along, target, accel * delta)
	if absf(input_x) > 0.2:
		if swing_lock <= 0.0:   # a swing keeps its side until it ends (no mirrored arc when turning mid-cut)
			facing = 1 if input_x > 0.0 else -1

	coyote = tuning.coyote_time if (on_floor or traveler.hover_timer > 0.0) else maxf(coyote - delta, 0.0)
	if Input.is_action_just_pressed("jump") and controls_locked <= 0.0:
		jump_buffer = tuning.jump_buffer
	else:
		jump_buffer = maxf(jump_buffer - delta, 0.0)
	if jump_buffer > 0.0 and coyote > 0.0:
		v_g = -tuning.jump_velocity()
		jumping = true
		traveler.hover_timer = 0.0   # a jump ends a pause in the air
		jump_buffer = 0.0
		coyote = 0.0
		AudioManager.play("jump")
	var held := Input.is_action_pressed("jump")
	if jumping and not held and v_g < 0.0:
		v_g *= tuning.jump_cut
		jumping = false
	if v_g >= 0.0:
		jumping = false
	var grav := tuning.gravity_rise if (jumping and held and v_g < 0.0) else tuning.gravity_fall
	if held and not on_floor and absf(v_g) < 150.0 and traveler.momentum_timer <= 0.0:
		grav *= 0.55   # a brief float at the top of a held jump: time to aim the landing
	v_g = minf(v_g + grav * delta, traveler.terminal_speed())
	if traveler.hover_timer > 0.0 and not jumping:   # PAUSE: held in the air, free to plan the next jump
		v_g = 0.0
		v_along *= 0.9
	velocity = axis * v_along + g * v_g

	# PALIMPSEST transit happens before collision, using the motion of this frame
	var frac := 1.0
	var t := traveler.step(self, global_position, velocity, HALF, delta)
	if not t.is_empty():
		global_position = t["pos"]
		reset_physics_interpolation()   # a seam crossing is a jump, not a slide
		velocity = t["vel"]
		frac = 1.0 - float(t["tau"])
		jumping = false
	var pre_velocity := velocity
	if frac > 0.01:
		velocity = pre_velocity * frac
		_corner_correct(delta)
		move_and_slide()
		velocity = velocity / frac
	else:
		velocity = pre_velocity
	_check_brittle(pre_velocity)
	_fall_speed = maxf(_fall_speed, pre_velocity.dot(traveler.gravity_dir))

	var now_floor := is_on_floor()
	if now_floor and not was_on_floor:
		EventBus.player_landed.emit(global_position, _fall_speed)
		AudioManager.play("land", clampf(1.4 - _fall_speed / 3000.0, 0.6, 1.4))
		if _fall_speed > 1600.0:
			MobileInputManager.buzz(25)
		_fall_speed = 0.0
	if not now_floor:
		step_timer = 0.0
	elif absf(v_along) > 60.0:
		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = 0.34
			AudioManager.play("step", 1.0, -4.0)
			EventBus.player_footstep.emit(global_position)
	was_on_floor = now_floor
	_handle_attack(delta)


## Rising into a ceiling that only clips the edge of the body: slide sideways (up to CORNER_PX, the
## side he is moving first) when that frees the head, so a jump that was a few pixels off does not
## bonk and lose its height (Celeste's corner correction). A head squarely under the ceiling still stops.
const CORNER_PX := 16

func _corner_correct(delta: float) -> void:
	var g := traveler.gravity_dir
	var rise := velocity.dot(g)
	if rise >= 0.0:
		return
	var up := g * rise * delta
	if not test_move(global_transform, up):
		return
	var axis := move_axis(g)
	var pref := signf(velocity.dot(axis))
	if pref == 0.0:
		pref = float(facing)
	for px in range(1, CORNER_PX + 1):
		for side in [pref, -pref]:
			var shift: Vector2 = axis * side * float(px)
			if test_move(global_transform, shift):
				continue
			if not test_move(global_transform.translated(shift), up):
				global_position += shift
				return


static func move_axis(g: Vector2) -> Vector2:
	if absf(g.y) > 0.5:
		return Vector2.RIGHT
	return Vector2(0.0, -g.x)


## True only when the stick points clearly toward the feet. A thumb that slides a little down while
## running or jumping must not turn the cut into a downward strike, so "down" has to be strong and
## well ahead of the sideways push (within about 35 degrees of straight down).
func down_held() -> bool:
	var g := traveler.gravity_dir
	if absf(g.y) <= 0.5:
		return false
	var down := Input.get_axis("move_up", "move_down") * signf(g.y)
	var side := absf(Input.get_axis("move_left", "move_right"))
	return down > 0.7 and down > side * 1.45


func _handle_attack(delta: float) -> void:
	attack_cooldown -= delta
	parry_window = maxf(parry_window - delta, 0.0)
	swing_lock = maxf(swing_lock - delta, 0.0)
	combo_window -= delta
	if abilities.reading or controls_locked > 0.0:
		return
	if Input.is_action_just_pressed("tool"):
		use_tool()
	if Input.is_action_just_pressed("tool_next"):
		GameState.next_tool()
	if not Input.is_action_just_pressed("attack") or attack_cooldown > 0.0:
		return
	var g := traveler.gravity_dir
	var pogo := down_held() and not is_on_floor()
	combo = (combo + 1) % 3 if combo_window > 0.0 else 0
	combo_window = 0.6
	attack_cooldown = tuning.attack_cooldown
	parry_window = PARRY_TIME
	swing_lock = PlayerVisual.SLASH_TIME
	var center: Vector2
	var size := Vector2(120, 100)
	if pogo:
		center = global_position + g * (HALF.y + 50.0)
		size = Vector2(110, 110)
	else:
		center = global_position + move_axis(g) * float(facing) * (HALF.x + 60.0)
	var hits := CombatSystem.strike(self, center, size, "player", tuning.attack_damage * GameState.damage_multiplier(), global_position)
	visual.show_slash(center - global_position, size, pogo)
	motion_fx.swing(center)
	AudioManager.play("attack", 1.0 + combo * 0.08)
	if hits > 0 and camera:
		camera.shake(7.0, 0.12)
	if pogo and hits > 0:
		var v_g := velocity.dot(g)
		velocity -= g * (v_g + tuning.pogo_velocity)
		jumping = false
	var cut := 0
	for f in get_tree().get_nodes_in_group(Foliage.GROUP):
		cut += (f as Foliage).cut(Rect2(center - size * 0.5, size))
	if cut > 0:
		AudioManager.play("scrape", 1.5, -10.0)
	if hits == 0:
		_strike_stone(g, pogo)


## The blade meets the wall or floor it was swung into: sparks and chips at the point of contact, a
## stone ring, a small shake and a push back from the rock, so walls feel solid under the sword.
func _strike_stone(g: Vector2, pogo: bool) -> void:
	var dir := g if pogo else move_axis(g) * float(facing)
	var reach := (HALF.y + 105.0) if pogo else (HALF.x + 120.0)
	var space := get_world_2d().direct_space_state
	var hit := {}
	for side in [-0.6, 0.0, 0.6]:   # three rays across the blade's width
		var off := dir.orthogonal() * float(side) * (HALF.x if pogo else HALF.y * 0.6)
		var q := PhysicsRayQueryParameters2D.create(global_position + off, global_position + off + dir * reach, WorldPhysics.LAYER_WORLD)
		q.exclude = [get_rid()]
		var h := space.intersect_ray(q)
		if not h.is_empty() and (hit.is_empty() or (h["position"] as Vector2).distance_to(global_position) < (hit["position"] as Vector2).distance_to(global_position)):
			hit = h
	if hit.is_empty():
		return
	visual.clip_slash((hit["position"] as Vector2 - global_position).dot(dir))
	var spark := TerrainSpark.new()
	get_parent().add_child(spark)
	spark.setup(hit["position"], hit["normal"], g)
	AudioManager.play("clang", 0.62, -5.0)
	MobileInputManager.buzz(22)
	if camera:
		camera.shake(5.0, 0.08)
	InkFX.hit_stop(get_tree(), 0.035)   # steel on stone: the blade catches for an instant
	if not pogo:
		velocity -= dir * 320.0
		controls_locked = maxf(controls_locked, 0.06)   # long enough for the push back to show


func _check_brittle(pre_velocity: Vector2) -> void:
	for i in range(get_slide_collision_count()):
		var c := get_slide_collision(i)
		var col := c.get_collider()
		if col is Brittle:
			var into := pre_velocity.dot(-c.get_normal())
			if (col as Brittle).try_break(into):
				velocity = pre_velocity


func take_hit(damage: float, from_pos: Vector2, _kind := "body", _source := "melee") -> bool:
	if invuln > 0.0 or dead:
		return false
	if parry_window > 0.0 and (from_pos.x - global_position.x) * float(facing) > 4.0:
		_parry(from_pos)
		return false
	health.damage(damage)
	invuln = tuning.invulnerability
	controls_locked = 0.18
	var side := 1.0 if global_position.x >= from_pos.x else -1.0
	velocity = Vector2(side * 520.0, 0.0) - traveler.gravity_dir * 620.0
	AudioManager.play("hurt")
	MobileInputManager.buzz(70)
	InkFX.hit_stop(get_tree(), 0.13)   # the world holds its breath for a moment: the blow lands
	if camera:
		camera.shake(14.0, 0.25)
	return true


## Throws the active belt tool (Docs/Reference/items-abilities.md). Returns false when there is
## nothing to throw or no charges left. Touch calls this directly from the tool button.
var _tool_cooldown_until := 0
func use_tool() -> bool:
	if dead or abilities.reading or Time.get_ticks_msec() < _tool_cooldown_until:
		return false
	var tool := GameState.active_tool()
	if tool == "" or not GameState.spend_tool(tool):
		AudioManager.play("reject", 1.0, -6.0)
		return false
	_tool_cooldown_until = Time.get_ticks_msec() + 350
	var g := traveler.gravity_dir
	var forward := move_axis(g) * float(facing)
	var up := -g
	var t := ToolThrow.new()
	t.tool = tool
	t.position = position + forward * 40.0 + up * 30.0
	match tool:
		"nib": t.velocity = forward * 1100.0
		"bomb": t.velocity = forward * 620.0 + up * 760.0
		_: t.velocity = forward * 900.0
	get_parent().add_child(t)
	swing_lock = 0.2
	AudioManager.play("attack", 1.3, -3.0)
	return true


## A clean parry: no damage, the attacker is thrown back and left open, a gold spark at the blades'
## meeting point and a split-second freeze so it lands with weight.
func _parry(from_pos: Vector2) -> void:
	parry_window = 0.0
	invuln = 0.35
	attack_cooldown = 0.0   # a counter-cut is ready at once
	velocity.x = -float(facing) * 260.0
	AudioManager.play("clang", 1.1)
	MobileInputManager.buzz(35)
	if camera:
		camera.shake(8.0, 0.15)
	visual.show_parry((from_pos + global_position) * 0.5 - global_position)
	for n in get_parent().get_children():
		if n != self and n is Node2D and n.has_method("on_parried") and (n as Node2D).global_position.distance_to(from_pos) < 260.0:
			n.call("on_parried", global_position)
	Engine.time_scale = 0.08
	get_tree().create_timer(0.07, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)


## Hazards: lose one mask and return to the room entrance with normal gravity.
func hazard_hit() -> void:
	if dead:
		return
	invuln = 0.0
	take_hit(1.0, global_position)
	if not dead:
		respawn()


## Called when an item is picked up: new masks fill in at once.
func apply_upgrades() -> void:
	health.raise_max(tuning.max_health + GameState.bonus_masks())


func respawn() -> void:
	global_position = spawn_point
	reset_physics_interpolation()
	velocity = Vector2.ZERO
	traveler.reset_gravity()
	invuln = 0.6


func _on_died() -> void:
	dead = true
	velocity = Vector2.ZERO
	abilities.force_stop()
	EventBus.player_died.emit()


## The exit-kinds that act after the body has come out: REPETITION stands an ink copy at the seam
## you went in by, FREE WRITING writes a ledge under your feet.
func seam_after(kind: int, entry: Vector2) -> void:
	if dead:
		return
	var host := get_parent()
	if kind == SurfaceResolver.Kind.ECHO:
		var e := InkEcho.new()
		e.frames = visual.history.duplicate()
		var shift := entry - global_position   # the copy does your moves again from where you went in
		for i in range(e.frames.size()):
			var fr: Dictionary = e.frames[i].duplicate()
			fr["pos"] = (fr["pos"] as Vector2) + shift
			e.frames[i] = fr
		e.damage = tuning.attack_damage * GameState.damage_multiplier() * 0.6
		e.tint = WorldPhysics.KIND_COLORS[kind]
		host.add_child(e)
	elif kind == SurfaceResolver.Kind.QUILL:
		var l := InkLedge.new()
		l.position = global_position + traveler.gravity_dir * (HALF.y + 14.0)
		l.rotation = traveler.gravity_dir.angle() - PI * 0.5
		l.tint = WorldPhysics.KIND_COLORS[kind]
		host.add_child(l)
