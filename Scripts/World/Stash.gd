class_name Stash
extends Node2D
## A breakable hiding place for golden pages (Dec 21, the owner: money comes from old jars, pen
## cases and writing desks you break, set in chosen places, never from random drops). Each holds a
## set number of pages, takes a set number of blows, and stays broken once emptied (saved by id).

const KINDS := {   # art, blows to break, pages inside, half-size of what the sword hits
	"jar": {"hits": 1, "pages": 3, "half": Vector2(34, 46)},
	"pencase": {"hits": 2, "pages": 6, "half": Vector2(52, 26)},
	"bureau": {"hits": 3, "pages": 12, "half": Vector2(56, 72)},
}
const SCALE := 0.62

var kind := "jar"
var stash_id := ""
var _left := 1
var _broken := false
var _shake := 0.0


func setup(p_kind: String, id: String, floor_at: Vector2) -> void:
	kind = p_kind
	stash_id = id
	position = floor_at
	_broken = GameState.collected.has(id)


func _ready() -> void:
	z_index = 3
	_left = int(KINDS[kind]["hits"])
	if not _broken:
		var hb := Hurtbox2D.new()
		var half: Vector2 = KINDS[kind]["half"]
		hb.setup(self, "stash", half * 2.0, Vector2(0, -half.y))
		add_child(hb)


func take_hit(_damage: float, from_pos: Vector2, _kind := "body", _source := "melee") -> bool:
	if _broken:
		return false
	_left -= 1
	_shake = 0.25
	InkFX.scraps(get_parent(), position + Vector2(0, -30), 3)
	AudioManager.play("clang" if kind == "jar" else "hit", 1.3 if kind == "jar" else 0.8, -6.0)
	if _left <= 0:
		_break(from_pos)
	queue_redraw()
	return true


func _break(from_pos: Vector2) -> void:
	_broken = true
	GameState.collect(stash_id, "stash")
	for c in get_children():
		if c is Hurtbox2D:
			c.queue_free()
	AudioManager.play("brittle", 1.4 if kind == "jar" else 1.0, -4.0)
	InkFX.splash(get_parent(), position + Vector2(0, -40), from_pos, 10, Color(0.1, 0.08, 0.12), 360.0)
	var pages := int(KINDS[kind]["pages"])
	var big := pages / 3   # some pages come as thick bundles worth three
	for i in range(pages - big * 3 + big):
		var c := InkCoin.new()
		c.value = 3 if i < big else 1
		c.position = position + Vector2(0, -50)
		c.vel = Vector2(randf_range(-280.0, 280.0), randf_range(-700.0, -420.0))
		get_parent().add_child.call_deferred(c)


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(_shake - delta, 0.0)
		queue_redraw()


func _draw() -> void:
	var tex := ArtLibrary.texture("Stash/%s%s.png" % [kind, "_broken" if _broken else ""])
	if tex == null:
		return
	var k := SCALE / ArtLibrary.K
	var w := 160.0 * ArtLibrary.K
	var jolt := Vector2(sin(_shake * 90.0) * 6.0 * _shake / 0.25, 0.0)
	draw_set_transform(jolt, 0.0, Vector2(k, k))
	draw_texture(tex, Vector2(-w * 0.5, -w * (158.0 / 160.0)), Color(0.9, 0.88, 0.92))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
