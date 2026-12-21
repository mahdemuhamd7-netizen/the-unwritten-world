class_name Props
extends Node2D
## Things the kingdom's writers left on its floors (Dec 21, the owner: the places read empty and
## flat): stacks of books, candelabra, column stumps, scrolls, worn busts, writing desks. Painted
## once by tools/make_props.py; placed by the room's position on open floors, never on a seam,
## a spawn point, a pickup or spikes, so they never hide what the player must see. Drawn once.

const SIZE := 160.0        ## a prop's frame in art units (drawn at ArtLibrary.K px a unit)
const SCALE := 0.62        ## a prop stands a little under the hero's height
## Which props suit each kind of place; any region not named gets the general set.
const SETS := {
	"archive": ["books", "scrolls", "desk", "candles"], "bindery": ["books", "scrolls", "candles"],
	"footnote": ["books", "scrolls"], "desk": ["desk", "candles", "books"], "concordance": ["books", "bust", "candles"],
	"garden": ["stump", "bust"], "calligraphy": ["stump", "scrolls"], "ash": ["stump", "books"],
	"theatre": ["bust", "candles"], "seal": ["candles", "scrolls", "bust"], "city": ["stump", "bust", "books"],
}
const GENERAL := ["stump", "bust", "books", "candles", "scrolls"]

var region := "city"
var spots: Array[Dictionary] = []   ## {pos, name, flip}


## Picks spots on [param tops] ({y, x0, x1}) away from every rect in [param keep_clear].
func place(tops: Array[Dictionary], keep_clear: Array[Rect2], seed_text: String) -> void:
	var names: Array = SETS.get(region, GENERAL)
	var T := WorldPhysics.TILE
	for top in tops:
		var x0 := float(top["x0"]) + T * 1.2
		var x1 := float(top["x1"]) - T * 1.2
		var y := float(top["y"])
		var x := x0
		while x < x1:
			var h := fposmod(sin(x * 0.0123 + y * 0.0457 + float(hash(seed_text) % 1000)) * 43758.5453, 1.0)
			if h > 0.55:
				var foot := Rect2(x - T * 0.7, y - T * 1.6, T * 1.4, T * 1.6)
				var ok := true
				for r in keep_clear:
					if r.intersects(foot):
						ok = false
						break
				if ok:
					spots.append({"pos": Vector2(x, y + 4.0), "name": String(names[int(h * 97.0) % names.size()]), "flip": h > 0.8})
					x += T * 6.0
					continue
			x += T * 2.5
	queue_redraw()


func _draw() -> void:
	var k := SCALE / ArtLibrary.K
	for s in spots:
		var tex := ArtLibrary.texture("Props/%s.png" % String(s["name"]))
		if tex == null:
			continue
		var p: Vector2 = s["pos"]
		var w := SIZE * ArtLibrary.K
		draw_set_transform(p, 0.0, Vector2(-k if bool(s["flip"]) else k, k))
		draw_texture(tex, Vector2(-w * 0.5, -w * (158.0 / 160.0)), Color(0.82, 0.8, 0.86))   # a shade darker than the play
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
