class_name BossAttackManager
extends Node
## Chooses and executes attacks loaded from Resources/Bosses/*.tres.

var boss: BossController
var attacks: Array[BossAttack] = []
var _hit_this_attack := false
var _drops_left := 0
var _drop_timer := 0.0
var _last_id := ""
var grasp_seam: SeamNode2D = null


func load_attacks(paths: Array[String]) -> void:
	for p in paths:
		var a := load(p) as BossAttack
		if a != null:
			attacks.append(a)


func choose(phase: int, distance_tiles: float) -> BossAttack:
	var pool: Array[BossAttack] = []
	var weights: Array[float] = []
	var total := 0.0
	for a in attacks:
		if a.min_phase > phase or distance_tiles < a.min_range or distance_tiles > a.max_range:
			continue
		if a.id == "grasp" and boss.arena.floor_seam_under_player() == null:
			continue
		if a.id == "sink" and boss.arena.sink_pair(boss.global_position).is_empty():
			continue
		var w := a.weight * (0.35 if a.id == _last_id else 1.0)
		pool.append(a)
		weights.append(w)
		total += w
	if pool.is_empty():
		return null
	var r := randf() * total
	for i in range(pool.size()):
		r -= weights[i]
		if r <= 0.0:
			_last_id = pool[i].id
			return pool[i]
	_last_id = pool[-1].id
	return pool[-1]


## Called when the telegraph starts: decide targets so the warning shows the real target.
func prepare(a: BossAttack) -> void:
	_hit_this_attack = false
	match a.id:
		"dot_slam":
			boss.attack_target = Vector2(boss.heard_pos.x, boss.floor_y())
		"grasp":
			grasp_seam = boss.arena.floor_seam_under_player()
			if grasp_seam != null:
				boss.attack_target = grasp_seam.midpoint()
		"sink":
			var pair := boss.arena.sink_pair(boss.global_position)
			if not pair.is_empty():
				boss.sink_from = pair[0]
				boss.sink_to = pair[1]
				boss.attack_target = (pair[0] as SeamNode2D).midpoint()
				boss.arena.write_boss_link(pair[0], pair[1], false, 0.0, 3.0)
		_:
			boss.attack_target = boss.global_position


func begin(a: BossAttack) -> void:
	match a.id:
		"dot_slam":
			CombatSystem.strike(boss, boss.attack_target + Vector2(0, -110), Vector2(384, 220), "boss", a.damage, boss.attack_target)
			boss.shake(18.0)
		"repeated_line":
			_drops_left = 3
			_drop_timer = 0.0
		"grasp":
			if grasp_seam != null:
				var ceiling := boss.arena.free_ceiling_seam()
				if ceiling != null:
					boss.arena.write_boss_link(grasp_seam, ceiling, true, 0.0, a.active)
		"sink":
			boss.velocity.y = 900.0


func update(a: BossAttack, delta: float) -> void:
	match a.id:
		"reed_sweep":
			if not _hit_this_attack:
				var c := boss.global_position + Vector2(boss.facing * (BossController.HALF.x + 288.0), BossController.HALF.y - 60.0)
				if CombatSystem.strike(boss, c, Vector2(576, 120), "boss", a.damage, boss.global_position) > 0:
					_hit_this_attack = true
		"repeated_line":
			_drop_timer -= delta
			if _drops_left > 0 and _drop_timer <= 0.0:
				_drops_left -= 1
				_drop_timer = 0.25
				var p := Projectile2D.new()
				p.team = "boss"
				p.radius = 16.0
				p.damage = a.damage
				p.color = Color(0.05, 0.05, 0.08)
				var dir_x := 1.0 if boss.heard_pos.x > boss.global_position.x else -1.0
				p.velocity = Vector2(dir_x * 700.0, 0.0)
				p.global_position = boss.global_position + Vector2(dir_x * (BossController.HALF.x + 24.0), BossController.HALF.y - 70.0)
				boss.get_parent().add_child(p)
				AudioManager.play("boss_drop")
