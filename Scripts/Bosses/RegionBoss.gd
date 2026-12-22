class_name RegionBoss
extends CharacterBody2D
## The guardian of each region (Docs/Design/db/bosses.yaml names them; Dec 21 the owner asked for
## every boss built, with a grand entrance and attacks shown "in a crazy way"). One script, one
## table: each boss has its own body, colours, weapon of choice and set of attacks, and each attack
## first shows where it will land (BossHazard) while the boss itself winds up in plain sight.
## Its own number of phases (Dec 22, the owner: four for the lighter ones up to nine for the
## strongest), each opened by a roar and changing something of the fight (STAGES). Its body is one
## painted figure from tools/make_boss_bodies.py with its own moving parts, pinned and moved by RIG.

signal defeated
signal phase_changed(stage: int)
signal stage_fx(fx: String)   ## what a new phase brings that the arena shows: walls, dark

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

## What each new phase brings, in order (Docs/Design/bosses-v2.md): its phases are this many plus one.
## faster: everything quickens. double: its attacks come twice. minions: its region's creatures join.
## walls: the arena closes in a step. dark: the room darkens but for it, the hero and the warnings.
## rage: it glows and barely rests. storm: its region's weather falls all phase. sig: its own attack every time.
const STAGES := {
	"keeper_of_the_index": ["faster", "minions", "double"],
	"mother_press": ["double", "faster", "walls"],
	"erasing_gardener": ["storm", "faster", "rage"],
	"twin_wardens": ["double", "faster", "dark", "rage"],
	"seamstress_of_spines": ["minions", "double", "walls", "rage"],
	"burner_of_names": ["storm", "faster", "dark", "rage"],
	"prism_scribe": ["double", "faster", "dark", "sig"],
	"the_asterisk": ["faster", "minions", "double", "rage", "sig"],
	"keymaster": ["double", "walls", "faster", "minions", "rage"],
	"storm_copyist": ["storm", "faster", "double", "dark", "rage"],
	"leviathan_of_drafts": ["storm", "minions", "faster", "double", "rage"],
	"hour_binder": ["faster", "double", "walls", "dark", "faster", "rage"],
	"torn_margin": ["double", "storm", "faster", "dark", "walls", "sig"],
	"writers_hand": ["faster", "double", "minions", "walls", "rage", "sig"],
	"the_concordant": ["double", "faster", "walls", "dark", "rage", "sig"],
	"the_blot": ["minions", "storm", "faster", "double", "walls", "dark", "rage"],
	"master_of_the_reed": ["double", "faster", "walls", "storm", "dark", "rage", "sig"],
	"the_narrator": ["minions", "double", "dark", "faster", "walls", "rage", "sig"],
	"the_writer": ["double", "faster", "walls", "dark", "minions", "storm", "rage", "sig"],
}

## How each body is drawn and moves. u: screen px per canvas unit (its size); fly: it hovers;
## eye: where it burns as it gathers (canvas units); bob/sway/wob: [amount, speed] of its idle
## motion (units, radians, stretch); spin: turns this fast; jit: pencil lines that redraw;
## parts: [texture, where on the body (units), its own pin (units), how it moves, rest angle, stretch, behind].
const RIG := {
	"keeper_of_the_index": {"u": 1.75, "eye": Vector2(80, 16), "bob": [2.0, 5.0], "sway": [0.03, 2.5],
		"parts": [["arm", Vector2(108, 62), Vector2(80, 80), "aim", 1.15, Vector2.ONE, false]]},
	"mother_press": {"u": 2.05, "eye": Vector2(80, 124), "wob": [0.012, 9.0],
		"parts": [["platen", Vector2(80, 20), Vector2(80, 4), "press", 0.0, Vector2.ONE, false]]},
	"erasing_gardener": {"u": 1.7, "eye": Vector2(92, 70), "sway": [0.045, 1.4], "wob": [0.02, 1.4],
		"parts": [["shears", Vector2(118, 106), Vector2(80, 80), "snip", 0.45, Vector2.ONE, false]]},
	"twin_wardens": {"u": 1.6, "fly": true, "eye": Vector2(80, 76), "bob": [4.0, 1.3], "sway": [0.06, 1.1]},
	"seamstress_of_spines": {"u": 1.75, "eye": Vector2(80, 72), "bob": [3.0, 7.0], "wob": [0.03, 7.0]},
	"burner_of_names": {"u": 2.1, "eye": Vector2(80, 30), "wob": [0.015, 3.0],
		"parts": [["flame", Vector2(80, 54), Vector2(80, 96), "flame", 0.0, Vector2.ONE, false]]},
	"prism_scribe": {"u": 1.75, "fly": true, "eye": Vector2(80, 76), "bob": [5.0, 1.1], "sway": [0.12, 0.6]},
	"the_asterisk": {"u": 1.5, "fly": true, "eye": Vector2(80, 80), "bob": [4.0, 1.6], "spin": 0.9},
	"keymaster": {"u": 1.75, "eye": Vector2(80, 30), "bob": [2.0, 4.0], "sway": [0.035, 2.0],
		"parts": [["lock", Vector2(104, 94), Vector2(80, 86), "hold", 0.0, Vector2.ONE, false]]},
	"storm_copyist": {"u": 1.65, "fly": true, "eye": Vector2(80, 24), "bob": [7.0, 2.3], "sway": [0.14, 3.1], "wob": [0.04, 5.0]},
	"leviathan_of_drafts": {"u": 2.1, "eye": Vector2(109, 49), "sway": [0.06, 0.9], "wob": [0.05, 0.9]},
	"hour_binder": {"u": 1.8, "eye": Vector2(80, 52), "sway": [0.02, 0.5],
		"parts": [["pendulum", Vector2(80, 86), Vector2(80, 40), "swing", 0.0, Vector2(1.0, 0.5), false],
			["hands", Vector2(80, 52), Vector2(80, 80), "turn", 0.0, Vector2.ONE, false]]},
	"torn_margin": {"u": 1.75, "fly": true, "eye": Vector2(60, 42), "bob": [6.0, 0.9], "sway": [0.08, 0.7]},
	"writers_hand": {"u": 1.9, "eye": Vector2(80, 70), "sway": [0.05, 2.2], "bob": [3.0, 2.2]},
	"the_concordant": {"u": 1.9, "eye": Vector2(80, 34), "wob": [0.01, 1.0],
		"parts": [["beam", Vector2(80, 44), Vector2(80, 81), "tilt", 0.0, Vector2.ONE, true]]},
	"the_blot": {"u": 2.2, "eye": Vector2(80, 122), "wob": [0.07, 2.6]},
	"master_of_the_reed": {"u": 1.7, "eye": Vector2(80, 42), "sway": [0.03, 1.2],
		"parts": [["reed", Vector2(104, 112), Vector2(80, 112), "point", 0.18, Vector2.ONE, false]]},
	"the_narrator": {"u": 1.9, "eye": Vector2(84, 46), "wob": [0.025, 1.5], "sway": [0.02, 1.5],
		"parts": [["bar", Vector2(80, 0), Vector2(80, 80), "dangle", 0.0, Vector2.ONE, false]]},
	"the_writer": {"u": 2.0, "eye": Vector2(84, 40), "wob": [0.02, 1.0], "jit": 1.2, "twice": true},
}

static var _size_cache := {}


## Half its size in px before K: from its painted body's drawn area, a little inside its edge.
static func size_of(id: String) -> Vector2:
	if not _size_cache.has(id):
		var r := _used(id)
		_size_cache[id] = r.size * 0.5 * float(RIG[id]["u"]) * 0.85
	return _size_cache[id]


## The part of its body canvas (160 units) that is painted.
static func _used(id: String) -> Rect2:
	var key := id + "#used"
	if not _size_cache.has(key):
		var tex := load("res://Assets/Art/Bosses/%s_body.png" % id) as Texture2D
		var img := tex.get_image()   # once per guardian, while the room loads
		var px := img.get_used_rect()
		var k := 160.0 / img.get_width()
		_size_cache[key] = Rect2(Vector2(px.position) * k, Vector2(px.size) * k)
	return _size_cache[key]


func stages() -> int:
	return (STAGES[boss_id] as Array).size() + 1

var boss_id := "keeper_of_the_index"
var spec: Dictionary = {}
var floor_y := 0.0
var ceil_y := T
var room_w := 3000.0
var half := Vector2(70, 110)
var state := S.INTRO
var phase := 1            ## how hard its attacks hit, 1 to 3, from how far through its phases it is
var stage := 1            ## which of its phases it is in, 1 to stages()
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
var _sig_count := 0
var _gone := 0.0          ## teleport: fades out, then in somewhere else
var _blink_to := Vector2.INF
var _tex := {}             ## its painted body and parts (tools/make_boss_bodies.py)
var _base := Transform2D.IDENTITY
var _mod := Color.WHITE
var _speed := 1.0          ## how long each wind-up and rest lasts, shortened by its phases
var _double := false       ## each attack comes twice
var _repeat := false       ## this release is the second of a pair
var _rage := false         ## barely rests between blows, and glows
var _storm := false        ## its region's weather falls on the arena
var _storm_t := 1.0
var _sig_every := 3        ## its own attack every this many
var _minions := false
var _flips := 0.0          ## the Twin Wardens turn over at each phase
var _flip := 0.0
var _hit := 0.0            ## the moment after a release, for parts that strike (the press)


## The relations the bible gives a region (Docs/Design/db/abilities.yaml) that its guardian keeps.
const SEALS := {"mother_press": "seal_echo", "torn_margin": "seal_quill"}
## Every other guardian keeps something too (Dec 22, the owner, after how metroidvanias place their
## bosses: each guards something worth the fight): a Writer's tear (health) or a deputy's quill (ink).
const KEEPS := {"keeper_of_the_index": "ink_vessel", "erasing_gardener": "heart_shard", "twin_wardens": "ink_vessel",
	"seamstress_of_spines": "heart_shard", "burner_of_names": "ink_vessel", "prism_scribe": "heart_shard",
	"the_asterisk": "ink_vessel", "keymaster": "heart_shard", "storm_copyist": "ink_vessel",
	"leviathan_of_drafts": "heart_shard", "hour_binder": "ink_vessel", "writers_hand": "heart_shard",
	"the_concordant": "ink_vessel", "the_blot": "heart_shard", "master_of_the_reed": "ink_vessel", "the_narrator": "heart_shard"}

## Each guardian's own attack, told by its region and its story (Dec 22, the owner: their powers
## looked alike). It comes every few attacks and more often as the fight goes on.
const SIGNATURE := {
	"keeper_of_the_index": "shelves",      # a whole row of books comes down, one gap left: the index entry
	"mother_press": "press",               # the platen comes down across the floor, rows of type on its face
	"erasing_gardener": "erase",           # stretches of floor rubbed out to white
	"twin_wardens": "mirror",              # light from above and from below at once: one warden each way
	"seamstress_of_spines": "stitch",      # a thread stitched across the arena, ceiling to floor and back
	"burner_of_names": "firewall",         # a wall of flame marches along the floor, one name spared
	"prism_scribe": "prism",               # one beam broken into three
	"the_asterisk": "star",                # ink thrown out every way, in the shape of its mark
	"keymaster": "cages",                  # iron bars rammed up round the hero
	"storm_copyist": "gust",               # the wind takes the hero while pages fall
	"leviathan_of_drafts": "flood",        # the sea rises over the floor, one dry stone left
	"hour_binder": "hands",                # the clock's two hands sweep round it
	"torn_margin": "tear",                 # the page tears from top to bottom and the tear runs at the hero
	"writers_hand": "scribble",            # a line of ink written across the arena
	"the_concordant": "match",             # every blow falls twice, mirrored across the room
	"the_blot": "spill",                   # pools of ink left standing on the floor
	"master_of_the_reed": "calligraphy",   # one great curved stroke of the reed
	"the_narrator": "curtain",             # the curtains close in from both wings, a gap where he points
	"the_writer": "rewrite",               # writes any of the others' attacks again
}


func setup(id: String) -> void:
	boss_id = id
	spec = BOSSES[id]


func flies() -> bool:
	return bool(RIG[boss_id].get("fly", false))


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
	half = size_of(boss_id)
	_tex["body"] = load("res://Assets/Art/Bosses/%s_body.png" % boss_id)
	for part: Array in RIG[boss_id].get("parts", []):
		_tex[part[0]] = load("res://Assets/Art/Bosses/%s_%s.png" % [boss_id, part[0]])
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
	EventBus.boss_bar.emit(_bar_name(), 1.0)
	state = S.IDLE
	timer = 0.8


func _player() -> PlayerController:
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	return p if p != null and not p.dead else null


func _tempo() -> float:
	return _speed


## Its name on the bar, with which of its phases it is in.
func _bar_name() -> String:
	return "%s   %d / %d" % [display_name(), stage, stages()]


func _physics_process(delta: float) -> void:
	if state == S.DEAD:
		return
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	_hit = maxf(_hit - delta * 3.0, 0.0)
	_flip = move_toward(_flip, _flips, delta * 1.6)
	if _storm and state != S.INTRO:   # its region's weather, falling near the hero all this phase
		_storm_t -= delta
		if _storm_t <= 0.0:
			_storm_t = 2.4 * _tempo()
			var sp := _player()
			if sp != null:
				var sx := clampf(sp.global_position.x + randf_range(-T * 4.0, T * 4.0), T * 1.5, room_w - T * 1.5)
				_hazard("drop", Vector2(sx, ceil_y), 1.0, Color(spec["e"]).lerp(Color.WHITE, 0.3))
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
			if timer <= 0.0 and state == S.RECOVER and _double and not _repeat and not attack in ["teleport", "slam"]:
				_repeat = true   # the same again, quicker: the second of the pair
				state = S.WINDUP
				timer = 0.45 * _tempo()
				_tell(attack)
			elif timer <= 0.0:
				state = S.IDLE
				timer = 0.5 * _tempo() * (0.5 if _rage else 1.0)
	if _gone > 0.0:
		_gone -= delta
		if _gone < 0.35 and _blink_to != Vector2.INF:
			global_position = _blink_to
			reset_physics_interpolation()
			_blink_to = Vector2.INF
			InkFX.splash(get_parent(), position, position + Vector2(0, -100), 18, Color(spec["c"]).darkened(0.5), 500.0)
	if flies():
		_hover += delta
		var target_y := floor_y - maxf(T * 3.2, half.y * K + T * 1.1) + sin(_hover * 1.3) * 30.0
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
	if _minions and not pool.has("summon"):
		pool.append("summon")
	attack = String(pool[_next % pool.size()])   # a fixed order a player can learn, shuffled by phase
	_sig_count += 1
	if _sig_count >= _sig_every and SIGNATURE.has(boss_id):   # its own attack: every 3rd, then every 2nd, then every time
		_sig_count = 0
		attack = "sig"
	_repeat = false
	_next += 1 + (1 if phase == 3 and _next % 3 == 0 else 0)
	state = S.WINDUP
	timer = (0.75 if attack in ["slam", "beam", "teleport"] else (0.9 if attack == "sig" else 0.6)) * _tempo()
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
		"sig":
			_squash = Vector2(0.8, 1.3)
			var sig := String(SIGNATURE[boss_id])
			if sig == "rewrite":   # the Writer: any of the others' own attacks
				var all: Array = SIGNATURE.values().filter(func(v: String) -> bool: return v != "rewrite")
				sig = String(all[_next % all.size()])
			_signature(sig, px, col)


func _signature(sig: String, px: float, col: Color) -> void:
	var w := timer + 0.2
	var p := _player()
	var py := p.global_position.y if p != null else floor_y - T
	var lo := T * 1.5
	var hi := room_w - T * 1.5
	AudioManager.play("boss_write", 0.8, -2.0)
	match sig:
		"shelves":
			var gap := clampf(px + (T * 2.0 if _next % 2 == 0 else -T * 2.0), lo, hi)
			var x := lo
			while x <= hi:
				if absf(x - gap) > T * 1.3:
					_hazard("drop", Vector2(x, ceil_y), w + absf(x - lo) / 2400.0, col).art = "book"
				x += 150.0
		"press":
			var c := _hazard("crush", Vector2(clampf(px, lo + T * 2.0, hi - T * 2.0), floor_y), w + 0.2, col)
			c.width = T * 4.5
			for s: float in [-1.0, 1.0]:
				_hazard("pillar", Vector2(clampf(px + s * T * 3.6, lo, hi), floor_y), w + 0.55, col)
		"erase":
			for i in range(1 + phase):
				var e := _hazard("pool", Vector2(clampf(px + (i - phase * 0.5) * T * 3.4, lo, hi), floor_y), w + i * 0.15, col)
				e.width = T * 2.2
				e.tall = 30.0
				e.art = "erase"
				e.life = 2.2
		"mirror":
			for k in range(2 if phase >= 2 else 1):
				var x := clampf(px + k * T * 2.6, lo, hi)
				var down := _hazard("beam", Vector2(x, ceil_y), w + k * 0.25, col)
				down.angle = PI * 0.5
				down.length = floor_y - ceil_y
				var up := _hazard("beam", Vector2(clampf(x + T * 1.6, lo, hi), floor_y), w + 0.35 + k * 0.25, col.lerp(Color.WHITE, 0.4))
				up.angle = -PI * 0.5
				up.length = floor_y - ceil_y
		"stitch":
			var n := 4 + phase
			for i in range(n):
				var x0 := lerpf(lo, hi, float(i) / n)
				var x1 := lerpf(lo, hi, float(i + 1) / n)
				var a := Vector2(x0, ceil_y if i % 2 == 0 else floor_y)
				var b := Vector2(x1, floor_y if i % 2 == 0 else ceil_y)
				var bm := _hazard("beam", a, w + i * 0.22, col)
				bm.angle = (b - a).angle()
				bm.length = a.distance_to(b)
				bm.width = 26.0
		"firewall":
			var spare := clampf(px + (T * 2.5 if _next % 2 == 0 else -T * 2.5), lo, hi)
			var x := lo
			var i := 0
			while x <= hi:
				if absf(x - spare) > T * 1.1:
					var f := _hazard("pillar", Vector2(x, floor_y), w + i * 0.05, col)
					f.tall = T * 2.6
					f.width = 80.0
				x += 110.0
				i += 1
		"prism":
			var from := global_position + Vector2(dir * half.x * 0.6, -half.y * 0.4) * K
			var aim := (Vector2(px, py) - from).angle()
			for k in range(-1, 2):
				var bm := _hazard("beam", from, w + absf(k) * 0.15, Color.from_hsv(fposmod(col.h + k * 0.33, 1.0), 0.7, 1.0))
				bm.angle = aim + k * 0.32
				bm.length = 2600.0
				bm.width = 44.0
		"star":
			get_tree().create_timer(w).timeout.connect(func() -> void:
				if state == S.DEAD:
					return
				var n := 12 + phase * 4
				for i in range(n):
					var orb := InkOrb.new()
					orb.position = position + Vector2(0, -half.y * 0.2) * K
					orb.vel = Vector2.from_angle(i * TAU / n + _t) * (300.0 + phase * 40.0)
					orb.tint = col
					get_parent().add_child(orb)
				AudioManager.play("shoot", 0.6))
		"cages":
			for s: float in [-1.0, 1.0]:
				var b := _hazard("bars", Vector2(clampf(px + s * T * 2.2, lo, hi), floor_y), w, col)
				b.width = 52.0
				b.tall = T * 3.2
				b.life = 3.0
			_hazard("drop", Vector2(clampf(px, lo, hi), ceil_y), w + 0.5, col).art = "key"
		"gust":
			var g := _hazard("gust", Vector2(room_w * 0.5, ceil_y), w, col)
			g.dir = 1.0 if px < room_w * 0.5 else -1.0   # toward the far wall, where the pages fall
			g.life = 2.2
			for i in range(3 + phase):
				_hazard("drop", Vector2(clampf(px + g.dir * (T * 2.0 + i * 160.0), lo, hi), ceil_y), w + 0.4 + i * 0.2, col).art = "letter"
		"flood":
			var dry := clampf(px + (T * 4.0 if px < room_w * 0.5 else -T * 4.0), lo + T, hi - T)
			for side: float in [-1.0, 1.0]:   # everything but one stretch of dry stone
				var x0 := lo - T if side < 0.0 else dry + T * 1.2
				var x1 := dry - T * 1.2 if side < 0.0 else hi + T
				if x1 - x0 < T:
					continue
				var fl := _hazard("pool", Vector2((x0 + x1) * 0.5, floor_y), w + 0.3, col)
				fl.width = x1 - x0
				fl.tall = 54.0
				fl.art = "flood"
				fl.life = 1.8
		"hands":
			var h := _hazard("spin", position + Vector2(0, -half.y * 0.6) * K, w + 0.2, col)
			h.length = T * 7.0
			h.width = 30.0
			h.life = 2.6 + phase * 0.4
			h.spin_speed = 1.2 + phase * 0.25
			h.angle = (Vector2(px, py) - h.position).angle() + PI * 0.5
		"tear":
			var start := lo if px > room_w * 0.5 else hi
			var r := _hazard("rift", Vector2(start, floor_y), w, col)
			r.dir = 1.0 if start == lo else -1.0
			r.speed = 520.0 + phase * 80.0
			r.width = 34.0
			r.life = (hi - lo) / r.speed
		"scribble", "calligraphy":
			var s := _hazard("stroke", Vector2.ZERO, w + 0.2, col)
			var pts := PackedVector2Array()
			var n := 28
			for i in range(n + 1):
				var u := float(i) / n
				var x := lerpf(lo, hi, u) if dir < 0 else lerpf(hi, lo, u)
				var y: float
				if sig == "scribble":   # a hand's quick writing: loops low over the floor
					y = floor_y - T * (1.0 + 0.8 * sin(u * TAU * 3.0 + _t))
				else:   # one great curve of the reed, high at its middle
					y = floor_y - T * 0.8 - sin(u * PI) * T * 3.2
				pts.append(Vector2(x, y))
			s.path = pts
			s.width = 22.0 if sig == "scribble" else 30.0
			s.life = 0.9
		"match":
			for i in range(2 + phase):
				var x := clampf(px + (i - 1) * 170.0, lo, hi)
				_hazard("drop", Vector2(x, ceil_y), w + i * 0.12, col)
				_hazard("drop", Vector2(clampf(room_w - x, lo, hi), ceil_y), w + i * 0.12, col)
		"spill":
			for i in range(2 + phase):
				var x := clampf(lerpf(lo, hi, (i + 0.5) / (2.0 + phase)) + sin(_t + i) * T, lo, hi)
				var sp := _hazard("pool", Vector2(x, floor_y), w + i * 0.1, col)
				sp.width = T * 1.8
				sp.tall = 26.0
				sp.life = 3.5
		"curtain":
			var gap := clampf(px, lo + T * 3.0, hi - T * 3.0)
			for side: float in [-1.0, 1.0]:
				var x0 := 0.0 if side < 0.0 else gap + T * 2.0
				var x1 := gap - T * 2.0 if side < 0.0 else room_w
				var c := _hazard("pool", Vector2((x0 + x1) * 0.5, floor_y), w + 0.3, Color(0.55, 0.08, 0.1))
				c.width = x1 - x0
				c.tall = floor_y - ceil_y
				c.art = "curtain"
				c.life = 1.6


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
	_hit = 1.0
	state = S.RECOVER
	timer = 0.9 * _tempo() * (0.6 if _rage else 1.0)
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
	if stage < stages() and ratio <= 1.0 - float(stage) / stages():
		_next_phase()
	EventBus.boss_bar.emit(_bar_name(), maxf(ratio, 0.0))
	return true


## A roar: everything stops, the boss throws its head back, the screen shakes and flashes, and
## the phase brings what STAGES gives it.
func _next_phase() -> void:
	var fx := String(STAGES[boss_id][stage - 1])
	stage += 1
	phase = 1 + roundi(2.0 * (stage - 1) / (stages() - 1))
	_flips += 1.0
	match fx:
		"faster": _speed *= 0.85
		"double": _double = true
		"rage":
			_rage = true
			_speed *= 0.92
		"storm": _storm = true
		"sig": _sig_every = 1
		"minions":
			_minions = true
			attack = "summon"
			_release()
			state = S.STAGGER
	phase_changed.emit(stage)
	stage_fx.emit(fx)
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
	if SEALS.has(boss_id) and not GameState.collected.has("boss_" + String(SEALS[boss_id])):   # its region's relation, left where it fell
		var seal := ItemPickup.new()
		seal.setup("boss_" + String(SEALS[boss_id]), String(SEALS[boss_id]), Vector2(position.x, floor_y - T * 1.2))
		get_parent().add_child.call_deferred(seal)
	elif KEEPS.has(boss_id) and not GameState.collected.has("boss_keep_" + boss_id):   # what it guarded
		var keep := ItemPickup.new()
		keep.setup("boss_keep_" + boss_id, String(KEEPS[boss_id]), Vector2(position.x, floor_y - T * 1.2))
		get_parent().add_child.call_deferred(keep)
	defeated.emit()
	var tw := create_tween()
	tw.tween_property(self, "_squash", Vector2(1.6, 0.1), 0.9).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 1.0)
	tw.tween_callback(queue_free)


# ------------------------------------------------------------------ drawing
const INK := Color(0.04, 0.03, 0.06)


func _draw() -> void:
	var e: Color = spec["e"]
	var gone_a := 1.0
	if _gone > 0.0:
		gone_a = clampf(absf(_gone - 0.35) / 0.35, 0.0, 1.0)
	var mod := Color(2, 2, 2, gone_a) if _flash > 0.0 else Color(1, 1, 1, gone_a)
	if _rage:   # it burns in its colour from now on
		mod = mod * Color(1.0, 1.0, 1.0).lerp(e, 0.18 + 0.1 * sin(_t * 8.0)) + Color(0, 0, 0, 0)
	var f := float(dir)
	# a pool of shadow under it, and while it gathers an attack, a ring of its colour drawn inward
	if not flies():
		draw_set_transform(Vector2(0, half.y * K), 0.0, Vector2(1.0, 0.2))
		draw_circle(Vector2.ZERO, half.x * K * 1.3, Color(0, 0, 0, 0.35 * gone_a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _aura > 0.0 or _rage:
		var a := maxf(_aura, 0.35 if _rage else 0.0)
		for i in range(3):
			var k := fposmod(a * 1.5 + i / 3.0 + (_t * 0.6 if _rage else 0.0), 1.0)
			draw_arc(Vector2(0, -half.y * 0.2 * K), half.y * K * (2.2 - 1.6 * k), 0.0, TAU, 48, Color(e, 0.5 * k * gone_a * a), 6.0 * k + 1.0)
		draw_circle(Vector2(0, -half.y * 0.2 * K), half.y * K * 1.1, Color(e, 0.10 * a * gone_a))
	var feet := Vector2(0, half.y * K) if not flies() else Vector2.ZERO
	_base = Transform2D(0.0, _squash * K, 0.0, feet - feet * _squash.y)
	_mod = mod
	var eye := _rigged(f)
	# its eye flares as it gathers an attack
	if _aura > 0.05:
		var er := 6.0 + 14.0 * _aura
		draw_set_transform_matrix(_base)
		draw_circle(eye, er + 12.0, Color(e, 0.25 * _aura * gone_a))
		draw_circle(eye, er, Color(e, 0.9 * _aura * gone_a))
		draw_circle(eye, er * 0.45, Color(1, 1, 0.92, _aura * gone_a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The painted body and its parts, moved as RIG says. Returns where its eye is (in _base's space).
func _rigged(f: float) -> Vector2:
	var rig: Dictionary = RIG[boss_id]
	var u := float(rig["u"])
	var used := _used(boss_id)
	var pin := Vector2(used.get_center().x, used.end.y) if not flies() else used.get_center()
	var at := Vector2(0, half.y / 0.85) if not flies() else Vector2.ZERO   # feet on the floor, or its middle
	var rot := 0.0
	var st := Vector2.ONE
	var off := Vector2.ZERO
	var tense := 0.3 * _aura * sin(_t * 47.0)   # it trembles as it gathers
	if rig.has("bob"):
		off.y += sin(_t * float(rig["bob"][1])) * float(rig["bob"][0])
	if rig.has("sway"):
		rot += sin(_t * float(rig["sway"][1])) * float(rig["sway"][0])
	if rig.has("wob"):
		var w := sin(_t * float(rig["wob"][1])) * float(rig["wob"][0])
		st *= Vector2(1.0 + w, 1.0 - w)
	if rig.has("spin"):
		rot += _t * float(rig["spin"]) * (1.0 + 2.5 * _aura) * (1.4 if _rage else 1.0)
	if boss_id == "twin_wardens":   # one above, one below: they turn over at each phase
		rot += PI * ease(fposmod(_flip, 1.0), -2.0) + PI * floorf(_flip)
	off.x += tense * 4.0
	var body_t := Transform2D(rot, Vector2(f * u, u) * st, 0.0, at + off * u)
	var parts: Array = rig.get("parts", [])
	for pt: Array in parts:
		if pt[6]:
			_part(pt, body_t, pin, f)
	var passes := 2 if rig.get("twice", false) else 1
	for k in range(passes):
		var jt := body_t
		if rig.has("jit"):   # the Writer's pencil lines, gone over again a few times a second
			var j := float(rig["jit"]) * u
			var seed := floorf(_t * 7.0) + k * 13.0
			jt.origin += Vector2(sin(seed * 12.9) * j, cos(seed * 7.3) * j)
		draw_set_transform_matrix(_base * jt)
		draw_texture_rect(_tex["body"], Rect2(-pin, Vector2(160, 160)), false, _mod)
	for pt: Array in parts:
		if not pt[6]:
			_part(pt, body_t, pin, f)
	draw_set_transform_matrix(_base)
	return body_t * (Vector2(rig["eye"]) - pin)


## One moving part, pinned to the body at its place, moved by its kind.
func _part(pt: Array, body_t: Transform2D, pin: Vector2, _f: float) -> void:
	var kind := String(pt[3])
	var rot := float(pt[4])
	var off := Vector2.ZERO
	var st: Vector2 = pt[5]
	var p := _player()
	var to_p := Vector2.ZERO
	if p != null:   # where the hero is, seen from the part's pin, in the body's own canvas
		to_p = body_t.affine_inverse().basis_xform(p.global_position - global_position - body_t * (Vector2(pt[1]) - pin))
	match kind:
		"aim":   # rests hanging, reaches for the hero as it gathers
			rot = lerp_angle(rot + sin(_t * 1.5) * 0.15, to_p.angle(), _aura)
		"point":   # held upright, tipped at the hero as it gathers
			rot = lerp_angle(rot + sin(_t * 1.2) * 0.08, atan2(to_p.x, -to_p.y), _aura)
		"snip":   # the blades open and close, faster as it gathers
			rot = lerp_angle(rot + sin(_t * 1.8) * 0.12, to_p.angle(), _aura * 0.8)
			st = Vector2(1.0, 1.0 - 0.75 * absf(sin(_t * (3.0 + 12.0 * _aura))))
		"press":   # held up, comes down as it gathers, slams after
			off.y = lerpf(-20.0, 0.0, _aura) + 6.0 * _hit + sin(_t * 2.0) * 1.5
		"flame":   # flickers, grows as it gathers and with each phase
			var fl := sin(_t * 11.0) + 0.5 * sin(_t * 17.0)
			st = Vector2(1.0 - 0.06 * fl, 1.0 + 0.1 * fl + 0.6 * _aura + 0.1 * (stage - 1))
			rot = sin(_t * 3.0) * 0.07 - velocity.x * 0.0002 * float(dir)
		"hold":   # carried before it, raised as it gathers
			off.y = sin(_t * 2.0) * 2.0 - 10.0 * _aura
			rot = sin(_t * 2.0) * 0.05 - 0.2 * _aura
		"swing":   # the pendulum, beating with its pace
			rot = sin(_t * 3.2 / _speed) * 0.5
		"turn":   # the clock's hands, racing as it gathers
			rot = _t * (0.8 / _speed + 6.0 * _aura)
		"tilt":   # the balance dips toward the hero
			rot = 0.22 * _aura + sin(_t * 1.3) * 0.06
		"dangle":   # the puppeteer's crossbar, its strings jerking as it gathers
			rot = sin(_t * 1.7) * 0.12 + _aura * 0.12 * sin(_t * 9.0)
			off.x = sin(_t * 1.1) * 4.0
	var t := body_t * Transform2D(rot, st, 0.0, Vector2(pt[1]) - pin + off)
	draw_set_transform_matrix(_base * t)
	draw_texture_rect(_tex[pt[0]], Rect2(-Vector2(pt[2]), Vector2(160, 160)), false, _mod)
