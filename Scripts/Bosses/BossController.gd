class_name BossController
extends CharacterBody2D
## الخطّاط الأعمى — the first boss (GDD section 8). This node only wires the nine boss systems
## together; attacks are data (BossAttack .tres) and arena rules live in BossArenaController.
##
## Rules: blind, he walks to the last heard footstep or landing. Passing through a relation
## silences the player for 2 s. Only his head (the inkwell) takes melee damage, so it must be
## hit from above. His own ink drops hurt him once they pass through a relation the player wrote.

signal defeated

const HALF := Vector2(110, 200)
const BOSS_ID := "blind_calligrapher"
const MAX_HEALTH := 30.0
const HEAD_DAMAGE := 3.0
const RETURNED_DAMAGE := 2.0
const ATTACKS: Array[String] = [
	"res://Resources/Bosses/calligrapher_reed_sweep.tres",
	"res://Resources/Bosses/calligrapher_dot_slam.tres",
	"res://Resources/Bosses/calligrapher_repeated_line.tres",
	"res://Resources/Bosses/calligrapher_grasp.tres",
	"res://Resources/Bosses/calligrapher_sink.tres",
]

var arena: BossArenaController
var traveler := SeamTraveler2D.new()
var health_sys := BossHealthSystem.new()
var phases := BossPhaseManager.new()
var fsm := BossStateMachine.new()
var attacks := BossAttackManager.new()
var anim := BossAnimationManager.new()
var audio := BossAudioManager.new()
var rewards := BossRewardSystem.new()

var facing := -1
var heard_pos := Vector2.ZERO
var deaf := 0.0
var current_attack: BossAttack = null
var attack_target := Vector2.ZERO
var sink_from: SeamNode2D = null
var sink_to: SeamNode2D = null
var write_timer := 5.0
var contact_cd := 0.0
var _push := 0.0   ## what is left of the last blow's shove


func _ready() -> void:
	collision_layer = WorldPhysics.LAYER_ENEMIES
	collision_mask = WorldPhysics.LAYER_WORLD
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = HALF * 2.0
	cs.shape = r
	add_child(cs)
	var head := Hurtbox2D.new()
	head.setup(self, "boss", Vector2(150, 90), Vector2(0, -HALF.y + 40.0), "head")
	add_child(head)
	var body := Hurtbox2D.new()
	body.setup(self, "boss", Vector2(220, 300), Vector2(0, 40), "body")
	add_child(body)
	for n in [health_sys, phases, fsm, attacks, audio, rewards]:
		add_child(n)
	anim.boss = self
	add_child(anim)
	attacks.boss = self
	attacks.load_attacks(ATTACKS)
	rewards.boss_id = BOSS_ID
	rewards.unlock_kind = -1   # the extra relations are found in hidden places, not given by a boss
	rewards.reward_text = Lang.t("boss_reward")
	health_sys.setup(MAX_HEALTH)
	health_sys.depleted.connect(_die)
	phases.phase_changed.connect(_on_phase)
	fsm.timed_out.connect(_on_timeout)
	heard_pos = global_position
	EventBus.player_footstep.connect(_hear)
	EventBus.player_landed.connect(func(p: Vector2, _s: float) -> void: _hear(p))
	EventBus.entity_transited.connect(_on_transit)
	fsm.change("intro", 1.8)
	audio.start()


## The middle of the inkwell he wears for a head, as painted (it hangs forward of his body).
func inkwell_pos() -> Vector2:
	return global_position + Vector2(facing * 66.0, -HALF.y + 148.0)


func floor_y() -> float:
	return global_position.y + HALF.y


func shake(amount: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	if p != null and p.camera != null:
		p.camera.shake(amount, 0.3)


func _hear(pos: Vector2) -> void:
	if deaf <= 0.0:
		heard_pos = pos


func _on_transit(body: Node, _link: SeamLink, _kind: int) -> void:
	if body is PlayerController:
		deaf = 2.0


func _physics_process(delta: float) -> void:
	if fsm.state == "dead":
		velocity.x = 0.0
		velocity.y = minf(velocity.y + WorldPhysics.GRAVITY_FALL * delta, WorldPhysics.TERMINAL)
		move_and_slide()
		return
	_push = CombatSystem.knock(self, _push, HALF, delta)
	traveler.tick(delta)
	deaf = maxf(deaf - delta, 0.0)
	contact_cd = maxf(contact_cd - delta, 0.0)
	fsm.update(delta)
	var speed := 0.0
	match fsm.state:
		"idle":
			speed = _walk_toward(heard_pos.x, 120.0 + 30.0 * (phases.phase - 1))
		"telegraph":
			if current_attack != null and current_attack.id == "sink" and sink_from != null:
				speed = _walk_toward(sink_from.midpoint().x, 260.0, 4.0)
		"active":
			if current_attack != null:
				attacks.update(current_attack, delta)
	if not fsm.is_in(["intro", "transition", "dead"]):
		write_timer -= delta
		if write_timer <= 0.0:
			write_timer = [8.0, 6.0, 5.0][phases.phase - 1]
			arena.boss_write(phases.phase)
	velocity.x = speed
	velocity.y = minf(velocity.y + WorldPhysics.GRAVITY_FALL * delta, traveler.terminal_speed())
	var t := traveler.step(self, global_position, velocity, HALF, delta)
	if not t.is_empty():
		global_position = t["pos"]
		reset_physics_interpolation()   # a seam crossing is a jump, not a slide
		velocity = t["vel"]
		AudioManager.play("transit_0", 0.5)
	move_and_slide()
	_contact_damage()


func _walk_toward(x: float, speed: float, tolerance := 50.0) -> float:
	var dx := x - global_position.x
	if absf(dx) < tolerance:
		return 0.0
	facing = 1 if dx > 0.0 else -1
	return signf(dx) * minf(speed, absf(dx) * 8.0)


func _contact_damage() -> void:
	if contact_cd > 0.0:
		return
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	if p != null and CombatSystem.rects_touch(global_position + Vector2(0, 30), HALF - Vector2(20, 30), p.global_position, PlayerController.HALF):
		if p.take_hit(1.0, global_position):
			contact_cd = 0.8


func _on_timeout(state: String) -> void:
	match state:
		"intro", "transition", "stunned":
			_think()
		"idle":
			_start_attack()
		"telegraph":
			fsm.change("active", current_attack.active)
			attacks.begin(current_attack)
		"active":
			fsm.change("recover", current_attack.recover)
		"recover":
			_think()


func _think() -> void:
	var base: float = [0.9, 0.7, 0.5][phases.phase - 1]
	fsm.change("idle", base + randf() * 0.5)


func _start_attack() -> void:
	var dist := absf(heard_pos.x - global_position.x) / WorldPhysics.TILE
	current_attack = attacks.choose(phases.phase, dist)
	if current_attack == null:
		_think()
		return
	if absf(heard_pos.x - global_position.x) > 10.0:
		facing = 1 if heard_pos.x > global_position.x else -1
	attacks.prepare(current_attack)
	audio.telegraph(current_attack.id)
	fsm.change("telegraph", current_attack.telegraph)


func take_hit(_damage: float, from_pos: Vector2, kind := "body", source := "melee") -> bool:
	if fsm.is_in(["dead", "intro", "transition"]):
		AudioManager.play("clang", 0.7)
		return false
	var amount := 0.0
	if kind == "head" and source == "melee":
		amount = HEAD_DAMAGE
	elif source == "returned":
		amount = RETURNED_DAMAGE
	if amount <= 0.0:
		AudioManager.play("clang")
		var spark := TerrainSpark.new()   # steel on a hard robe: it shows that this is not where he bleeds
		get_parent().add_child(spark)
		var side := Vector2(signf(from_pos.x - global_position.x), 0.0)
		spark.setup(global_position + Vector2(side.x * HALF.x * 0.8, clampf(from_pos.y - global_position.y, -HALF.y * 0.6, HALF.y * 0.8)), side, traveler.gravity_dir)
		return true   # the quill bounces off his body (pogo still works)
	var at := inkwell_pos() if kind == "head" else global_position
	HitBurst.spawn(get_parent(), at - (get_parent() as Node2D).global_position, from_pos - (get_parent() as Node2D).global_position, 1.25 if kind == "head" else 1.0)
	anim.recoil(from_pos)
	_push = signf(global_position.x - from_pos.x + 0.01) * 300.0
	InkFX.hit_stop(get_tree(), 0.09)
	shake(13.0)
	MobileInputManager.buzz(45)
	AudioManager.play("hit", 0.7)
	AudioManager.play("brittle", 0.7, -6.0)
	health_sys.apply(amount)
	if fsm.state == "dead":
		return true
	if not phases.check(health_sys.ratio()) and kind == "head":
		fsm.change("stunned", 0.45)
	return true


func _on_phase(phase: int) -> void:
	fsm.change("transition", 1.6)
	current_attack = null
	audio.on_phase(phase)
	arena.on_phase(phase)
	shake(22.0)


func _die() -> void:
	fsm.change("dead")
	current_attack = null
	collision_layer = 0
	audio.finish()
	arena.on_boss_dead()
	rewards.grant()
	defeated.emit()
