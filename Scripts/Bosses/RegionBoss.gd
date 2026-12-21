class_name RegionBoss
extends CharacterBody2D
## The guardian of each region (Docs/Design/db/bosses.yaml names them; Dec 21 the owner asked for
## every boss built, with a grand entrance and attacks shown "in a crazy way"). One script, one
## table: each boss has its own body, colours, weapon of choice and set of attacks, and each attack
## first shows where it will land (BossHazard) while the boss itself winds up in plain sight.
## Three phases: at 55% it roars and adds its late attacks, at 22% it fights faster still.

signal defeated

const T := WorldPhysics.TILE
const K := 1.55   ## drawn and felt this many times its drawing's size: a guardian towers over the hero
## body: robed | machine | beast | floater | blob | hand ; art: what its drops look like
const BOSSES := {
	"keeper_of_the_index": {"name": ["أمين الفهرس", "Keeper of the Index"], "region": "archive", "body": "robed", "hp": 40, "c": Color(0.42, 0.3, 0.2), "e": Color(1.0, 0.78, 0.35),
		"attacks": ["rain", "sweep", "volley"], "late": ["summon", "pillars"], "art": "book", "minion": "footnote_mite",
		"title": ["حارس رفوف الأرشيف، يعرف مكان كل كلمة", "Warden of the Archive's shelves, who knows where every word is kept"]},
	"mother_press": {"name": ["آلة الطباعة الأم", "The Mother Press"], "region": "press", "body": "machine", "hp": 46, "c": Color(0.32, 0.3, 0.34), "e": Color(1.0, 0.45, 0.2),
		"attacks": ["slam", "pillars", "rain"], "late": ["beam", "wave"], "art": "letter", "minion": "spool_roller",
		"title": ["أول مطبعة، تطبع ما لا يُمحى", "The first press, printing what cannot be erased"]},
	"erasing_gardener": {"name": ["البستانية المحّاءة", "The Erasing Gardener"], "region": "garden", "body": "robed", "hp": 40, "c": Color(0.3, 0.45, 0.28), "e": Color(0.98, 0.55, 0.7),
		"attacks": ["pillars", "sweep", "volley"], "late": ["summon", "rain"], "art": "drop", "minion": "thorn_crawler",
		"title": ["تقطف الكلمات قبل أن تزهر", "She plucks the words before they bloom"]},
	"twin_wardens": {"name": ["الحارسان المتعاكسان", "The Twin Wardens"], "region": "tower", "body": "floater", "hp": 44, "c": Color(0.75, 0.78, 0.88), "e": Color(0.4, 0.75, 1.0),
		"attacks": ["volley", "teleport", "beam"], "late": ["slam", "rain"], "art": "shard", "minion": "vane_bird",
		"title": ["حارسان، واحد فوق وواحد تحت", "Two wardens: one above, one below"]},
	"seamstress_of_spines": {"name": ["خيّاطة الكعوب", "The Seamstress of Spines"], "region": "bindery", "body": "beast", "hp": 44, "c": Color(0.6, 0.14, 0.18), "e": Color(1.0, 0.85, 0.4),
		"attacks": ["sweep", "pillars", "volley"], "late": ["rain", "summon"], "art": "shard", "minion": "stitch_spider",
		"title": ["تخيط الكتب المفتوحة حتى لا تُقرأ", "She sews open books shut so they are never read"]},
	"burner_of_names": {"name": ["حارق الأسماء", "The Burner of Names"], "region": "ash", "body": "floater", "hp": 42, "c": Color(0.95, 0.42, 0.14), "e": Color(1.0, 0.92, 0.55),
		"attacks": ["rain", "pillars", "beam"], "late": ["sweep", "wave"], "art": "drop", "minion": "cinder_note",
		"title": ["أحرق الأسماء حتى نُسي أصحابها", "He burned the names until their owners were forgotten"]},
	"prism_scribe": {"name": ["ناسخ المنشور", "The Prism Scribe"], "region": "glass", "body": "floater", "hp": 42, "c": Color(0.6, 0.9, 0.95), "e": Color(0.95, 0.4, 0.9),
		"attacks": ["beam", "volley", "teleport"], "late": ["pillars", "rain"], "art": "shard", "minion": "prism_mote",
		"title": ["يكتب بالضوء، ويكسره ألواناً", "He writes in light, and breaks it into colours"]},
	"the_asterisk": {"name": ["النجمة", "The Asterisk"], "region": "footnote", "body": "floater", "hp": 40, "c": Color(0.85, 0.75, 0.45), "e": Color(0.3, 0.9, 0.5),
		"attacks": ["volley", "slam", "teleport"], "late": ["summon", "wave"], "art": "letter", "minion": "asterisk_spinner",
		"title": ["الحاشية التي صارت أكبر من النص", "The footnote that grew larger than the text"]},
	"keymaster": {"name": ["سيّد المفاتيح", "The Keymaster"], "region": "seal", "body": "machine", "hp": 48, "c": Color(0.75, 0.2, 0.18), "e": Color(1.0, 0.85, 0.4),
		"attacks": ["slam", "sweep", "rain"], "late": ["pillars", "wave"], "art": "key", "minion": "key_crab",
		"title": ["يحمل مفتاح كل خزانة، ولا يفتح أياً منها", "He holds the key to every vault, and opens none"]},
	"storm_copyist": {"name": ["ناسخ العاصفة", "The Storm Copyist"], "region": "wind", "body": "floater", "hp": 42, "c": Color(0.85, 0.85, 0.8), "e": Color(0.35, 0.6, 0.95),
		"attacks": ["volley", "rain", "beam"], "late": ["sweep", "teleport"], "art": "letter", "minion": "kite_scribe",
		"title": ["ينسخ بالريح، والريح لا تحفظ", "He copies with the wind, and the wind keeps nothing"]},
	"leviathan_of_drafts": {"name": ["حوت المسودات", "The Leviathan of Drafts"], "region": "sea", "body": "beast", "hp": 50, "c": Color(0.18, 0.32, 0.55), "e": Color(0.95, 0.95, 0.5),
		"attacks": ["slam", "sweep", "pillars"], "late": ["rain", "wave"], "art": "drop", "minion": "ink_eel",
		"title": ["ابتلع كل مسودة رُميت في البحر", "It swallowed every draft thrown into the sea"]},
	"hour_binder": {"name": ["رابط الساعات", "The Hour Binder"], "region": "clock", "body": "machine", "hp": 46, "c": Color(0.78, 0.6, 0.25), "e": Color(0.2, 0.8, 0.8),
		"attacks": ["beam", "pillars", "volley"], "late": ["slam", "wave"], "art": "key", "minion": "tick_beetle",
		"title": ["يربط الساعات حتى لا يمضي الوقت", "He binds the hours so that time never passes"]},
	"torn_margin": {"name": ["الهامش الممزّق", "The Torn Margin"], "region": "edge", "body": "blob", "hp": 44, "c": Color(0.92, 0.92, 0.9), "e": Color(0.12, 0.12, 0.12),
		"attacks": ["teleport", "rain", "sweep"], "late": ["pillars", "summon"], "art": "letter", "minion": "tear_fly",
		"title": ["الحافة التي يبدأ عندها العدم", "The edge where nothing begins"]},
	"writers_hand": {"name": ["يد الكاتب", "The Writer's Hand"], "region": "desk", "body": "hand", "hp": 48, "c": Color(0.85, 0.75, 0.62), "e": Color(1.0, 0.75, 0.3),
		"attacks": ["slam", "sweep", "rain"], "late": ["beam", "pillars"], "art": "drop", "minion": "stray_stroke",
		"title": ["اليد التي كتبت العالم، تعبت", "The hand that wrote the world has grown tired"]},
	"the_concordant": {"name": ["المُطابِق", "The Concordant"], "region": "concordance", "body": "floater", "hp": 46, "c": Color(0.85, 0.7, 0.35), "e": Color(0.9, 0.2, 0.2),
		"attacks": ["volley", "beam", "summon"], "late": ["teleport", "rain"], "art": "book", "minion": "cross_ref",
		"title": ["يطابق كل كلمة بأختها، ويمحو الوحيدة", "He matches every word with its twin, and erases the lonely ones"]},
	"the_blot": {"name": ["اللطخة", "The Blot"], "region": "gutter", "body": "blob", "hp": 46, "c": Color(0.08, 0.08, 0.12), "e": Color(0.6, 1.0, 0.6),
		"attacks": ["slam", "pillars", "volley"], "late": ["summon", "wave"], "art": "drop", "minion": "rain_drop",
		"title": ["كل حبر انسكب، صار هذا", "Every spilled drop of ink became this"]},
	"master_of_the_reed": {"name": ["سيّد القصبة", "The Master of the Reed"], "region": "calligraphy", "body": "robed", "hp": 46, "c": Color(0.12, 0.3, 0.28), "e": Color(1.0, 0.8, 0.3),
		"attacks": ["sweep", "beam", "volley"], "late": ["teleport", "pillars"], "art": "letter", "minion": "reed_stalker",
		"title": ["علّم الكاتب أول حرف", "He taught the Writer the first letter"]},
	"the_narrator": {"name": ["الراوي", "The Narrator"], "region": "theatre", "body": "robed", "hp": 46, "c": Color(0.6, 0.12, 0.16), "e": Color(1.0, 0.85, 0.4),
		"attacks": ["summon", "rain", "teleport"], "late": ["volley", "beam"], "art": "book", "minion": "puppet_player",
		"title": ["يروي القصة كما يريدها، لا كما كانت", "He tells the story as he wants it, not as it was"]},
	"the_writer": {"name": ["الكاتب", "The Writer"], "region": "draft", "body": "robed", "hp": 60, "c": Color(0.2, 0.2, 0.24), "e": Color(0.98, 0.95, 0.85),
		"attacks": ["sweep", "beam", "rain", "pillars"], "late": ["slam", "teleport", "wave", "summon"], "art": "drop", "minion": "scribble",
		"title": ["الذي كتبك", "The one who wrote you"]},
}

enum S { INTRO, IDLE, WINDUP, RECOVER, STAGGER, DEAD }

var boss_id := "keeper_of_the_index"
var spec: Dictionary = {}
var floor_y := 0.0
var ceil_y := T
var room_w := 3000.0
var half := Vector2(70, 110)
var state := S.INTRO
var phase := 1
var health := HealthComponent.new()
var dir := -1
var timer := 1.0
var attack := ""
var _t := 0.0
var _flash := 0.0
var _squash := Vector2.ONE
var _aura := 0.0          ## 0..1 while it gathers an attack: the body glows in its accent colour
var _hover := 0.0
var _next := 0
var _gone := 0.0          ## teleport: fades out, then in somewhere else
var _blink_to := Vector2.INF


func setup(id: String) -> void:
	boss_id = id
	spec = BOSSES[id]


func flies() -> bool:
	return String(spec["body"]) in ["floater"]


func display_name() -> String:
	var pair: Array = spec["name"]
	return String(pair[1] if Lang.is_english() else pair[0])


func epithet() -> String:
	var pair: Array = spec["title"]
	return String(pair[1] if Lang.is_english() else pair[0])


func _ready() -> void:
	if spec.is_empty():
		setup(boss_id)
	add_to_group("boss")
	half = Vector2(80, 120) if String(spec["body"]) != "hand" else Vector2(110, 90)
	collision_layer = WorldPhysics.LAYER_ENEMIES
	collision_mask = WorldPhysics.LAYER_WORLD
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = half * 2.0 * K
	cs.shape = r
	add_child(cs)
	var hb := Hurtbox2D.new()
	hb.setup(self, "enemy", half * 2.0 * K)
	add_child(hb)
	health.setup(float(spec["hp"]))
	health.died.connect(_die)
	z_index = 5


func begin_fight() -> void:
	EventBus.boss_bar.emit(display_name(), 1.0)
	state = S.IDLE
	timer = 0.8


func _player() -> PlayerController:
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	return p if p != null and not p.dead else null


func _tempo() -> float:
	return [1.0, 1.0, 0.8, 0.62][phase]


func _physics_process(delta: float) -> void:
	if state == S.DEAD:
		return
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 7.0))
	timer -= delta
	var p := _player()
	var to_p := (p.global_position - global_position) if p != null else Vector2.ZERO
	if absf(to_p.x) > 20.0 and state != S.WINDUP:
		dir = 1 if to_p.x > 0.0 else -1
	match state:
		S.INTRO:
			velocity.x = 0.0
		S.IDLE:   # closes in, never quite on top of the hero
			var want := 0.0
			if absf(to_p.x) > 320.0:
				want = signf(to_p.x) * 180.0
			elif absf(to_p.x) < 200.0:
				want = -signf(to_p.x) * 140.0
			velocity.x = move_toward(velocity.x, want, 900.0 * delta)
			if timer <= 0.0:
				_choose()
		S.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 1600.0 * delta)
			_aura = minf(1.0, _aura + delta / 0.6)
			_squash = Vector2(1.0 + 0.08 * _aura + sin(_t * 60.0) * 0.015 * _aura, 1.0 - 0.06 * _aura)
			if timer <= 0.0:
				_release()
		S.RECOVER, S.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			_aura = maxf(0.0, _aura - delta * 2.0)
			if timer <= 0.0:
				state = S.IDLE
				timer = 0.5 * _tempo()
	if _gone > 0.0:
		_gone -= delta
		if _gone < 0.35 and _blink_to != Vector2.INF:
			global_position = _blink_to
			reset_physics_interpolation()
			_blink_to = Vector2.INF
			InkFX.splash(get_parent(), position, position + Vector2(0, -100), 18, Color(spec["c"]).darkened(0.5), 500.0)
	if flies():
		_hover += delta
		var target_y := floor_y - T * 3.2 + sin(_hover * 1.3) * 30.0
		velocity.y = (target_y - global_position.y) * 3.0
	else:
		velocity.y = minf(velocity.y + WorldPhysics.GRAVITY_FALL * delta, 2200.0)
	move_and_slide()
	if p != null and state != S.DEAD and _gone <= 0.0 and CombatSystem.rects_touch(global_position, half * K * 0.8, p.global_position, PlayerController.HALF):
		p.take_hit(1.0, global_position)
	queue_redraw()


func _choose() -> void:
	var pool: Array = (spec["attacks"] as Array).duplicate()
	if phase >= 2:
		pool.append_array(spec["late"])
	attack = String(pool[_next % pool.size()])   # a fixed order a player can learn, shuffled by phase
	_next += 1 + (1 if phase == 3 and _next % 3 == 0 else 0)
	state = S.WINDUP
	timer = (0.75 if attack in ["slam", "beam", "teleport"] else 0.6) * _tempo()
	_aura = 0.0
	_tell(attack)


## What the boss shows and plays while it gathers each attack: the hazards' own warnings start now.
func _tell(a: String) -> void:
	var col: Color = spec["e"]
	var p := _player()
	var px := p.global_position.x if p != null else global_position.x
	AudioManager.play("boss_grasp", 1.2, -8.0)
	match a:
		"rain":
			_squash = Vector2(0.9, 1.15)
			var n := 4 + phase
			for i in range(n):
				var x := clampf(px + (i - n * 0.5) * 170.0 + (60.0 if i % 2 == 0 else -40.0), T * 1.5, room_w - T * 1.5)
				_hazard("drop", Vector2(x, ceil_y), timer + 0.25 + i * 0.12, col)
		"pillars":
			for i in range(3 + phase):
				var x := clampf(global_position.x + dir * (180.0 + i * 190.0), T * 1.2, room_w - T * 1.2)
				_hazard("pillar", Vector2(x, floor_y), timer + 0.15 + i * 0.14, col)
		"beam":
			var h := _hazard("beam", global_position + Vector2(dir * half.x * 0.6, -half.y * 0.4) * K, timer + 0.1, col)
			var aim := (Vector2(px, p.global_position.y if p != null else global_position.y) - h.position)
			h.angle = aim.angle() if phase >= 2 else (0.0 if dir > 0 else PI)
			h.length = 2600.0
			h.width = 60.0
		"wave":
			for s: float in ([-1.0, 1.0] if phase >= 3 else [float(dir)]):
				var w := _hazard("wave", Vector2(global_position.x, floor_y), timer + 0.1, col)
				w.dir = s
		"slam":
			_squash = Vector2(0.85, 1.2)
		"sweep":
			_squash = Vector2(1.2, 0.85)
		"teleport":
			_gone = timer + 0.7
			var side := -1.0 if px > room_w * 0.5 else 1.0
			_blink_to = Vector2(clampf(px + side * 380.0, T * 2.0, room_w - T * 2.0), global_position.y)
			_hazard("pillar", Vector2(_blink_to.x, floor_y), _gone - 0.3, col).tall = 120.0   # where it will appear
		"volley", "summon":
			_squash = Vector2(1.1, 1.1)


func _hazard(kind: String, at: Vector2, warn: float, col: Color) -> BossHazard:
	var h := BossHazard.new()
	h.kind = kind
	h.position = at
	h.warn = warn
	h.col = col
	h.floor_y = floor_y
	h.ceil_y = ceil_y
	h.art = String(spec["art"])
	get_parent().add_child(h)
	return h


func _release() -> void:
	var col: Color = spec["e"]
	var p := _player()
	_shake(8.0, 0.2)
	state = S.RECOVER
	timer = 0.9 * _tempo()
	match attack:
		"slam":   # leaps over the hero and comes down with a ring of waves
			if not flies():
				var px := p.global_position.x if p != null else global_position.x
				velocity = Vector2((px - global_position.x) * 1.3, -1250.0)
				get_tree().create_timer(0.75).timeout.connect(_land_slam)
			else:
				_land_slam()
			timer = 1.4 * _tempo()
		"sweep":   # rushes the length of the floor
			velocity.x = dir * 1150.0
			AudioManager.play("boss_sweep", 1.0, -2.0)
			timer = 0.85
		"volley":
			var n := 5 + phase * 2
			for i in range(n):
				var orb := InkOrb.new()
				var a := (Vector2(p.global_position - global_position).angle() if p != null else 0.0) + (i - (n - 1) * 0.5) * 0.16
				orb.position = position + Vector2(dir * half.x * 0.7, -half.y * 0.5) * K
				orb.vel = Vector2.from_angle(a) * (360.0 + phase * 40.0)
				orb.tint = col
				get_parent().add_child(orb)
			AudioManager.play("shoot", 0.7, -2.0)
		"summon":
			for i in range(2 if phase < 3 else 3):
				var cr := Creature.new()
				cr.setup(String(spec["minion"]))
				var x := clampf(global_position.x + (i - 0.5) * 260.0, T * 2.0, room_w - T * 2.0)
				cr.position = Vector2(x, floor_y - Creature.HALF.y - 2.0 if not cr.flies() else floor_y - T * 3.0)
				get_parent().add_child(cr)
				InkFX.splash(get_parent(), cr.position, cr.position + Vector2(0, 80), 16, Color(col).darkened(0.4), 420.0)
			AudioManager.play("boss_write", 1.1, -3.0)
	_aura = 0.0


func _land_slam() -> void:
	if state == S.DEAD:
		return
	_squash = Vector2(1.35, 0.7)
	_shake(16.0, 0.35)
	AudioManager.play("boss_slam")
	for s: float in [-1.0, 1.0]:
		var w := _hazard("wave", Vector2(global_position.x, floor_y), 0.0, spec["e"])
		w.dir = s
		w.speed = 820.0 + phase * 60.0
	InkFX.splash(get_parent(), Vector2(global_position.x, floor_y - 10.0), Vector2(global_position.x, floor_y - 300.0), 24, Color(spec["c"]).darkened(0.5), 640.0)


func _shake(amount: float, seconds: float) -> void:
	var p := _player()
	if p != null and p.camera != null:
		p.camera.shake(amount, seconds)


func take_hit(damage: float, from_pos: Vector2, _kind := "body", _source := "melee") -> bool:
	if state == S.DEAD or state == S.INTRO or _gone > 0.0:
		return false
	health.damage(damage)
	_flash = 0.12
	_squash = Vector2(1.1, 0.92)
	InkFX.splash(get_parent(), position + Vector2(0, -half.y * 0.4), from_pos, 10, Color(spec["c"]).darkened(0.5), 420.0)
	AudioManager.play("hit", 0.8)
	var ratio := health.current / health.maximum
	EventBus.boss_bar.emit(display_name(), maxf(ratio, 0.0))
	if phase == 1 and ratio <= 0.55 or phase == 2 and ratio <= 0.22:
		_next_phase()
	return true


## A roar: everything stops, the boss throws its head back, the screen shakes and flashes, and
## from now on it fights with more of its attacks, faster.
func _next_phase() -> void:
	phase += 1
	state = S.STAGGER
	timer = 1.3
	_squash = Vector2(0.8, 1.3)
	_shake(20.0, 0.8)
	AudioManager.play("boss_phase")
	InkFX.splash(get_parent(), position + Vector2(0, -half.y), position + Vector2(0, 200), 30, Color(spec["e"]), 700.0)
	EventBus.message.emit("", 0.1)
	var p := _player()
	if p != null:   # the roar pushes the hero back
		p.velocity += Vector2(signf(p.global_position.x - global_position.x) * 700.0, -300.0)
	_flash = 0.4


func _die() -> void:
	state = S.DEAD
	EventBus.boss_bar.emit("", -1.0)
	collision_layer = 0
	for c in get_children():
		if c is Hurtbox2D:
			c.queue_free()
	Engine.time_scale = 0.25   # the last blow lands slowly
	get_tree().create_timer(0.35, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)
	_shake(24.0, 1.0)
	AudioManager.play("boss_dead")
	for i in range(4):
		InkFX.splash(get_parent(), position + Vector2(randf_range(-60, 60), -half.y * randf()), position, 26, Color(spec["c"]).darkened(0.4), 760.0)
	InkFX.scraps(get_parent(), position + Vector2(0, -half.y), 20)
	for hz in get_tree().get_nodes_in_group("boss_hazard"):
		hz.queue_free()
	for i in range(8):   # golden pages, a bundle each
		var c := InkCoin.new()
		c.value = 5
		c.position = position + Vector2(0, -half.y)
		c.vel = Vector2(randf_range(-360.0, 360.0), randf_range(-900.0, -500.0))
		get_parent().add_child.call_deferred(c)
	if not GameState.bosses_defeated.has(boss_id):
		GameState.bosses_defeated.append(boss_id)
		GameState.save_game()
	defeated.emit()
	var tw := create_tween()
	tw.tween_property(self, "_squash", Vector2(1.6, 0.1), 0.9).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 1.0)
	tw.tween_callback(queue_free)


# ------------------------------------------------------------------ drawing
const INK := Color(0.04, 0.03, 0.06)


func _draw() -> void:
	var c: Color = spec["c"]
	var e: Color = spec["e"]
	var gone_a := 1.0
	if _gone > 0.0:
		gone_a = clampf(absf(_gone - 0.35) / 0.35, 0.0, 1.0)
	var mod := Color(2, 2, 2, gone_a) if _flash > 0.0 else Color(1, 1, 1, gone_a)
	var f := float(dir)
	# a pool of shadow under it, and while it gathers an attack, a ring of its colour drawn inward
	if not flies():
		draw_set_transform(Vector2(0, half.y * K), 0.0, Vector2(1.0, 0.2))
		draw_circle(Vector2.ZERO, half.x * K * 1.6, Color(0, 0, 0, 0.35 * gone_a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _aura > 0.0:
		for i in range(3):
			var k := fposmod(_aura * 1.5 + i / 3.0, 1.0)
			draw_arc(Vector2(0, -half.y * 0.2 * K), half.y * K * (2.2 - 1.6 * k), 0.0, TAU, 48, Color(e, 0.5 * k * gone_a), 6.0 * k + 1.0)
		draw_circle(Vector2(0, -half.y * 0.2 * K), half.y * K * 1.1, Color(e, 0.10 * _aura * gone_a))
	var feet := Vector2(0, half.y * K) if not flies() else Vector2.ZERO
	draw_set_transform(feet - feet * _squash.y, 0.0, _squash * K)
	var body := String(spec["body"])
	var eye := Vector2(f * half.x * 0.3, -half.y * 0.55)
	match body:
		"robed": eye = _robed(c * mod, f)
		"machine": eye = _machine(c * mod, f)
		"beast": eye = _beast(c * mod, f)
		"floater": eye = _floater(c * mod, f)
		"blob": eye = _blob(c * mod, f)
		"hand": eye = _hand(c * mod, f)
	# its one burning eye, flaring as it gathers an attack
	var er := 9.0 + 9.0 * _aura
	draw_circle(eye, er + 10.0, Color(e, 0.2 * gone_a))
	draw_circle(eye, er, Color(e, gone_a))
	draw_circle(eye, er * 0.45, Color(1, 1, 0.92, gone_a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _outline(pts: PackedVector2Array, fill: Color) -> void:
	draw_colored_polygon(pts, fill)
	var ring := pts.duplicate()
	ring.append(pts[0])
	draw_polyline(ring, Color(INK, fill.a), 5.0)


func _robed(c: Color, f: float) -> Vector2:
	var h := half.y
	var sway := sin(_t * 1.6) * 8.0
	var robe := PackedVector2Array([Vector2(-half.x * 1.1, h), Vector2(half.x * 1.1, h), Vector2(half.x * 0.6 + sway, -h * 0.3),
		Vector2(half.x * 0.35, -h * 0.75), Vector2(0, -h * 1.05), Vector2(-half.x * 0.35, -h * 0.75), Vector2(-half.x * 0.6 + sway, -h * 0.3)])
	_outline(robe, c.darkened(0.35))
	for i in range(4):   # folds of cloth
		var x := -half.x * 0.6 + i * half.x * 0.4
		draw_line(Vector2(x + sway * 0.5, -h * 0.2), Vector2(x * 1.3, h - 6.0), Color(INK, 0.5), 4.0)
	var hood := PackedVector2Array([Vector2(-half.x * 0.45, -h * 0.55), Vector2(0, -h * 1.15), Vector2(half.x * 0.45, -h * 0.55), Vector2(f * half.x * 0.2, -h * 0.4)])
	_outline(hood, c.darkened(0.55))
	# a pale mask in the dark of the hood, worn and cracked, and a mantle over the shoulders
	var mask := PackedVector2Array()
	for i in range(12):
		var a := i * TAU / 12.0
		mask.append(Vector2(f * half.x * 0.1, -h * 0.72) + Vector2(cos(a) * 20.0, sin(a) * 28.0))
	_outline(mask, Color(0.88, 0.84, 0.74, c.a))
	draw_line(Vector2(f * half.x * 0.1 - 6, -h * 0.9), Vector2(f * half.x * 0.1 + 4, -h * 0.62), Color(INK, 0.7), 2.5)
	_outline(PackedVector2Array([Vector2(-half.x * 0.75, -h * 0.35), Vector2(half.x * 0.75, -h * 0.35), Vector2(half.x * 0.5, -h * 0.58), Vector2(-half.x * 0.5, -h * 0.58)]), c.darkened(0.45))
	draw_line(Vector2(-f * half.x * 0.5, -h * 0.4), Vector2(-f * half.x * 0.95, h * 0.1 + sway), Color(INK, 1.0), 16.0)   # the other arm, hanging
	draw_line(Vector2(-f * half.x * 0.5, -h * 0.4), Vector2(-f * half.x * 0.95, h * 0.1 + sway), c.darkened(0.25), 10.0)
	var arm := Vector2(f * half.x * (0.9 + 0.5 * _aura), -h * (0.2 + 0.5 * _aura))   # the arm lifts as it gathers
	draw_line(Vector2(f * half.x * 0.4, -h * 0.45), arm, Color(INK, 1.0), 16.0)
	draw_line(Vector2(f * half.x * 0.4, -h * 0.45), arm, c.darkened(0.2), 10.0)
	draw_line(arm, arm + Vector2(f * 60.0, -90.0), Color(spec["e"]).lerp(Color.WHITE, 0.3), 5.0)   # its reed, quill or blade
	return Vector2(f * half.x * 0.16, -h * 0.74)


func _machine(c: Color, f: float) -> Vector2:
	var h := half.y
	var pump := sin(_t * 4.0) * 8.0 * (1.0 + _aura)
	# the frame: two iron columns and a crossbeam, the platen hanging between them
	for s2: float in [-1.0, 1.0]:
		draw_rect(Rect2(Vector2(s2 * half.x * 1.15 - 10.0, -h * 1.5), Vector2(20, h * 2.5)), Color(INK, 1.0))
		draw_rect(Rect2(Vector2(s2 * half.x * 1.15 - 6.0, -h * 1.5), Vector2(12, h * 2.5)), c.lightened(0.1))
	draw_rect(Rect2(Vector2(-half.x * 1.3, -h * 1.6), Vector2(half.x * 2.6, 26)), Color(INK, 1.0))
	draw_rect(Rect2(Vector2(-half.x * 1.25, -h * 1.56), Vector2(half.x * 2.5, 16)), c.darkened(0.1))
	draw_line(Vector2(0, -h * 1.5), Vector2(0, -h * 1.0 + pump), Color(INK, 1.0), 18.0)   # the screw
	for k in range(6):
		draw_line(Vector2(-10, -h * 1.45 + k * 10 + fposmod(_t * 30.0, 10.0)), Vector2(10, -h * 1.42 + k * 10 + fposmod(_t * 30.0, 10.0)), c.lightened(0.3), 3.0)
	_outline(PackedVector2Array([Vector2(-half.x, h), Vector2(half.x, h), Vector2(half.x, -h * 0.4), Vector2(-half.x, -h * 0.4)]), c.darkened(0.3))
	_outline(PackedVector2Array([Vector2(-half.x * 0.7, -h * 0.4), Vector2(half.x * 0.7, -h * 0.4), Vector2(half.x * 0.55, -h + pump), Vector2(-half.x * 0.55, -h + pump)]), c.darkened(0.15))
	for s: float in [-1.0, 1.0]:   # pistons
		draw_rect(Rect2(Vector2(s * half.x - 12.0, -h * 0.3 - pump), Vector2(24, h * 0.9)), Color(INK, 1.0))
		draw_rect(Rect2(Vector2(s * half.x - 7.0, -h * 0.3 - pump), Vector2(14, h * 0.9)), c.lightened(0.15))
	for i in range(2):   # gears turning, faster as it gathers
		var at := Vector2((i - 0.5) * half.x * 0.9, h * 0.25)
		var turn := _t * (1.2 + 4.0 * _aura) * (1.0 if i == 0 else -1.0)
		draw_circle(at, 30.0, Color(INK, 1.0))
		for k in range(8):
			var a := turn + k * TAU / 8.0
			draw_line(at, at + Vector2.from_angle(a) * 34.0, c.lightened(0.3), 6.0)
		draw_circle(at, 12.0, Color(spec["e"]).darkened(0.3))
	return Vector2(f * half.x * 0.3, -h * 0.7 + pump)


func _beast(c: Color, f: float) -> Vector2:
	var h := half.y
	var step := sin(_t * (6.0 if state != S.RECOVER else 14.0))
	for i in range(6):   # legs
		var x := (i - 2.5) * half.x * 0.38
		var lift := step * (8.0 if i % 2 == 0 else -8.0)
		var knee := Vector2(x * 1.4, h * 0.1 - 40.0 + lift)
		draw_polyline(PackedVector2Array([Vector2(x * 0.6, -h * 0.1), knee, Vector2(x * 1.6, h)]), Color(INK, 1.0), 12.0)
		draw_polyline(PackedVector2Array([Vector2(x * 0.6, -h * 0.1), knee, Vector2(x * 1.6, h)]), c.lightened(0.1), 6.0)
	var back := PackedVector2Array()
	for i in range(13):
		var a := PI + i * PI / 12.0
		back.append(Vector2(cos(a) * half.x * 1.2, sin(a) * h * 0.7 - h * 0.05))
	_outline(back, c.darkened(0.3))
	var head := Vector2(f * half.x * 1.1, -h * 0.25)
	draw_circle(head, 34.0, Color(INK, 1.0))
	draw_circle(head, 29.0, c.darkened(0.15))
	for s: float in [-1.0, 1.0]:   # mandibles open as it gathers
		draw_line(head + Vector2(f * 18, s * 10), head + Vector2(f * (44 + 20 * _aura), s * (16 + 22 * _aura)), Color(spec["e"]).lerp(Color.WHITE, 0.3), 6.0)
	return head + Vector2(f * 6, -8)


func _floater(c: Color, f: float) -> Vector2:
	var h := half.y
	var spin := _t * (0.8 + 3.0 * _aura)
	for i in range(6):   # what circles it: pages, shards, rays
		var a := spin + i * TAU / 6.0
		var at := Vector2(cos(a) * half.x * 1.5, sin(a) * h * 0.6 - h * 0.2)
		_outline(PackedVector2Array([at + Vector2(-14, -22).rotated(a), at + Vector2(14, -22).rotated(a), at + Vector2(14, 22).rotated(a), at + Vector2(-14, 22).rotated(a)]), c.lightened(0.1))
	var core := PackedVector2Array()
	for i in range(10):
		var a := i * TAU / 10.0
		var r := (half.x * 0.85) * (1.0 if i % 2 == 0 else 0.62) * (1.0 + 0.06 * sin(_t * 3.0 + i))
		core.append(Vector2(cos(a), sin(a)) * r + Vector2(0, -h * 0.2))
	_outline(core, c.darkened(0.25))
	draw_circle(Vector2(0, -h * 0.2), half.x * 0.4, Color(spec["e"], 0.25))
	return Vector2(f * 10.0, -h * 0.2)


func _blob(c: Color, f: float) -> Vector2:
	var h := half.y
	var pts := PackedVector2Array()
	for i in range(18):
		var a := PI + i * PI / 17.0
		var r := 1.0 + 0.08 * sin(_t * 2.5 + i * 1.7) + 0.1 * _aura * sin(_t * 20.0 + i)
		pts.append(Vector2(cos(a) * half.x * 1.25 * r, sin(a) * h * 1.05 * r + h * 0.9))
	_outline(pts, c)
	for i in range(5):   # drips and tears running off it
		var x := (i - 2) * half.x * 0.45
		draw_line(Vector2(x, h * 0.6), Vector2(x + 4, h + 6.0 + 10.0 * sin(_t * 2.0 + i)), Color(INK, 0.8), 6.0)
	return Vector2(f * half.x * 0.35, -h * 0.25)


func _hand(c: Color, f: float) -> Vector2:
	var h := half.y
	var curl := 0.25 + 0.6 * _aura   # fingers draw in to a fist as it gathers
	_outline(PackedVector2Array([Vector2(-half.x * 0.8, h), Vector2(half.x * 0.8, h), Vector2(half.x * 0.9, 0), Vector2(-half.x * 0.9, 0)]), c.darkened(0.2))
	for i in range(4):
		var x := (i - 1.5) * half.x * 0.45
		var tip := Vector2(x + f * 30.0 * curl, -h * (0.9 - 0.5 * curl))
		draw_line(Vector2(x, 0), tip, Color(INK, 1.0), 34.0)
		draw_line(Vector2(x, 0), tip, c, 26.0)
		draw_circle(tip, 13.0, c.darkened(0.1))
	draw_line(Vector2(-f * half.x * 0.8, h * 0.3), Vector2(-f * half.x * 1.3, -h * 0.1), Color(INK, 1.0), 34.0)
	draw_line(Vector2(-f * half.x * 0.8, h * 0.3), Vector2(-f * half.x * 1.3, -h * 0.1), c, 26.0)
	draw_line(Vector2(-half.x * 0.5, h * 0.7), Vector2(half.x * 0.4, h * 0.55), Color(INK, 0.6), 5.0)   # an ink stain on the knuckles
	return Vector2(0, h * 0.4)
