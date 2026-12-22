class_name Creature
extends CharacterBody2D
## Data-driven creature for regions 4–20. A kind (KINDS) picks one of five behaviours and one of
## twelve drawn bodies, with its region's colours. Every attack is telegraphed: the creature
## stops, shivers and its eye flares before it charges, hops, swoops or shoots.
##   walker  — patrols, turns at walls and edges
##   charger — patrols; on sight winds up, then rushes until it hits a wall (then dazed)
##   hopper  — patrols; on sight crouches, then leaps at the hero
##   flyer   — drifts around home; on sight rears back, then swoops through
##   shooter — keeps its distance; on sight winds up, then spits a slow ink orb

signal defeated

const KINDS := {
	# 4 Blooming Margin Garden — pale green
	"thorn_crawler": {"arch": "walker", "shape": "spiky", "hp": 3, "c": Color(0.42, 0.62, 0.34), "d": Color(0.16, 0.3, 0.14), "l": Color(0.78, 0.92, 0.6), "e": Color(0.95, 0.35, 0.45)},
	"bloom_spitter": {"arch": "shooter", "shape": "flower", "hp": 3, "c": Color(0.9, 0.62, 0.72), "d": Color(0.3, 0.45, 0.22), "l": Color(1.0, 0.9, 0.95), "e": Color(0.98, 0.85, 0.3)},
	"seed_moth": {"arch": "flyer", "shape": "winged", "hp": 2, "c": Color(0.7, 0.82, 0.5), "d": Color(0.3, 0.42, 0.2), "l": Color(0.95, 1.0, 0.8), "e": Color(0.95, 0.4, 0.3)},
	# 5 Inverted Tower — silver
	"comma_guard": {"arch": "charger", "shape": "comma", "hp": 4, "c": Color(0.78, 0.8, 0.88), "d": Color(0.3, 0.32, 0.42), "l": Color(1, 1, 1), "e": Color(0.4, 0.75, 1.0)},
	"sky_eye": {"arch": "shooter", "shape": "orb", "hp": 3, "c": Color(0.82, 0.86, 0.95), "d": Color(0.35, 0.4, 0.55), "l": Color(1, 1, 1), "e": Color(0.3, 0.55, 1.0)},
	"vane_bird": {"arch": "flyer", "shape": "winged", "hp": 2, "c": Color(0.7, 0.74, 0.84), "d": Color(0.28, 0.3, 0.4), "l": Color(0.95, 0.97, 1.0), "e": Color(0.4, 0.75, 1.0)},
	# 6 Bindery of Threads — red thread
	"stitch_spider": {"arch": "hopper", "shape": "insect", "hp": 3, "c": Color(0.72, 0.16, 0.2), "d": Color(0.3, 0.05, 0.08), "l": Color(0.95, 0.6, 0.55), "e": Color(1.0, 0.85, 0.4)},
	"needle_darter": {"arch": "charger", "shape": "needle", "hp": 3, "c": Color(0.8, 0.8, 0.84), "d": Color(0.35, 0.1, 0.12), "l": Color(1, 1, 1), "e": Color(0.9, 0.2, 0.25)},
	"spool_roller": {"arch": "walker", "shape": "wheel", "hp": 4, "c": Color(0.62, 0.42, 0.28), "d": Color(0.3, 0.06, 0.08), "l": Color(0.85, 0.2, 0.24), "e": Color(1.0, 0.85, 0.4)},
	# 7 Ash Index — embers
	"cinder_note": {"arch": "flyer", "shape": "flame", "hp": 2, "c": Color(1.0, 0.5, 0.18), "d": Color(0.35, 0.1, 0.05), "l": Color(1.0, 0.88, 0.5), "e": Color(1, 1, 0.85)},
	"ash_heap": {"arch": "walker", "shape": "blob", "hp": 4, "c": Color(0.35, 0.32, 0.32), "d": Color(0.12, 0.1, 0.1), "l": Color(0.6, 0.55, 0.52), "e": Color(1.0, 0.45, 0.15)},
	"char_page": {"arch": "shooter", "shape": "page", "hp": 3, "c": Color(0.45, 0.32, 0.22), "d": Color(0.12, 0.08, 0.06), "l": Color(0.95, 0.55, 0.2), "e": Color(1.0, 0.6, 0.2)},
	# 8 Glass Inkwells — glass
	"reflection_twin": {"arch": "charger", "shape": "shard", "hp": 3, "c": Color(0.6, 0.9, 0.95, 0.8), "d": Color(0.15, 0.35, 0.45), "l": Color(1, 1, 1), "e": Color(0.9, 0.3, 0.9)},
	"prism_mote": {"arch": "shooter", "shape": "orb", "hp": 2, "c": Color(0.7, 0.95, 1.0, 0.75), "d": Color(0.2, 0.4, 0.55), "l": Color(1, 1, 1), "e": Color(1.0, 0.45, 0.85)},
	"glass_hopper": {"arch": "hopper", "shape": "block", "hp": 3, "c": Color(0.55, 0.85, 0.9, 0.85), "d": Color(0.15, 0.35, 0.45), "l": Color(0.95, 1.0, 1.0), "e": Color(0.9, 0.3, 0.9)},
	# 9 Footnote Caverns — cramped, ochre
	"footnote_mite": {"arch": "hopper", "shape": "insect", "hp": 2, "c": Color(0.7, 0.55, 0.3), "d": Color(0.28, 0.2, 0.1), "l": Color(0.95, 0.85, 0.6), "e": Color(0.3, 0.9, 0.5)},
	"asterisk_spinner": {"arch": "charger", "shape": "star", "hp": 3, "c": Color(0.85, 0.75, 0.45), "d": Color(0.3, 0.22, 0.1), "l": Color(1, 0.95, 0.75), "e": Color(0.3, 0.9, 0.5)},
	"dagger_bat": {"arch": "flyer", "shape": "winged", "hp": 2, "c": Color(0.5, 0.4, 0.25), "d": Color(0.2, 0.14, 0.08), "l": Color(0.85, 0.75, 0.5), "e": Color(0.3, 0.9, 0.5)},
	# 10 Seal Vaults — wax
	"wax_golem": {"arch": "walker", "shape": "wax", "hp": 5, "c": Color(0.75, 0.15, 0.15), "d": Color(0.35, 0.05, 0.05), "l": Color(0.98, 0.5, 0.4), "e": Color(1.0, 0.9, 0.5)},
	"key_crab": {"arch": "charger", "shape": "insect", "hp": 3, "c": Color(0.8, 0.65, 0.25), "d": Color(0.35, 0.25, 0.08), "l": Color(1.0, 0.9, 0.55), "e": Color(0.8, 0.15, 0.15)},
	"seal_drop": {"arch": "shooter", "shape": "wax", "hp": 3, "c": Color(0.6, 0.12, 0.2), "d": Color(0.28, 0.04, 0.08), "l": Color(0.95, 0.45, 0.5), "e": Color(1.0, 0.9, 0.5)},
	# 11 Wind Scriptorium — open sky
	"kite_scribe": {"arch": "flyer", "shape": "kite", "hp": 2, "c": Color(0.95, 0.9, 0.75), "d": Color(0.35, 0.45, 0.6), "l": Color(1, 1, 1), "e": Color(0.95, 0.4, 0.3)},
	"gust_page": {"arch": "charger", "shape": "page", "hp": 2, "c": Color(0.92, 0.9, 0.82), "d": Color(0.4, 0.45, 0.55), "l": Color(1, 1, 1), "e": Color(0.3, 0.55, 0.9)},
	"quill_hawk": {"arch": "shooter", "shape": "winged", "hp": 3, "c": Color(0.85, 0.82, 0.75), "d": Color(0.3, 0.32, 0.4), "l": Color(1, 1, 1), "e": Color(0.95, 0.6, 0.2)},
	# 12 Palimpsest Sea — layered water
	"ink_eel": {"arch": "flyer", "shape": "serpent", "hp": 3, "c": Color(0.2, 0.35, 0.6), "d": Color(0.05, 0.1, 0.25), "l": Color(0.55, 0.8, 0.95), "e": Color(0.95, 0.95, 0.5)},
	"draft_crab": {"arch": "walker", "shape": "insect", "hp": 4, "c": Color(0.45, 0.55, 0.7), "d": Color(0.15, 0.2, 0.3), "l": Color(0.8, 0.9, 1.0), "e": Color(0.95, 0.95, 0.5)},
	"bubble_reader": {"arch": "shooter", "shape": "orb", "hp": 2, "c": Color(0.5, 0.75, 0.9, 0.7), "d": Color(0.1, 0.25, 0.4), "l": Color(1, 1, 1), "e": Color(0.95, 0.95, 0.5)},
	# 13 Clockwork Calendar — brass
	"date_wheel": {"arch": "charger", "shape": "wheel", "hp": 4, "c": Color(0.82, 0.62, 0.25), "d": Color(0.35, 0.22, 0.06), "l": Color(1.0, 0.88, 0.5), "e": Color(0.2, 0.8, 0.8)},
	"tick_beetle": {"arch": "hopper", "shape": "insect", "hp": 3, "c": Color(0.7, 0.5, 0.2), "d": Color(0.3, 0.18, 0.05), "l": Color(1.0, 0.85, 0.45), "e": Color(0.2, 0.8, 0.8)},
	"pendulum_bob": {"arch": "flyer", "shape": "orb", "hp": 3, "c": Color(0.85, 0.7, 0.3), "d": Color(0.35, 0.25, 0.08), "l": Color(1, 0.95, 0.7), "e": Color(0.2, 0.8, 0.8)},
	# 14 Edge of the Page — white void
	"blank_one": {"arch": "walker", "shape": "blob", "hp": 4, "c": Color(0.95, 0.95, 0.95), "d": Color(0.6, 0.6, 0.65), "l": Color(1, 1, 1), "e": Color(0.1, 0.1, 0.1)},
	"tear_fly": {"arch": "flyer", "shape": "page", "hp": 2, "c": Color(0.9, 0.9, 0.88), "d": Color(0.5, 0.5, 0.55), "l": Color(1, 1, 1), "e": Color(0.1, 0.1, 0.1)},
	"void_mouth": {"arch": "shooter", "shape": "orb", "hp": 3, "c": Color(0.12, 0.12, 0.14), "d": Color(0.0, 0.0, 0.0), "l": Color(0.85, 0.85, 0.9), "e": Color(1, 1, 1)},
	# 15 The Writer's Desk — candle and ink
	"stray_stroke": {"arch": "charger", "shape": "scribble", "hp": 3, "c": Color(0.1, 0.08, 0.15), "d": Color(0.0, 0.0, 0.0), "l": Color(0.4, 0.35, 0.55), "e": Color(1.0, 0.75, 0.3)},
	"wax_drip": {"arch": "hopper", "shape": "wax", "hp": 3, "c": Color(0.95, 0.88, 0.7), "d": Color(0.6, 0.5, 0.3), "l": Color(1, 1, 0.9), "e": Color(1.0, 0.5, 0.15)},
	"blot_spitter": {"arch": "shooter", "shape": "blob", "hp": 3, "c": Color(0.12, 0.1, 0.22), "d": Color(0.02, 0.02, 0.05), "l": Color(0.4, 0.4, 0.7), "e": Color(1.0, 0.75, 0.3)},
	# 16 The Lost Concordance — gold and dust
	"index_hound": {"arch": "charger", "shape": "hound", "hp": 4, "c": Color(0.85, 0.7, 0.35), "d": Color(0.35, 0.25, 0.1), "l": Color(1.0, 0.92, 0.6), "e": Color(0.9, 0.2, 0.2)},
	"cross_ref": {"arch": "flyer", "shape": "star", "hp": 2, "c": Color(0.95, 0.82, 0.45), "d": Color(0.4, 0.3, 0.1), "l": Color(1, 1, 0.8), "e": Color(0.9, 0.2, 0.2)},
	"dust_reader": {"arch": "shooter", "shape": "blob", "hp": 3, "c": Color(0.75, 0.65, 0.45), "d": Color(0.3, 0.25, 0.15), "l": Color(0.95, 0.9, 0.7), "e": Color(0.9, 0.2, 0.2)},
	# 17 Gutter of Spilled Ink — black rivers
	"spill_leech": {"arch": "walker", "shape": "serpent", "hp": 3, "c": Color(0.08, 0.08, 0.12), "d": Color(0.0, 0.0, 0.0), "l": Color(0.35, 0.4, 0.6), "e": Color(0.6, 1.0, 0.6)},
	"rain_drop": {"arch": "hopper", "shape": "blob", "hp": 2, "c": Color(0.15, 0.15, 0.25), "d": Color(0.02, 0.02, 0.06), "l": Color(0.5, 0.55, 0.8), "e": Color(0.6, 1.0, 0.6)},
	"gutter_gull": {"arch": "flyer", "shape": "winged", "hp": 2, "c": Color(0.25, 0.25, 0.32), "d": Color(0.05, 0.05, 0.08), "l": Color(0.6, 0.62, 0.75), "e": Color(0.6, 1.0, 0.6)},
	# 18 Garden of Calligraphy — flowing letters
	"knot_serpent": {"arch": "flyer", "shape": "serpent", "hp": 3, "c": Color(0.12, 0.3, 0.28), "d": Color(0.03, 0.1, 0.1), "l": Color(0.45, 0.85, 0.7), "e": Color(1.0, 0.8, 0.3)},
	"reed_stalker": {"arch": "charger", "shape": "needle", "hp": 3, "c": Color(0.55, 0.6, 0.3), "d": Color(0.2, 0.25, 0.1), "l": Color(0.9, 0.95, 0.6), "e": Color(1.0, 0.8, 0.3)},
	"dot_spitter": {"arch": "shooter", "shape": "flower", "hp": 3, "c": Color(0.2, 0.5, 0.45), "d": Color(0.05, 0.18, 0.15), "l": Color(0.7, 0.95, 0.85), "e": Color(1.0, 0.8, 0.3)},
	# 19 Theatre of Stories — paper stage
	"puppet_player": {"arch": "walker", "shape": "puppet", "hp": 4, "c": Color(0.85, 0.3, 0.25), "d": Color(0.25, 0.08, 0.06), "l": Color(0.98, 0.85, 0.6), "e": Color(1, 1, 1)},
	"shadow_double": {"arch": "charger", "shape": "puppet", "hp": 3, "c": Color(0.08, 0.06, 0.1), "d": Color(0.0, 0.0, 0.0), "l": Color(0.3, 0.25, 0.35), "e": Color(1.0, 0.85, 0.4)},
	"curtain_bat": {"arch": "flyer", "shape": "winged", "hp": 2, "c": Color(0.6, 0.1, 0.15), "d": Color(0.25, 0.03, 0.05), "l": Color(0.95, 0.75, 0.3), "e": Color(1, 1, 1)},
	# 20 The First Draft — pencil on white
	"scribble": {"arch": "charger", "shape": "scribble", "hp": 3, "c": Color(0.35, 0.35, 0.38), "d": Color(0.15, 0.15, 0.17), "l": Color(0.7, 0.7, 0.72), "e": Color(0.9, 0.2, 0.2)},
	"eraser_crumb": {"arch": "hopper", "shape": "block", "hp": 3, "c": Color(0.92, 0.6, 0.62), "d": Color(0.55, 0.3, 0.32), "l": Color(1, 0.85, 0.85), "e": Color(0.15, 0.15, 0.17)},
	"sketch_bird": {"arch": "flyer", "shape": "winged", "hp": 2, "c": Color(0.85, 0.85, 0.86), "d": Color(0.35, 0.35, 0.38), "l": Color(1, 1, 1), "e": Color(0.15, 0.15, 0.17)},
	# مقالع الممحاة (quarry)
	"eraser_crawler": {"arch": "walker", "shape": "blob", "hp": 4, "c": Color(0.92, 0.55, 0.62), "d": Color(0.4, 0.15, 0.22), "l": Color(1, 0.85, 0.88), "e": Color(0.3, 0.45, 1), "size": 1.25, "pace": 0.7},
	"pencil_digger": {"arch": "charger", "shape": "needle", "hp": 3, "c": Color(0.85, 0.7, 0.45), "d": Color(0.3, 0.2, 0.1), "l": Color(1, 0.9, 0.7), "e": Color(0.3, 0.45, 1), "size": 1.0, "pace": 1.25},
	"eraser_dust": {"arch": "flyer", "shape": "orb", "hp": 2, "c": Color(0.95, 0.75, 0.8), "d": Color(0.45, 0.25, 0.3), "l": Color(1, 1, 1), "e": Color(0.3, 0.45, 1), "size": 0.7, "pace": 1.3},
	# سهوب المسطرة (steppe)
	"ruler_soldier": {"arch": "charger", "shape": "block", "hp": 4, "c": Color(0.85, 0.7, 0.42), "d": Color(0.32, 0.24, 0.1), "l": Color(1, 0.92, 0.65), "e": Color(0.25, 0.45, 1), "size": 1.2, "pace": 0.9},
	"set_square": {"arch": "hopper", "shape": "shard", "hp": 3, "c": Color(0.75, 0.85, 0.9, 0.85), "d": Color(0.2, 0.3, 0.4), "l": Color(1, 1, 1), "e": Color(0.25, 0.45, 1), "size": 0.9, "pace": 1.1},
	"drafting_pen": {"arch": "flyer", "shape": "needle", "hp": 2, "c": Color(0.3, 0.42, 0.85), "d": Color(0.1, 0.15, 0.35), "l": Color(0.7, 0.8, 1), "e": Color(1, 0.85, 0.4), "size": 0.85, "pace": 1.2},
	# قلعة الدبّاسة (stapler)
	"stapler_soldier": {"arch": "charger", "shape": "block", "hp": 5, "c": Color(0.55, 0.58, 0.65), "d": Color(0.18, 0.2, 0.25), "l": Color(0.9, 0.92, 1), "e": Color(0.95, 0.2, 0.2), "size": 1.35, "pace": 0.75},
	"staple_cannon": {"arch": "shooter", "shape": "block", "hp": 4, "c": Color(0.7, 0.15, 0.15), "d": Color(0.25, 0.05, 0.05), "l": Color(0.95, 0.5, 0.45), "e": Color(1, 0.9, 0.5), "size": 1.2, "pace": 0.6},
	"pin_bomb": {"arch": "flyer", "shape": "orb", "hp": 2, "c": Color(0.9, 0.25, 0.2), "d": Color(0.3, 0.05, 0.05), "l": Color(1, 0.7, 0.6), "e": Color(1, 0.95, 0.6), "size": 0.7, "pace": 1.35},
	# طواحين المبراة (sharpener)
	"spinning_sharpener": {"arch": "charger", "shape": "wheel", "hp": 4, "c": Color(0.7, 0.72, 0.78), "d": Color(0.25, 0.25, 0.3), "l": Color(1, 1, 1), "e": Color(0.2, 0.65, 1), "size": 1.0, "pace": 1.3},
	"sharp_pencil": {"arch": "hopper", "shape": "needle", "hp": 3, "c": Color(0.95, 0.75, 0.4), "d": Color(0.35, 0.2, 0.08), "l": Color(1, 0.92, 0.7), "e": Color(0.2, 0.65, 1), "size": 0.9, "pace": 1.15},
	"flying_shaving": {"arch": "flyer", "shape": "page", "hp": 2, "c": Color(0.88, 0.66, 0.4), "d": Color(0.4, 0.25, 0.1), "l": Color(1, 0.9, 0.7), "e": Color(0.2, 0.65, 1), "size": 0.75, "pace": 1.1},
	# الأراضي المطويّة (folded)
	"paper_frog": {"arch": "hopper", "shape": "page", "hp": 3, "c": Color(0.55, 0.75, 0.5), "d": Color(0.2, 0.3, 0.18), "l": Color(0.9, 1, 0.85), "e": Color(0.95, 0.7, 0.2), "size": 0.85, "pace": 1.2},
	"folded_fox": {"arch": "charger", "shape": "shard", "hp": 3, "c": Color(0.92, 0.55, 0.3), "d": Color(0.35, 0.18, 0.08), "l": Color(1, 0.88, 0.7), "e": Color(0.95, 0.7, 0.2), "size": 1.1, "pace": 1.35},
	"paper_crane": {"arch": "flyer", "shape": "kite", "hp": 2, "c": Color(0.95, 0.93, 0.88), "d": Color(0.4, 0.45, 0.55), "l": Color(1, 1, 1), "e": Color(0.95, 0.7, 0.2), "size": 1.0, "pace": 0.9},
	# أطلس الدبابيس (pinboard)
	"pin_soldier": {"arch": "walker", "shape": "needle", "hp": 4, "c": Color(0.85, 0.2, 0.2), "d": Color(0.3, 0.06, 0.06), "l": Color(1, 0.6, 0.55), "e": Color(1, 0.9, 0.4), "size": 0.9, "pace": 1.0},
	"file_clip": {"arch": "charger", "shape": "block", "hp": 3, "c": Color(0.7, 0.72, 0.78), "d": Color(0.25, 0.26, 0.3), "l": Color(1, 1, 1), "e": Color(0.95, 0.2, 0.2), "size": 1.15, "pace": 1.2},
	"sticky_note": {"arch": "flyer", "shape": "page", "hp": 2, "c": Color(0.98, 0.88, 0.35), "d": Color(0.45, 0.38, 0.1), "l": Color(1, 1, 0.8), "e": Color(0.95, 0.2, 0.2), "size": 0.8, "pace": 0.8},
	# دهاليز البريد (postal)
	"biting_envelope": {"arch": "charger", "shape": "page", "hp": 3, "c": Color(0.92, 0.88, 0.75), "d": Color(0.35, 0.3, 0.2), "l": Color(1, 1, 0.92), "e": Color(0.9, 0.2, 0.2), "size": 1.0, "pace": 1.25},
	"rolling_parcel": {"arch": "walker", "shape": "block", "hp": 4, "c": Color(0.7, 0.52, 0.3), "d": Color(0.3, 0.2, 0.1), "l": Color(0.95, 0.8, 0.55), "e": Color(0.9, 0.2, 0.2), "size": 1.3, "pace": 0.7},
	"flying_stamp": {"arch": "flyer", "shape": "page", "hp": 2, "c": Color(0.85, 0.3, 0.25), "d": Color(0.3, 0.08, 0.06), "l": Color(1, 0.7, 0.6), "e": Color(0.95, 0.85, 0.3), "size": 0.75, "pace": 1.2},
	# مثلجة المصحّح (glacier)
	"corrector_bottle": {"arch": "shooter", "shape": "wax", "hp": 3, "c": Color(0.95, 0.96, 0.98), "d": Color(0.45, 0.5, 0.6), "l": Color(1, 1, 1), "e": Color(0.2, 0.45, 1), "size": 1.1, "pace": 0.6},
	"correction_tape": {"arch": "walker", "shape": "wheel", "hp": 4, "c": Color(0.9, 0.92, 0.95), "d": Color(0.35, 0.4, 0.5), "l": Color(1, 1, 1), "e": Color(0.2, 0.45, 1), "size": 1.0, "pace": 1.2},
	"whiteout_flake": {"arch": "flyer", "shape": "star", "hp": 2, "c": Color(0.96, 0.98, 1), "d": Color(0.5, 0.58, 0.7), "l": Color(1, 1, 1), "e": Color(0.2, 0.45, 1), "size": 0.7, "pace": 0.8},
	# كهوف القلم المضيء (highlighter)
	"blackout_marker": {"arch": "charger", "shape": "needle", "hp": 4, "c": Color(0.12, 0.12, 0.15), "d": Color(0, 0, 0), "l": Color(0.5, 1, 0.4), "e": Color(0.85, 1, 0.25), "size": 1.15, "pace": 1.3},
	"biting_cap": {"arch": "hopper", "shape": "insect", "hp": 3, "c": Color(0.95, 0.25, 0.75), "d": Color(0.3, 0.05, 0.25), "l": Color(1, 0.7, 0.95), "e": Color(0.85, 1, 0.25), "size": 0.8, "pace": 1.25},
	"glow_firefly": {"arch": "flyer", "shape": "orb", "hp": 2, "c": Color(0.8, 1, 0.3), "d": Color(0.25, 0.35, 0.05), "l": Color(1, 1, 0.8), "e": Color(1, 0.3, 0.8), "size": 0.6, "pace": 1.4},
	# مرصد البركار (observatory)
	"compass_walker": {"arch": "walker", "shape": "needle", "hp": 4, "c": Color(0.8, 0.7, 0.4), "d": Color(0.3, 0.25, 0.1), "l": Color(1, 0.95, 0.7), "e": Color(0.5, 0.75, 1), "size": 1.1, "pace": 0.85},
	"telescope_guard": {"arch": "shooter", "shape": "orb", "hp": 4, "c": Color(0.55, 0.45, 0.3), "d": Color(0.2, 0.15, 0.08), "l": Color(0.95, 0.85, 0.55), "e": Color(0.5, 0.75, 1), "size": 1.3, "pace": 0.6},
	"thorn_star": {"arch": "flyer", "shape": "star", "hp": 2, "c": Color(1, 0.88, 0.45), "d": Color(0.4, 0.3, 0.08), "l": Color(1, 1, 0.85), "e": Color(0.5, 0.75, 1), "size": 0.8, "pace": 1.25},
	# وادي المقص (scissors)
	"walking_scissors": {"arch": "charger", "shape": "shard", "hp": 4, "c": Color(0.75, 0.76, 0.82), "d": Color(0.25, 0.26, 0.3), "l": Color(1, 1, 1), "e": Color(0.95, 0.2, 0.2), "size": 1.2, "pace": 1.3},
	"tape_roll": {"arch": "walker", "shape": "wheel", "hp": 4, "c": Color(0.85, 0.8, 0.6), "d": Color(0.35, 0.3, 0.18), "l": Color(1, 0.95, 0.8), "e": Color(0.95, 0.2, 0.2), "size": 1.15, "pace": 0.8},
	"paper_clipping": {"arch": "flyer", "shape": "page", "hp": 2, "c": Color(0.95, 0.85, 0.8), "d": Color(0.45, 0.2, 0.18), "l": Color(1, 1, 1), "e": Color(0.95, 0.2, 0.2), "size": 0.75, "pace": 1.2},
	# هضاب الآلة الكاتبة (typewriter)
	"type_hammer": {"arch": "charger", "shape": "block", "hp": 5, "c": Color(0.2, 0.2, 0.22), "d": Color(0.05, 0.05, 0.06), "l": Color(0.85, 0.82, 0.75), "e": Color(0.9, 0.15, 0.15), "size": 1.4, "pace": 0.7},
	"biting_key": {"arch": "hopper", "shape": "block", "hp": 3, "c": Color(0.88, 0.85, 0.78), "d": Color(0.2, 0.2, 0.22), "l": Color(1, 1, 0.95), "e": Color(0.9, 0.15, 0.15), "size": 0.85, "pace": 1.3},
	"ribbon_coil": {"arch": "flyer", "shape": "serpent", "hp": 3, "c": Color(0.12, 0.12, 0.14), "d": Color(0, 0, 0), "l": Color(0.8, 0.15, 0.15), "e": Color(1, 0.9, 0.6), "size": 1.1, "pace": 1.0},
}

const HALF := Vector2(32, 28)
const SIGHT := 7.0 * WorldPhysics.TILE
enum S { IDLE, WINDUP, ACT, RECOVER, DAZED, DEAD }

var kind := "thorn_crawler"
var spec: Dictionary = {}
var arch := "walker"
var size := 1.0   # body and hitbox scale together (KINDS "size")
var pace := 1.0   # how fast it patrols, rushes and swoops (KINDS "pace")
var shape := "blob"
var col := Color.WHITE
var dark := Color.BLACK
var lite := Color.WHITE
var eye_col := Color.RED

var state := S.IDLE
var dir := -1
var health := HealthComponent.new()
var timer := 0.0
var cool := 0.0
var home := Vector2.ZERO
var _t := 0.0
var _flash := 0.0
var _push := 0.0   ## what is left of the last blow's shove
var _squash := Vector2.ONE
var _aim := Vector2.RIGHT
## Attack tells (Dec 21, the owner: "not a red dot, something strong"): each kind of attack shows
## and sounds its own warning while it winds up, and a glint marks the instant it is let go.
const WINDUP := 0.7
const FLY_WINDUP := 0.65
const RELEASE := 0.16       ## the glint and its ring this long before the attack goes
var _tell := 0.0            ## 0 to 1 through the wind-up
var _glint := 0.0           ## the release glint, counting down
var _rang := false
var _mark := Vector2.INF    ## where a leap will come down (global), or INF
var _to_p := Vector2.ZERO
var _locked := false        ## a swoop's line is set: it will fly exactly there


func setup(kind_id: String) -> void:
	kind = kind_id if KINDS.has(kind_id) else "thorn_crawler"
	spec = KINDS[kind]
	arch = String(spec["arch"])
	shape = String(spec["shape"])
	size = float(spec.get("size", 1.0))
	pace = float(spec.get("pace", 1.0))
	# (Dec 21, the owner: "they look like a children's game") the grim pass: every body is worn
	# and ink-stained, colours muted toward old ink, so only the eye burns bright
	col = _grim(spec["c"], 0.38)
	dark = _grim(spec["d"], 0.2).darkened(0.25)
	lite = _grim(spec["l"], 0.3).darkened(0.12)
	eye_col = spec["e"]


const GRIME := Color(0.11, 0.09, 0.12)


static func _grim(c: Color, k: float) -> Color:
	var g := c.lerp(Color(c.get_luminance(), c.get_luminance(), c.get_luminance(), c.a), 0.4)   # desaturate
	return Color(g.lerp(GRIME, k), c.a)


func flies() -> bool:
	return arch == "flyer"


func _ready() -> void:
	InkMaterial.apply(self)   # painterly texture on the body
	if spec.is_empty():
		setup(kind)
	scale *= size   # uniform, so the drawn body, the collider and the hurtbox stay the same shape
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
	health.setup(float(spec["hp"]))
	health.died.connect(_die)
	home = position
	_t = fmod(absf(position.x) * 0.013, 3.0)


func _physics_process(delta: float) -> void:
	if state == S.DEAD:
		return
	_push = CombatSystem.knock(self, _push, HALF * size, delta, not flies())
	_t += delta
	timer -= delta
	cool = maxf(cool - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	_glint = maxf(_glint - delta, 0.0)
	if state != S.WINDUP and state != S.ACT:
		_mark = Vector2.INF
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 9.0))
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	var sees := false
	var to_p := Vector2.ZERO
	if p != null and not p.dead:
		to_p = p.global_position - global_position
		sees = to_p.length() < SIGHT and (flies() or absf(to_p.y) < 3.5 * WorldPhysics.TILE)
	match arch:
		"flyer":
			_fly(delta, p, sees, to_p)
		_:
			_ground(delta, sees, to_p)
	if p != null and not p.dead and state != S.DAZED \
			and CombatSystem.rects_touch(global_position, HALF * 0.85 * size, p.global_position, PlayerController.HALF):
		p.take_hit(1.0 if state == S.ACT else 0.5, global_position)
	queue_redraw()


func _ground(delta: float, sees: bool, to_p: Vector2) -> void:
	match state:
		S.IDLE:
			var speed := 58.0 if arch != "shooter" else 32.0
			speed *= pace * (0.85 + 0.15 * sin(_t * 1.3))   # an unhurried, uneven gait, not a conveyor belt
			velocity.x = dir * speed
			if is_on_wall() or _edge_ahead():
				dir = -dir
			if sees and cool <= 0.0 and arch != "walker" and is_on_floor():
				dir = 1 if to_p.x > 0.0 else -1
				_aim = to_p.normalized()
				state = S.WINDUP
				timer = WINDUP
				_begin_tell()
		S.WINDUP:   # the tell: it stops and gathers itself, each kind in its own way
			velocity.x = 0.0
			var k := 1.0 - maxf(timer, 0.0) / WINDUP
			_tell = k
			_release_cue()
			match arch:
				"charger":   # head down, weight back, a paw scraping the floor
					_squash = Vector2(1.0 + 0.2 * k + sin(_t * 70.0) * 0.03, 1.0 - 0.18 * k)
				"hopper":    # a deep crouch, like a spring pressed down
					_squash = Vector2(1.0 + 0.3 * k * k + sin(_t * 80.0) * 0.02, 1.0 - 0.36 * k * k)
				"shooter":   # it swells as the shot fills it
					_squash = Vector2(1.0 + 0.12 * k + sin(_t * 50.0) * 0.04 * k, 1.0 + 0.16 * k)
				_:
					_squash = Vector2(1.0 + 0.18 * k + sin(_t * 70.0) * 0.03, 1.0 - 0.22 * k)
			if timer <= 0.0:
				_end_tell()
				state = S.ACT
				match arch:
					"charger":
						timer = 1.0
						AudioManager.play("transit", 0.8, -6.0)
					"hopper":
						velocity = Vector2(dir * 330.0, -760.0)
						_squash = Vector2(0.75, 1.3)
						AudioManager.play("jump", 0.8, -4.0)
					"shooter":
						_shoot()
						state = S.RECOVER
						timer = 0.6
		S.ACT:
			match arch:
				"charger":
					velocity.x = move_toward(velocity.x, dir * 400.0 * pace, 1600.0 * get_physics_process_delta_time())   # builds up speed
					if is_on_wall() or timer <= 0.0 or _edge_ahead():
						_squash = Vector2(1.3, 0.7)
						state = S.DAZED if is_on_wall() else S.RECOVER
						timer = 0.9
						velocity.x = -dir * 120.0
						if is_on_wall():
							AudioManager.play("clang", 0.8, -4.0)
				"hopper":
					if is_on_floor() and velocity.y >= 0.0:
						_squash = Vector2(1.35, 0.65)
						velocity.x = 0.0
						state = S.RECOVER
						timer = 0.5
						AudioManager.play("land", 0.8, -4.0)
				_:
					state = S.RECOVER
		S.RECOVER, S.DAZED:
			velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
			if timer <= 0.0:
				state = S.IDLE
				cool = 1.6
	velocity.y = minf(velocity.y + WorldPhysics.GRAVITY_FALL * delta, 1800.0)
	move_and_slide()


func _fly(delta: float, p: PlayerController, sees: bool, to_p: Vector2) -> void:
	var want := Vector2.ZERO
	match state:
		S.IDLE:
			want = home + Vector2(sin(_t * 0.9) * 90.0, sin(_t * 1.7) * 30.0) - global_position
			velocity = velocity.lerp(want * 2.0 * pace, minf(1.0, delta * 3.0))
			if sees and cool <= 0.0:
				state = S.WINDUP
				timer = FLY_WINDUP
				_begin_tell()
		S.WINDUP:   # it rears back, wings wide, and draws the line it will fly along
			velocity = velocity.lerp(-to_p.normalized() * 120.0, minf(1.0, delta * 6.0))
			_tell = 1.0 - maxf(timer, 0.0) / FLY_WINDUP
			_squash = Vector2(1.0 + 0.15 * _tell + sin(_t * 60.0) * 0.05, 1.0 - 0.08 * _tell)
			if not _locked:
				_to_p = to_p
				if timer <= RELEASE + 0.1 and p != null:   # the line is set a moment before it goes
					_aim = (p.global_position - global_position).normalized()
					_locked = true
			_release_cue()
			if timer <= 0.0 and p != null:
				if not _locked:
					_aim = (p.global_position - global_position).normalized()
				_end_tell()
				state = S.ACT
				timer = 0.8
				AudioManager.play("transit", 1.3, -7.0)
		S.ACT:
			velocity = velocity.lerp(_aim * 420.0 * pace, minf(1.0, delta * 4.0))
			if timer <= 0.0:
				state = S.RECOVER
				timer = 1.2
		S.RECOVER, S.DAZED:
			want = home - global_position
			velocity = velocity.lerp(want.normalized() * 220.0, minf(1.0, delta * 2.0))
			if timer <= 0.0 or want.length() < 30.0:
				state = S.IDLE
				cool = 1.5
	move_and_slide()
	if is_on_wall() or is_on_ceiling() or is_on_floor():
		if state == S.ACT:
			state = S.RECOVER
			timer = 1.0


func _begin_tell() -> void:
	_tell = 0.0
	_rang = false
	_locked = false
	_mark = Vector2.INF
	var cue := {"charger": "tell_charge", "hopper": "tell_hop", "flyer": "tell_swoop", "shooter": "tell_spit"}
	AudioManager.play(String(cue.get(arch, "tell_charge")), 1.0, -5.0)
	if arch == "hopper":   # where the leap will land: the same arc the jump below takes
		var air := 2.0 * 760.0 / WorldPhysics.GRAVITY_FALL
		_mark = global_position + Vector2(dir * 330.0 * air, HALF.y)


## The bright glint and its ring, a moment before the attack is let go: "now".
func _release_cue() -> void:
	if not _rang and timer <= RELEASE:
		_rang = true
		_glint = 0.3
		AudioManager.play("tell_now", 1.0 + randf_range(-0.05, 0.05), -6.0)


func _end_tell() -> void:
	_tell = 0.0
	_mark = Vector2.INF if arch != "hopper" else _mark


func _shoot() -> void:
	var orb := InkOrb.new()
	orb.position = position + Vector2(dir * 30.0, -10.0)
	orb.vel = _aim * 330.0
	orb.tint = eye_col
	get_parent().add_child(orb)
	_squash = Vector2(1.25, 0.8)
	AudioManager.play("shoot", 1.1, -4.0)


func _edge_ahead() -> bool:
	if not is_on_floor():
		return false
	var from := global_position + Vector2(dir * (HALF.x * size + 8.0), 0.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, HALF.y * size + 30.0), WorldPhysics.LAYER_WORLD)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func on_parried(from: Vector2) -> void:
	if state == S.DEAD:
		return
	_tell = 0.0
	_mark = Vector2.INF
	state = S.DAZED
	timer = 1.3
	velocity = Vector2(signf(global_position.x - from.x) * 320.0, -240.0 if not flies() else 0.0)


func take_hit(damage: float, from_pos: Vector2, _kind := "body", _source := "melee") -> bool:
	if state == S.DEAD:
		return false
	health.damage(damage * (2.0 if state == S.DAZED else 1.0))
	_flash = 0.14
	_squash = Vector2(1.25, 0.8)
	_push = signf(global_position.x - from_pos.x + 0.01) * 430.0 / size
	InkFX.splash(get_parent(), position, from_pos, 8, dark, 400.0)
	InkFX.hit_stop(get_tree())
	AudioManager.play("hit")
	if state == S.WINDUP and arch != "hopper":
		state = S.RECOVER
		timer = 0.4
		_tell = 0.0
		_mark = Vector2.INF
	return true


func _die() -> void:
	state = S.DEAD
	collision_layer = 0
	InkCoin.spill(get_parent(), position, 2 + int(float(spec["hp"]) * 0.5))
	InkFX.splash(get_parent(), position, position, 20, dark, 520.0)
	InkFX.scraps(get_parent(), position, 6)
	defeated.emit()
	var tw := create_tween()
	tw.tween_property(self, "_squash", Vector2(1.6, 0.2), 0.3)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(queue_free)


# ------------------------------------------------------------------ drawing
func _draw() -> void:
	var mod := Color(2, 2, 2) if _flash > 0.0 else Color.WHITE
	var c := col * mod
	var dk := dark * mod
	var lt := lite * mod
	var f := float(dir)
	if not flies():
		draw_set_transform(Vector2(0, HALF.y), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, 38.0 * _squash.x, Color(0, 0, 0, 0.3))
	var feet := Vector2(0, HALF.y) if not flies() else Vector2.ZERO
	var rot := PI if state == S.DAZED and not flies() else 0.0
	if state == S.WINDUP and arch == "charger":
		rot = -f * 0.16 * _tell   # weight thrown back before the rush
	draw_set_transform(feet - feet * _squash.y, rot, _squash)
	var walk := sin(_t * 9.0) if state == S.IDLE else sin(_t * 22.0) * 0.6
	var eye_r := 4.0 + (5.0 if state == S.WINDUP else 0.0)
	var eye := Vector2(14 * f, -12)
	if BODY.has(kind):   # stationery come to life (third art pass)
		eye = _draw_stationery(String(BODY[kind]), f, c, dk, lt)
		eye_r *= 0.55
	else:
		_draw_legacy_shape(f, walk, c, dk, lt, eye, eye_r)
	# the eye: a sunken socket with one burning point that flares during the tell
	draw_circle(eye, eye_r + 3.0, Color(OUTLINE, 0.9))
	draw_circle(eye, eye_r + 9.0 + (6.0 if state == S.WINDUP else 0.0), Color(eye_col, 0.16))
	draw_circle(eye, eye_r + 3.5, Color(eye_col, 0.35))
	draw_circle(eye, eye_r, eye_col)
	draw_circle(eye, eye_r * 0.45, Color(1, 1, 0.92, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_tell(f, eye)


func _draw_legacy_shape(f: float, walk: float, c: Color, dk: Color, lt: Color, eye: Vector2, eye_r: float) -> void:
	var mod := Color(2, 2, 2) if _flash > 0.0 else Color.WHITE
	match shape:
		"spiky":
			eye = _draw_bramble(f, walk, c, dk, lt)
			eye_r *= 0.7
		"flower":
			draw_line(Vector2(0, 28), Vector2(0, 0), dk, 6.0)
			for i in range(6):
				var a := _t * 0.6 + i * TAU / 6.0
				_ellipse(Vector2(cos(a), sin(a)) * 18.0 + Vector2(0, -12), Vector2(13, 9), c)
			draw_circle(Vector2(0, -12), 11.0, dk)
			eye = Vector2(0, -12)
		"winged":
			var flap := sin(_t * (16.0 if state == S.ACT else 8.0))
			for s: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(s * 6, -4), Vector2(s * 40, -18 - flap * 18.0), Vector2(s * 30, 8 + flap * 6.0)]), c)
				draw_line(Vector2(s * 6, -4), Vector2(s * 40, -18 - flap * 18.0), dk, 2.0)
			_ellipse(Vector2.ZERO, Vector2(12, 18), dk)
			_ellipse(Vector2(0, -4), Vector2(6, 9), lt)
			eye = Vector2(4 * f, -8)
		"comma":
			draw_circle(Vector2(0, -6), 22.0, c)
			draw_colored_polygon(PackedVector2Array([Vector2(-14, 6), Vector2(14, 6), Vector2(-10 * f, 30)]), c)
			draw_arc(Vector2(0, -6), 22.0, 0, TAU, 24, dk, 3.0)
			draw_line(Vector2(18 * f, -26), Vector2(40 * f, -40 + walk * 4.0), lt, 4.0)   # a spear
			_legs(2, walk, dk)
		"orb":
			var bob := sin(_t * 2.0) * 4.0
			draw_circle(Vector2(0, bob), 26.0, Color(c, 0.35))
			draw_circle(Vector2(0, bob), 20.0, c)
			draw_arc(Vector2(0, bob), 26.0, _t, _t + 4.5, 20, lt, 2.0)
			draw_circle(Vector2(0, bob), 10.0, Color.WHITE * mod)
			eye = Vector2(4 * f, bob)
			eye_r += 2.0
		"insect":
			match kind:   # each one built from what its region is made of
				"key_crab":
					eye = _draw_crab(f, c, dk, lt, "key")
				"draft_crab":
					eye = _draw_crab(f, c, dk, lt, "paper")
				"tick_beetle":
					eye = _draw_clock_beetle(f, c, dk, lt)
				"footnote_mite":
					eye = _draw_mite(f, c, dk, lt)
				_:
					eye = _draw_spider(f, walk, c, dk, lt)
			eye_r *= 0.55
		"needle":
			_legs(2, walk, dk)
			draw_colored_polygon(PackedVector2Array([Vector2(-26 * f, -6), Vector2(-26 * f, 10), Vector2(40 * f, 2)]), c)
			draw_circle(Vector2(-18 * f, 2), 9.0, dk)
			draw_line(Vector2(-26 * f, 2), Vector2(-46 * f, 12 + walk * 6.0), lt, 2.0)   # trailing thread
			eye = Vector2(6 * f, 0)
		"wheel":
			var spin := _t * (8.0 if state == S.ACT else 2.5) * f
			draw_circle(Vector2(0, -2), 28.0, dk)
			for i in range(10):
				var a := spin + i * TAU / 10.0
				draw_line(Vector2(cos(a), sin(a)) * 22.0 + Vector2(0, -2), Vector2(cos(a), sin(a)) * 31.0 + Vector2(0, -2), c, 6.0)
			draw_circle(Vector2(0, -2), 20.0, c)
			draw_arc(Vector2(0, -2), 14.0, spin, spin + 5.0, 16, lt, 3.0)
			eye = Vector2(0, -2)
		"flame":
			var fl := sin(_t * 12.0) * 3.0
			draw_colored_polygon(PackedVector2Array([Vector2(-18, 10), Vector2(18, 10), Vector2(8 + fl, -14), Vector2(fl, -38), Vector2(-8 + fl, -14)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(-9, 10), Vector2(9, 10), Vector2(fl * 0.5, -18)]), lt)
			draw_circle(Vector2(0, 12), 10.0, dk)
			eye = Vector2(4 * f, -2)
		"page":
			var bend := sin(_t * 5.0) * 6.0
			draw_colored_polygon(PackedVector2Array([Vector2(-24, -22 + bend), Vector2(22, -26), Vector2(26, 22 - bend), Vector2(-22, 24)]), c)
			for k in range(4):
				draw_line(Vector2(-16, -12 + k * 9), Vector2(16, -14 + k * 9), dk, 2.0)
			draw_line(Vector2(-24, -22 + bend), Vector2(-22, 24), lt, 2.0)
			if not flies():
				_legs(2, walk, dk)
		"shard":
			draw_colored_polygon(PackedVector2Array([Vector2(0, -36), Vector2(22, -4), Vector2(10, 28), Vector2(-14, 26), Vector2(-24, -6)]), c)
			draw_polyline(PackedVector2Array([Vector2(0, -36), Vector2(22, -4), Vector2(10, 28), Vector2(-14, 26), Vector2(-24, -6), Vector2(0, -36)]), lt, 2.0)
			draw_line(Vector2(-8, -20), Vector2(4, 10), Color(1, 1, 1, 0.6), 3.0)
		"block":
			_legs(4, walk, dk)
			draw_rect(Rect2(-28, -26, 56, 46), c)
			draw_rect(Rect2(-28, -26, 56, 8), lt)
			draw_rect(Rect2(-28, -26, 56, 46), dk, false, 3.0)
		"star":
			var sp := _t * (9.0 if state == S.ACT else 1.5)
			for i in range(6):
				var a := sp + i * TAU / 6.0
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * 30.0, c, 9.0)
				draw_circle(Vector2(cos(a), sin(a)) * 30.0, 5.0, lt)
			draw_circle(Vector2.ZERO, 12.0, dk)
			eye = Vector2.ZERO
		"wax":
			var melt := sin(_t * 2.0) * 3.0
			_ellipse(Vector2(0, 4), Vector2(30, 24 + melt), c)
			draw_circle(Vector2(-16, 22 + melt), 7.0, c)
			draw_circle(Vector2(12, 26), 5.0, c)
			_ellipse(Vector2(-6, -8), Vector2(12, 7), lt)
			draw_arc(Vector2(0, 6), 12.0, 0, TAU, 16, dk, 3.0)   # the pressed seal mark
		"serpent":
			for i in range(7):
				var x := -float(i) * 11.0 * f
				var y := sin(_t * 6.0 - i * 0.8) * 8.0
				draw_circle(Vector2(x, y), 13.0 - i * 1.2, c if i % 2 == 0 else dk)
			draw_circle(Vector2(6 * f, sin(_t * 6.0) * 8.0), 14.0, c)
			eye = Vector2(10 * f, sin(_t * 6.0) * 8.0 - 4.0)
		"kite":
			var sway := sin(_t * 3.0) * 0.2
			var pts := PackedVector2Array([Vector2(0, -34), Vector2(24, -4), Vector2(0, 30), Vector2(-24, -4)])
			for i in range(pts.size()):
				pts[i] = pts[i].rotated(sway)
			draw_colored_polygon(pts, c)
			draw_line(pts[0], pts[2], dk, 2.0)
			draw_line(pts[1], pts[3], dk, 2.0)
			draw_polyline(PackedVector2Array([pts[2], pts[2] + Vector2(8, 14), pts[2] + Vector2(-4, 28), pts[2] + Vector2(6, 42)]), lt, 2.0)
			eye = Vector2(4 * f, -6)
		"hound":
			_legs(4, walk * 1.4, dk)
			_ellipse(Vector2(-4 * f, 0), Vector2(30, 16), c)
			_ellipse(Vector2(24 * f, -12), Vector2(14, 11), c)
			draw_colored_polygon(PackedVector2Array([Vector2(20 * f, -22), Vector2(28 * f, -22), Vector2(22 * f, -36)]), dk)
			draw_line(Vector2(-32 * f, -4), Vector2(-46 * f, -18 + walk * 6.0), dk, 4.0)
			eye = Vector2(28 * f, -14)
		"puppet":
			for s: float in [-1.0, 1.0]:   # strings from above
				draw_line(Vector2(s * 12, -26), Vector2(s * 16, -80), Color(lt, 0.5), 1.0)
			draw_circle(Vector2(0, -20), 12.0, c)
			draw_line(Vector2(0, -8), Vector2(0, 12), dk, 5.0)
			draw_line(Vector2(0, -2), Vector2(18 * f, -10 + walk * 8.0), dk, 4.0)
			draw_line(Vector2(0, -2), Vector2(-16 * f, 4 - walk * 6.0), dk, 4.0)
			draw_line(Vector2(0, 12), Vector2(10, 28 + walk * 2.0), dk, 4.0)
			draw_line(Vector2(0, 12), Vector2(-10, 28 - walk * 2.0), dk, 4.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-14, -4), Vector2(14, -4), Vector2(10, 14), Vector2(-10, 14)]), c)
			eye = Vector2(4 * f, -22)
		"scribble":
			var pts := PackedVector2Array()
			for i in range(16):
				var a := i * 1.7 + _t * 3.0
				pts.append(Vector2(cos(a) * (24.0 + sin(i * 3.1 + _t * 9.0) * 6.0), sin(a * 1.3) * 22.0))
			draw_polyline(pts, c, 4.0, true)
			draw_polyline(pts, Color(lt, 0.4), 1.5, true)
		_:   # blob
			var wob := sin(_t * 3.0) * 2.0
			_ellipse(Vector2(0, 4), Vector2(30 + wob, 24 - wob), c)
			_ellipse(Vector2(-8, -6), Vector2(12, 7), lt)
			_ellipse(Vector2(0, 22), Vector2(26, 6), dk)


func _ellipse(c: Vector2, r: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(18):
		var a := i * TAU / 18.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, color)


func _legs(n: int, walk: float, color: Color) -> void:
	for i in range(n):
		var lx := -22.0 + i * (44.0 / maxf(1.0, n - 1.0))
		var ph := walk * (1.0 if i % 2 == 0 else -1.0)
		draw_line(Vector2(lx, 16), Vector2(lx + ph * 6.0, 28), color, 3.0, true)


# ---------------------------------------------------------- detailed bodies (second art pass)
const OUTLINE := Color(0.05, 0.035, 0.07)


## An ellipse with an ink rim, a shadowed underside, a lit top and a small glint: reads as a round
## hard body under a light from the upper left, not a flat disc.
func _shell(c: Vector2, r: Vector2, base: Color, shade: Color, lit: Color, rot := 0.0) -> void:
	_ellipse_rot(c, r + Vector2(3.5, 3.5), OUTLINE, rot)
	_ellipse_rot(c, r, shade, rot)
	_ellipse_rot(c + Vector2(-r.x * 0.06, -r.y * 0.12).rotated(rot), r * Vector2(0.94, 0.8), base, rot)
	_ellipse_rot(c + Vector2(-r.x * 0.3, -r.y * 0.42).rotated(rot), r * Vector2(0.42, 0.24), Color(lit, 0.75), rot)
	draw_circle(c + Vector2(-r.x * 0.42, -r.y * 0.5).rotated(rot), maxf(1.5, r.y * 0.1), Color(1, 1, 1, 0.55))


func _ellipse_rot(c: Vector2, r: Vector2, color: Color, rot: float) -> void:
	var pts := PackedVector2Array()
	for i in range(24):
		var a := i * TAU / 24.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(rot))
	draw_colored_polygon(pts, color)


## A jointed leg from [param hip] to [param foot], its knee lifted [param lift] above the middle:
## an ink line under a coloured line, a darker shin and a small claw at the foot.
func _joint_leg(hip: Vector2, foot: Vector2, lift: float, upper: Color, lower: Color, w: float) -> void:
	# three segments: up and out to the knee, down to the ankle, a short hooked foot
	var reach := foot - hip
	var knee := hip + Vector2(reach.x * 0.38, -lift)
	var ankle := foot + Vector2(-reach.x * 0.08, -9.0)
	for seg in [[hip, knee, w, upper], [knee, ankle, w * 0.8, lower], [ankle, foot, w * 0.55, lower]]:
		draw_line(seg[0], seg[1], OUTLINE, float(seg[2]) + 3.0, true)
	for seg in [[hip, knee, w, upper], [knee, ankle, w * 0.8, lower], [ankle, foot, w * 0.55, lower]]:
		draw_line(seg[0], seg[1], seg[3], float(seg[2]), true)
	draw_circle(knee, w * 0.55, OUTLINE)
	draw_circle(knee, w * 0.3, upper.lightened(0.25))
	draw_circle(ankle, w * 0.4, OUTLINE)


## Thread spider of the Bindery (and its cousins): a stitched abdomen, a plated thorax, a head with a
## cluster of eyes and two fangs that open wide during the tell; eight jointed legs with a real gait
## (two alternating groups), far legs darker behind the body.
func _draw_spider(f: float, walk: float, c: Color, dk: Color, lt: Color) -> Vector2:
	var tell := state == S.WINDUP
	var lean := -0.18 * f if tell else 0.0
	var gait := _t * (10.0 if state == S.IDLE else 18.0)
	var ground := 28.0
	var hip_y := 0.0
	for side: int in [0, 1]:   # 0 = far legs (behind), 1 = near legs (in front)
		var far := side == 0
		for i in range(4):
			var hx := (-6.0 + i * 7.0) * f
			var spread := (-1.6 + i * 1.07)   # back legs reach back, front legs reach forward
			var ph := gait + i * PI * 0.5 + (PI if far else 0.0)
			var step := sin(ph) * 7.0 if state != S.DAZED else 0.0
			var lift := maxf(0.0, cos(ph)) * 6.0
			var fx := hx + (spread * 24.0 + step) * f + (4.0 if far else 0.0) * f
			var foot := Vector2(fx, ground - lift)
			if tell and i == 3:
				foot = Vector2(hx + 30.0 * f, -22.0)   # the front pair rears up: the warning
			var hip := Vector2(hx * 0.6, hip_y - 4.0)
			var col_u := dk.darkened(0.35) if far else dk
			var col_l := Color(0.55, 0.56, 0.62) if not far else Color(0.35, 0.36, 0.42)   # steel needles
			_joint_leg(hip, foot, 20.0 - i * 1.5, col_u, col_l, 2.6 if far else 3.4)
		if far:
			# abdomen, thorax, head
			# abdomen: a spool wound tight with red thread, a loose end trailing behind
			var ab := Vector2(-22.0 * f, -6.0)
			_shell(ab, Vector2(24, 19), c, dk, lt, lean)
			for k in range(7):   # the wound thread
				var yy := -15.0 + k * 4.6
				var half := sqrt(maxf(0.0, 1.0 - pow(yy / 19.0, 2.0))) * 22.0
				draw_line(ab + Vector2(-half, yy), ab + Vector2(half, yy + 1.5), Color(dk.darkened(0.2), 0.75), 1.6, true)
			draw_polyline(PackedVector2Array([ab + Vector2(-22.0 * f, 4.0), ab + Vector2(-34.0 * f, 10.0 + sin(_t * 3.0) * 3.0), ab + Vector2(-44.0 * f, 6.0 + sin(_t * 3.0 + 1.0) * 5.0)]), lt, 1.6, true)
			for k in range(2):   # the stitched seam down its back
				var a := Vector2((-30.0 + k * 9.0) * f, -19.0)
				draw_line(a + Vector2(-3, -3), a + Vector2(3, 3), lt.lightened(0.3), 2.0, true)
				draw_line(a + Vector2(3, -3), a + Vector2(-3, 3), lt.lightened(0.3), 2.0, true)
			_shell(Vector2(2.0 * f, -6.0), Vector2(13, 10), dk.lightened(0.15), dk.darkened(0.3), lt, lean)
	var head := Vector2(18.0 * f, -10.0) + (Vector2(4.0 * f, -6.0) if tell else Vector2.ZERO)
	_shell(head, Vector2(11, 9), c, dk, lt, lean)
	# fangs: open wide in the tell, chewing slowly otherwise
	var open := 0.9 if tell else 0.25 + 0.15 * sin(_t * 5.0)
	for s: float in [-1.0, 1.0]:
		var root := head + Vector2(8.0 * f, 4.0 + s * 2.0)
		var tip := root + Vector2(10.0 * f, 6.0 * s * open + 6.0).rotated(-0.3 * s * open * f)
		draw_line(root, tip, OUTLINE, 5.0, true)
		draw_line(root, tip, lt, 2.5, true)
	# small eyes around the main one
	for k in range(3):
		draw_circle(head + Vector2((3.0 + k * 3.5) * f, -5.0 + absf(k - 1.0) * 2.0), 1.8, Color(eye_col, 0.8))
	return head + Vector2(5.0 * f, -1.0)


## Bramble crawler of the Garden: a low armoured body under rows of curved thorns that rise and
## splay during the tell, four jointed legs, and a long snout that sniffs the ground.
func _draw_bramble(f: float, walk: float, c: Color, dk: Color, lt: Color) -> Vector2:
	var tell := state == S.WINDUP
	var bristle := 1.35 if tell else 1.0 + 0.05 * sin(_t * 3.0)
	var gait := _t * (8.0 if state == S.IDLE else 16.0)
	for i in range(2):   # far legs
		var hx := (-14.0 + i * 24.0) * f
		var ph := gait + i * PI + PI
		_joint_leg(Vector2(hx + 4.0 * f, 6.0), Vector2(hx + (sin(ph) * 8.0 + 6.0) * f, 28.0 - maxf(0.0, cos(ph)) * 5.0), 12.0, dk.darkened(0.4), dk.darkened(0.55), 5.0)
	# back rows of thorns behind the body
	for row in range(2):
		var n := 7 - row
		for k in range(n):
			var a := PI + 0.25 + (PI - 0.5) * float(k) / float(n - 1)
			var base := Vector2(cos(a) * (26.0 - row * 6.0), sin(a) * (18.0 - row * 5.0) + 4.0)
			var dirv := Vector2(cos(a - 0.35 * f), sin(a - 0.35 * f))
			var length := (18.0 + 6.0 * sin(k * 2.3 + row)) * bristle
			var tip := base + dirv * length
			var side := dirv.orthogonal() * 4.5
			var pts := PackedVector2Array([base - side, tip, base + side])
			var outline := PackedVector2Array([base - side * 1.5, tip + dirv * 2.0, base + side * 1.5])
			draw_colored_polygon(outline, OUTLINE)
			draw_colored_polygon(pts, dk if row == 0 else c.darkened(0.15))
			draw_line(base.lerp(tip, 0.55), tip, Color(lt, 0.8), 1.5, true)
	_shell(Vector2(-2.0 * f, 6.0), Vector2(30, 19), c, dk, lt)
	# bark plates on the flank
	for k in range(3):
		draw_arc(Vector2((-14.0 + k * 11.0) * f, 10.0), 7.0, PI * 0.1, PI * 0.9, 8, Color(dk, 0.9), 2.0, true)
	# front row of thorns over the body
	for k in range(5):
		var a := PI + 0.6 + (PI - 1.2) * float(k) / 4.0
		var base := Vector2(cos(a) * 20.0 - 2.0 * f, sin(a) * 12.0 + 4.0)
		var dirv := Vector2(cos(a - 0.5 * f), sin(a - 0.5 * f))
		var tip := base + dirv * 14.0 * bristle
		var side := dirv.orthogonal() * 3.5
		draw_colored_polygon(PackedVector2Array([base - side * 1.5, tip + dirv * 2.0, base + side * 1.5]), OUTLINE)
		draw_colored_polygon(PackedVector2Array([base - side, tip, base + side]), lt.darkened(0.15))
	for i in range(2):   # near legs
		var hx := (-14.0 + i * 24.0) * f
		var ph := gait + i * PI
		_joint_leg(Vector2(hx, 10.0), Vector2(hx + (sin(ph) * 8.0 + 4.0) * f, 28.0 - maxf(0.0, cos(ph)) * 5.0), 12.0, dk, dk.darkened(0.25), 6.0)
	# head: low and heavy, snout to the ground while walking, raised with jaws open in the tell
	var sniff := sin(_t * 6.0) * 1.5
	var head := Vector2(30.0 * f, (0.0 if tell else 10.0) + sniff)
	_shell(head, Vector2(13, 10), c.darkened(0.1), dk, lt, (-0.3 if tell else 0.25) * f)
	var snout := head + Vector2(12.0 * f, 4.0)
	_shell(snout, Vector2(7, 5), c.darkened(0.2), dk, lt)
	draw_circle(snout + Vector2(5.0 * f, 0.0), 1.6, OUTLINE)
	if tell:   # jaws: two hooked mandibles open toward the hero
		for s: float in [-1.0, 1.0]:
			var r0 := snout + Vector2(2.0 * f, 3.0 * s)
			var r1 := r0 + Vector2(9.0 * f, 8.0 * s)
			draw_line(r0, r1, OUTLINE, 4.0, true)
			draw_line(r0, r1, lt, 2.0, true)
	return head + Vector2(4.0 * f, -4.0)



## Key crab (Seal Vaults) and draft crab (Palimpsest Sea): a wide carapace and two raised claws.
## The key crab's shell is a brass lock plate with a keyhole and its claws are key bits; the draft
## crab is folded wet paper, layered like a stack of drafts, with lines of old text on its back.
func _draw_crab(f: float, c: Color, dk: Color, lt: Color, motif: String) -> Vector2:
	var tell := state == S.WINDUP
	var gait := _t * (9.0 if state == S.IDLE else 16.0)
	for side: int in [0, 1]:
		var far := side == 0
		for i in range(3):
			var hx := (-12.0 + i * 12.0)
			var ph := gait + i * 2.1 + (PI if far else 0.0)
			var foot := Vector2(hx * 1.7 + sin(ph) * 5.0, 28.0 - maxf(0.0, cos(ph)) * 4.0)
			_joint_leg(Vector2(hx * 0.8, 4.0), foot, 12.0, dk.darkened(0.4 if far else 0.0), dk.darkened(0.55 if far else 0.15), 3.0 if far else 4.0)
	var body := Vector2(0, 0)
	if motif == "key":
		var plate := PackedVector2Array([Vector2(-32, 4), Vector2(-26, -14), Vector2(0, -20), Vector2(26, -14), Vector2(32, 4), Vector2(20, 14), Vector2(-20, 14)])
		var rim := PackedVector2Array()
		for p in plate:
			rim.append(p * 1.1)
		draw_colored_polygon(rim, OUTLINE)
		draw_colored_polygon(plate, dk)
		var top := PackedVector2Array()
		for p in plate:
			top.append(p * 0.9 + Vector2(0, -2))
		draw_colored_polygon(top, c)
		for r in [Vector2(-22, -6), Vector2(22, -6), Vector2(-14, 8), Vector2(14, 8)]:   # rivets
			draw_circle(r, 2.2, dk)
			draw_circle(r + Vector2(-0.6, -0.6), 1.0, lt)
		draw_circle(Vector2(0, -6), 5.0, OUTLINE)   # the keyhole
		draw_colored_polygon(PackedVector2Array([Vector2(-3, -4), Vector2(3, -4), Vector2(2, 6), Vector2(-2, 6)]), OUTLINE)
		draw_line(Vector2(-20, -12), Vector2(10, -17), Color(lt, 0.7), 2.0, true)
	else:
		for layer in range(3):   # three folded sheets, each a little smaller and lighter
			var k := 1.0 - layer * 0.18
			var off := Vector2(0, -layer * 4.0)
			var sheet := PackedVector2Array([Vector2(-30, 6) * k + off, Vector2(-22, -12) * k + off, Vector2(0, -17) * k + off, Vector2(22, -12) * k + off, Vector2(30, 6) * k + off])
			var rim := PackedVector2Array()
			for p in sheet:
				rim.append(p + (p - off).normalized() * 2.5)
			draw_colored_polygon(rim, OUTLINE)
			draw_colored_polygon(sheet, c.lerp(lt, layer * 0.3))
		for k in range(3):   # lines of old text, running
			draw_line(Vector2(-14, -12 + k * 5), Vector2(12, -13 + k * 5), Color(dk, 0.7), 1.5, true)
	# claws: raised and open in the tell
	for s: float in [-1.0, 1.0]:
		var front := s == f
		var shoulder := Vector2(s * 26.0, -4.0)
		var hand := shoulder + Vector2(s * 14.0, -18.0 if tell else -6.0)
		var open := 0.8 if tell else 0.25 + 0.1 * sin(_t * 4.0 + s)
		draw_line(shoulder, hand, OUTLINE, 7.0, true)
		draw_line(shoulder, hand, dk if not front else c.darkened(0.15), 4.5, true)
		var up := Vector2(s * 12.0, -6.0).rotated(-open * s)
		var low := Vector2(s * 12.0, 4.0).rotated(open * 0.5 * s)
		if motif == "key":   # a key bit for a pincer: shaft and teeth
			draw_line(hand, hand + up, OUTLINE, 6.0, true)
			draw_line(hand, hand + up, lt, 3.0, true)
			draw_line(hand + up * 0.6, hand + up * 0.6 + Vector2(0, 4), lt, 2.5, true)
			draw_line(hand + up * 0.9, hand + up * 0.9 + Vector2(0, 4), lt, 2.5, true)
		else:
			draw_colored_polygon(PackedVector2Array([hand, hand + up, hand + up * 0.5 + Vector2(0, 3)]), c.lightened(0.15))
		draw_line(hand, hand + low, OUTLINE, 5.0, true)
		draw_line(hand, hand + low, c.darkened(0.1), 3.0, true)
	# eyes on short stalks
	for s: float in [-0.4, 0.4]:
		var stalk := Vector2(s * 14.0 + 6.0 * f, -16.0)
		draw_line(stalk, stalk + Vector2(0, -8), OUTLINE, 3.0, true)
		draw_circle(stalk + Vector2(0, -9), 3.2, OUTLINE)
	return body + Vector2(6.0 * f + 5.6 * f, -25.0)


## Tick beetle (Clockwork Calendar): its shell is a brass clock face whose hands sweep while it
## walks and jump to midnight in the tell; its legs are little gear-jointed rods.
func _draw_clock_beetle(f: float, c: Color, dk: Color, lt: Color) -> Vector2:
	var tell := state == S.WINDUP
	var gait := _t * (10.0 if state == S.IDLE else 18.0)
	for side: int in [0, 1]:
		var far := side == 0
		for i in range(3):
			var hx := -14.0 + i * 13.0
			var ph := gait + i * 2.1 + (PI if far else 0.0)
			var foot := Vector2(hx * 1.4 + sin(ph) * 6.0 * f, 28.0 - maxf(0.0, cos(ph)) * 5.0)
			_joint_leg(Vector2(hx, 6.0), foot, 10.0, dk.darkened(0.4 if far else 0.0), dk.darkened(0.5 if far else 0.2), 3.0)
			if not far:
				draw_circle(Vector2(hx, 6.0), 3.5, OUTLINE)
				draw_circle(Vector2(hx, 6.0), 2.2, lt)
	var face := Vector2(-4.0 * f, -4.0)
	_shell(face, Vector2(26, 20), c, dk, lt)
	draw_arc(face, 15.0, 0.0, TAU, 28, Color(dk, 0.9), 2.0, true)
	for h in range(12):   # hour ticks
		var a := h * TAU / 12.0
		draw_line(face + Vector2(cos(a) * 12.0, sin(a) * 10.0), face + Vector2(cos(a) * 15.0, sin(a) * 12.5), dk, 1.5, true)
	var hand_a := -PI * 0.5 if tell else _t * 2.0
	draw_line(face, face + Vector2(cos(hand_a) * 11.0, sin(hand_a) * 9.0), OUTLINE, 2.5, true)
	draw_line(face, face + Vector2(cos(hand_a * 0.083 - 1.2) * 7.0, sin(hand_a * 0.083 - 1.2) * 6.0), OUTLINE, 3.0, true)
	draw_circle(face, 2.2, lt)
	var head := Vector2(24.0 * f, -2.0)
	_shell(head, Vector2(9, 8), dk.lightened(0.1), dk.darkened(0.3), lt)
	for s: float in [-1.0, 1.0]:   # antennae like a clock's winding keys
		var tip := head + Vector2(10.0 * f, -14.0 + s * 3.0 + sin(_t * 8.0 + s) * 2.0)
		draw_line(head + Vector2(4.0 * f, -4.0), tip, OUTLINE, 2.0, true)
		draw_circle(tip, 2.5, lt)
	return head + Vector2(4.0 * f, -2.0)


## Footnote mite (Footnote Caverns): a tiny round reader marked with an asterisk, carrying the
## little number of its footnote on its back; quick ink-stroke legs.
func _draw_mite(f: float, c: Color, dk: Color, lt: Color) -> Vector2:
	var tell := state == S.WINDUP
	var gait := _t * (14.0 if state == S.IDLE else 24.0)
	for i in range(4):
		var hx := -12.0 + i * 8.0
		var ph := gait + i * 1.6
		draw_line(Vector2(hx, 10.0), Vector2(hx + sin(ph) * 6.0 - 3.0, 28.0 - maxf(0.0, cos(ph)) * 4.0), OUTLINE, 3.5, true)
		draw_line(Vector2(hx, 10.0), Vector2(hx + sin(ph) * 6.0 - 3.0, 28.0 - maxf(0.0, cos(ph)) * 4.0), dk, 2.0, true)
	var crouch := 4.0 if tell else 0.0
	var body := Vector2(-2.0 * f, 4.0 + crouch)
	_shell(body, Vector2(20, 16), c, dk, lt)
	for k in range(3):   # the asterisk
		var a := k * PI / 3.0 + (_t * 3.0 if tell else 0.0)
		draw_line(body + Vector2(cos(a), sin(a)) * 8.0, body - Vector2(cos(a), sin(a)) * 8.0, dk, 3.0, true)
	draw_circle(body, 2.0, lt)
	var head := body + Vector2(16.0 * f, -6.0)
	_shell(head, Vector2(8, 7), dk.lightened(0.15), dk.darkened(0.3), lt)
	return head + Vector2(3.0 * f, -1.0)


# ------------------------------------------------------------ stationery bodies (third art pass)
# The owner's direction: every enemy (and boss) is stationery come to life, a writing tool or a
# desk object from the Writer's world. Each kind keeps its behaviour (arch) and region colours and
# takes one of these bodies. They walk on little bent-wire legs, like paper clips.

const BODY := {
	"thorn_crawler": "pencil", "bloom_spitter": "inkpot", "seed_moth": "plane",
	"comma_guard": "ruler", "sky_eye": "pushpin", "vane_bird": "plane",
	"stitch_spider": "scissors", "needle_darter": "pen", "spool_roller": "tape",
	"cinder_note": "envelope", "ash_heap": "eraser", "char_page": "stapler",
	"reflection_twin": "compass", "prism_mote": "inkpot", "glass_hopper": "paperclip",
	"footnote_mite": "pushpin", "asterisk_spinner": "sharpener", "dagger_bat": "notebook",
	"wax_golem": "stamp", "key_crab": "stapler", "seal_drop": "inkpot",
	"kite_scribe": "plane", "gust_page": "envelope", "quill_hawk": "pen",
	"ink_eel": "pen", "draft_crab": "notebook", "bubble_reader": "inkpot",
	"date_wheel": "tape", "tick_beetle": "stamp", "pendulum_bob": "compass",
	"blank_one": "eraser", "tear_fly": "plane", "void_mouth": "stapler",
	"stray_stroke": "pencil", "wax_drip": "eraser", "blot_spitter": "inkpot",
	"index_hound": "ruler", "cross_ref": "paperclip", "dust_reader": "pushpin",
	"spill_leech": "sharpener", "rain_drop": "paperclip", "gutter_gull": "envelope",
	"knot_serpent": "pen", "reed_stalker": "pencil", "dot_spitter": "inkpot",
	"puppet_player": "scissors", "shadow_double": "compass", "curtain_bat": "notebook",
	"scribble": "pencil", "eraser_crumb": "eraser", "sketch_bird": "plane",
	"eraser_crawler": "eraser", "pencil_digger": "pencil", "eraser_dust": "eraser",
	"ruler_soldier": "ruler", "set_square": "ruler", "drafting_pen": "pen",
	"stapler_soldier": "stapler", "staple_cannon": "stapler", "pin_bomb": "pushpin",
	"spinning_sharpener": "sharpener", "sharp_pencil": "pencil", "flying_shaving": "tape",
	"paper_frog": "notebook", "folded_fox": "envelope", "paper_crane": "plane",
	"pin_soldier": "pushpin", "file_clip": "paperclip", "sticky_note": "notebook",
	"biting_envelope": "envelope", "rolling_parcel": "notebook", "flying_stamp": "stamp",
	"corrector_bottle": "inkpot", "correction_tape": "tape", "whiteout_flake": "plane",
	"blackout_marker": "pen", "biting_cap": "sharpener", "glow_firefly": "pushpin",
	"compass_walker": "compass", "telescope_guard": "pen", "thorn_star": "pushpin",
	"walking_scissors": "scissors", "tape_roll": "tape", "paper_clipping": "plane",
	"type_hammer": "stamp", "biting_key": "stapler", "ribbon_coil": "tape",
}
const STEEL := Color(0.72, 0.74, 0.8)
const STEEL_DK := Color(0.38, 0.4, 0.47)
const WOOD := Color(0.93, 0.76, 0.52)
const GRAPHITE := Color(0.18, 0.18, 0.22)


func _ink_poly(pts: PackedVector2Array, fill: Color, w := 3.5) -> void:
	var out := Geometry2D.offset_polygon(pts, w)
	if not out.is_empty():
		draw_colored_polygon(out[0], OUTLINE)
	# form lighting: lit from above, sinking into shadow and grime toward the underside
	var top := INF
	var bottom := -INF
	for q in pts:
		top = minf(top, q.y)
		bottom = maxf(bottom, q.y)
	var span := maxf(bottom - top, 1.0)
	var cols := PackedColorArray()
	var base := _grim(fill, 0.22) if fill.a > 0.99 else fill
	for q in pts:
		var t := (q.y - top) / span
		cols.append(base.lightened(0.1 * (1.0 - t)).lerp(Color(GRIME, base.a), 0.5 * t * t))
	draw_polygon(pts, cols)
	# hairline cracks and an ink stain, fixed per body part so they never crawl
	if span > 10.0 and pts.size() >= 3:
		var cx := Vector2.ZERO
		for q in pts:
			cx += q
		cx /= float(pts.size())
		var h := fposmod(sin(pts[0].x * 3.1 + pts[1].y * 7.7 + float(kind.length())) * 4375.85, 1.0)
		var a := pts[int(h * pts.size()) % pts.size()]
		var mid := a.lerp(cx, 0.45) + Vector2(4.0 * (h - 0.5), 3.0)
		draw_polyline(PackedVector2Array([a.lerp(cx, 0.08), mid, mid.lerp(cx, 0.4) + Vector2(-3.0, 2.0)]), Color(GRIME, 0.75 * base.a), 1.3, true)
		if h > 0.55:
			draw_circle(cx + Vector2((h - 0.75) * 14.0, span * 0.2), span * 0.12, Color(GRIME, 0.35 * base.a))


## Two or four little legs of bent wire under a body, stepping in turn.
func _wire_legs(xs: Array, f: float, top: float, fast: bool) -> void:
	var gait := _t * (18.0 if fast else 10.0)
	for i in range(xs.size()):
		var x := float(xs[i]) * f
		var ph := gait + i * PI
		var foot := Vector2(x + sin(ph) * 7.0 * f, 28.0 - maxf(0.0, cos(ph)) * 6.0)
		# jointed like an insect's: the knee rises above the body, the shin ends in a hooked claw
		var knee := Vector2(x + (x * 0.25 + 9.0 * f), top - 8.0 - maxf(0.0, cos(ph)) * 3.0)
		var claw := foot + Vector2(-4.0 * f, -5.0)
		var leg := PackedVector2Array([Vector2(x, top), knee, foot, claw])
		draw_polyline(leg, OUTLINE, 5.5, true)
		draw_polyline(PackedVector2Array([Vector2(x, top), knee, foot]), STEEL_DK.darkened(0.35), 2.4, true)
		draw_line(knee, knee.lerp(foot, 0.35), Color(STEEL, 0.5), 1.0, true)   # a glint on the shin


func _draw_stationery(body: String, f: float, c: Color, dk: Color, lt: Color) -> Vector2:
	var tell := state == S.WINDUP
	var act := state == S.ACT
	var bob := sin(_t * 9.0) * 1.5
	match body:
		"pencil":   # lying on its side, sharpened end first; charges point-first
			_wire_legs([-18, 12], f, 8.0, act)
			var y := -4.0 + bob
			var tilt := (-0.12 if tell else 0.0) * f
			draw_set_transform(Vector2(0, y), tilt, Vector2.ONE)
			_ink_poly(PackedVector2Array([Vector2(-30 * f, -9), Vector2(18 * f, -9), Vector2(18 * f, 9), Vector2(-30 * f, 9)]), c)
			draw_line(Vector2(-30 * f, -3), Vector2(18 * f, -3), lt, 3.0)   # the facets of the hexagon
			draw_line(Vector2(-30 * f, 4), Vector2(18 * f, 4), dk, 2.0)
			_ink_poly(PackedVector2Array([Vector2(18 * f, -9), Vector2(36 * f, -2), Vector2(36 * f, 2), Vector2(18 * f, 9)]), WOOD)
			_ink_poly(PackedVector2Array([Vector2(32 * f, -3.5), Vector2(42 * f, 0), Vector2(32 * f, 3.5)]), GRAPHITE, 2.0)
			_ink_poly(PackedVector2Array([Vector2(-40 * f, -9), Vector2(-30 * f, -9), Vector2(-30 * f, 9), Vector2(-40 * f, 9)]), STEEL)
			for k in range(3):
				draw_line(Vector2((-38 + k * 3) * f, -9), Vector2((-38 + k * 3) * f, 9), STEEL_DK, 1.5)
			_ink_poly(PackedVector2Array([Vector2(-50 * f, -8), Vector2(-40 * f, -9), Vector2(-40 * f, 9), Vector2(-50 * f, 8)]), Color(0.93, 0.55, 0.6))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return Vector2(8 * f, y - 1)
		"pen":   # a fountain pen; flies or darts nib-first, a bead of ink at the nib
			var y2 := (-4.0 + bob) if not flies() else sin(_t * 3.0) * 4.0
			var ang := (_aim.angle() if act and flies() else (PI if f < 0 else 0.0))
			draw_set_transform(Vector2(0, y2), ang, Vector2.ONE)
			_ink_poly(PackedVector2Array([Vector2(-40, -7), Vector2(12, -8), Vector2(16, 0), Vector2(12, 8), Vector2(-40, 7), Vector2(-44, 0)]), c)
			draw_line(Vector2(-38, -3), Vector2(10, -4), lt, 2.5)
			draw_line(Vector2(-30, -9), Vector2(-4, -9), Color(0.95, 0.78, 0.35), 3.0)   # gold clip
			draw_circle(Vector2(-4, -9), 2.5, Color(0.95, 0.78, 0.35))
			_ink_poly(PackedVector2Array([Vector2(14, -6), Vector2(36, 0), Vector2(14, 6)]), Color(0.95, 0.8, 0.4), 2.5)
			draw_line(Vector2(20, 0), Vector2(36, 0), OUTLINE, 1.2)   # the slit of the nib
			if tell:
				draw_circle(Vector2(38, 0), 4.0 + sin(_t * 30.0), dk)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if not flies():
				_wire_legs([-20, 4], f, y2 + 6.0, act)
			return Vector2(0, y2 - 2)
		"eraser":   # a worn block of eraser in a paper sleeve; crouches before it hops
			_wire_legs([-12, 12], f, 14.0, act)
			var sq := 4.0 if tell else 0.0
			var top := -14.0 + bob + sq
			_ink_poly(PackedVector2Array([Vector2(-26, 14), Vector2(-26, top + 4), Vector2(-20, top), Vector2(20, top), Vector2(26 * 1.0, top + 6), Vector2(26, 14)]), c)
			draw_line(Vector2(-22, top + 3), Vector2(18, top + 3), lt, 3.0)
			_ink_poly(PackedVector2Array([Vector2(-8, top - 1), Vector2(14, top - 1), Vector2(14, 15), Vector2(-8, 15)]), Color(0.92, 0.9, 0.84), 2.0)
			draw_line(Vector2(-4, top + 8), Vector2(10, top + 8), dk, 2.0)
			draw_line(Vector2(-4, top + 14), Vector2(6, top + 14), dk, 2.0)
			for k in range(3):   # crumbs at its feet
				draw_circle(Vector2(-30.0 + k * 9.0 + sin(_t * 2.0 + k) * 2.0, 26.0), 2.0, Color(c, 0.8))
			return Vector2(18 * f, top + 9)
		"ruler":   # a long wooden ruler stalking on four wire legs; swings its end before it charges
			_wire_legs([-26, -8, 10, 26], f, 6.0, act)
			var raise := -0.18 * f if tell else 0.0
			draw_set_transform(Vector2(0, -4 + bob), raise, Vector2.ONE)
			_ink_poly(PackedVector2Array([Vector2(-42, -8), Vector2(42, -8), Vector2(42, 8), Vector2(-42, 8)]), c)
			draw_line(Vector2(-40, -5), Vector2(40, -5), lt, 2.0)
			for k in range(17):
				var x := -38.0 + k * 4.75
				draw_line(Vector2(x, 8), Vector2(x, 8 - (6.0 if k % 4 == 0 else 3.0)), dk, 1.4)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return Vector2(34 * f, -8 + bob)
		"scissors":   # walks on its finger rings, blades for jaws that open wide in the tell
			var open := (0.6 if tell else 0.15 + 0.12 * sin(_t * 6.0))
			var pivot := Vector2(6 * f, -6 + bob)
			for s: float in [-1.0, 1.0]:
				var blade := PackedVector2Array([pivot, pivot + Vector2(42 * f, -4).rotated(-open * s * f), pivot + Vector2(40 * f, 4).rotated(-open * s * f)])
				_ink_poly(blade, STEEL if s > 0 else STEEL_DK, 2.5)
				var ring := pivot + Vector2(-20 * f, 14 * s * 0.8 + 6)
				draw_line(pivot, ring, OUTLINE, 7.0, true)
				draw_line(pivot, ring, c, 4.0, true)
				draw_arc(ring, 9.0, 0, TAU, 18, OUTLINE, 7.0, true)
				draw_arc(ring, 9.0, 0, TAU, 18, c, 4.0, true)
			draw_circle(pivot, 3.5, OUTLINE)
			draw_circle(pivot, 2.0, lt)
			return pivot + Vector2(4 * f, -4)
		"paperclip":   # a springy loop of wire that coils before it jumps
			var k2 := 0.8 if tell else 1.0
			var pts := PackedVector2Array([Vector2(-20, 10), Vector2(-20, -10 * k2), Vector2(18, -10 * k2), Vector2(18, 6), Vector2(-14, 6), Vector2(-14, -4 * k2), Vector2(12, -4 * k2), Vector2(12, 2)])
			for i in range(pts.size()):
				pts[i] = Vector2(pts[i].x * f, pts[i].y + bob + (0.0 if flies() else 14.0))
			draw_polyline(pts, OUTLINE, 7.0, true)
			draw_polyline(pts, c, 4.0, true)
			draw_polyline(pts, Color(lt, 0.6), 1.5, true)
			return pts[2] + Vector2(-4 * f, 4)
		"pushpin":   # a thumbtack: domed head, collar, steel point; the shooter flings pins
			var y3 := 6.0 + bob
			if not flies():
				_wire_legs([-10, 10], f, y3 + 6.0, act)
			draw_line(Vector2(0, y3), Vector2(0, y3 + 18), OUTLINE, 5.0, true)
			draw_line(Vector2(0, y3), Vector2(0, y3 + 18), STEEL, 2.5, true)
			_shell(Vector2(0, y3 - 14), Vector2(18, 13), c, dk, lt)
			_ink_poly(PackedVector2Array([Vector2(-12, y3 - 4), Vector2(12, y3 - 4), Vector2(8, y3 + 2), Vector2(-8, y3 + 2)]), c.darkened(0.25), 2.0)
			return Vector2(6 * f, y3 - 16)
		"stapler":   # the top jaw lifts in the tell and snaps down when it shoots
			_wire_legs([-20, 16], f, 14.0, act)
			var lift := 0.45 if tell else (0.05 if state != S.RECOVER else 0.25)
			_ink_poly(PackedVector2Array([Vector2(-34 * f, 14), Vector2(30 * f, 14), Vector2(34 * f, 8), Vector2(-34 * f, 8)]), dk)
			var hinge := Vector2(-30 * f, 4 + bob)
			var arm := PackedVector2Array([Vector2(0, -8), Vector2(62, -10), Vector2(66, -2), Vector2(60, 4), Vector2(0, 4)])
			for i in range(arm.size()):
				arm[i] = hinge + Vector2(arm[i].x * f, arm[i].y).rotated(-lift * f)
			_ink_poly(arm, c)
			draw_line(arm[0] + Vector2(4 * f, 0), arm[1] - Vector2(6 * f, -2), lt, 2.5)
			draw_circle(hinge, 4.0, OUTLINE)
			draw_circle(hinge, 2.4, STEEL)
			return hinge + Vector2(48 * f, -10).rotated(-lift * f)
		"inkpot":   # a squat glass bottle of ink with a cork; it rocks and spits
			var rock := (sin(_t * 30.0) * 0.08 if tell else sin(_t * 2.0) * 0.04)
			draw_set_transform(Vector2(0, 26), rock, Vector2.ONE)
			_ink_poly(PackedVector2Array([Vector2(-22, 0), Vector2(-24, -22), Vector2(-12, -32), Vector2(12, -32), Vector2(24, -22), Vector2(22, 0)]), Color(0.75, 0.85, 0.95, 0.55))
			draw_colored_polygon(PackedVector2Array([Vector2(-21, -2), Vector2(-22, -18), Vector2(22, -18), Vector2(21, -2)]), c)   # the ink inside
			_ink_poly(PackedVector2Array([Vector2(-8, -32), Vector2(-8, -42), Vector2(8, -42), Vector2(8, -32)]), WOOD.darkened(0.2), 2.5)
			draw_line(Vector2(-18, -26), Vector2(-20, -8), Color(1, 1, 1, 0.5), 3.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return Vector2(4 * f, 14)
		"sharpener":   # a little metal box with a blade; a curl of shaving turns at its mouth
			_wire_legs([-12, 12], f, 12.0, act)
			_ink_poly(PackedVector2Array([Vector2(-20, 14), Vector2(-20, -12 + bob), Vector2(20, -12 + bob), Vector2(20, 14)]), c)
			draw_line(Vector2(-16, -8 + bob), Vector2(16, -8 + bob), lt, 2.5)
			draw_circle(Vector2(12 * f, 0), 7.0, OUTLINE)
			draw_circle(Vector2(12 * f, 0), 4.5, dk)
			var spin := _t * (12.0 if act else 3.0)
			for k in range(6):
				var a := spin + k * 0.9
				draw_circle(Vector2(12 * f, 0) + Vector2(cos(a), sin(a)) * (10.0 + k * 2.0) * Vector2(f, 1), 2.5, WOOD)
			return Vector2(-6 * f, -2 + bob)
		"compass":   # a drawing compass: needle leg and pencil leg, stepping or swinging like a pendulum
			var top2 := Vector2(0, -26 + bob) if not flies() else Vector2(0, -20)
			var swing := sin(_t * (8.0 if act else 4.0)) * 0.35
			var spread := 0.7 if tell else 0.4
			var l1 := top2 + Vector2(0, 50).rotated(spread + swing)
			var l2 := top2 + Vector2(0, 50).rotated(-spread + swing)
			draw_line(top2, l1, OUTLINE, 7.0, true)
			draw_line(top2, l1, STEEL, 4.0, true)
			draw_line(top2, l2, OUTLINE, 7.0, true)
			draw_line(top2, l2, c, 4.0, true)
			draw_line(l2, l2 + (l2 - top2).normalized() * 6.0, GRAPHITE, 3.0, true)
			_shell(top2, Vector2(7, 7), c, dk, lt)
			draw_line(top2, top2 + Vector2(0, -10), OUTLINE, 4.0, true)
			return top2
		"tape":   # a roll of tape trundling on its edge, its loose end flapping behind
			var roll := Vector2(0, 2)
			var turn := _t * (9.0 if act else 3.0) * f
			draw_arc(roll, 24.0, 0, TAU, 32, OUTLINE, 12.0, true)
			draw_arc(roll, 24.0, 0, TAU, 32, c, 8.0, true)
			draw_arc(roll, 13.0, 0, TAU, 24, OUTLINE, 4.0, true)
			draw_arc(roll, 24.0, turn, turn + 1.2, 10, lt, 3.0, true)
			var end := roll + Vector2(-24 * f, 10)
			draw_polyline(PackedVector2Array([end, end + Vector2(-12 * f, 2 + sin(_t * 9.0) * 3.0), end + Vector2(-22 * f, 6 + sin(_t * 9.0 + 1.0) * 5.0)]), Color(c, 0.8), 3.0, true)
			return roll
		"envelope":   # flies with its flap beating like a wing; charges flap-first
			var beat := sin(_t * (14.0 if act else 7.0)) * 0.5
			_ink_poly(PackedVector2Array([Vector2(-26, -14), Vector2(26, -14), Vector2(26, 16), Vector2(-26, 16)]), c)
			draw_line(Vector2(-26, 16), Vector2(0, 0), dk, 2.0)
			draw_line(Vector2(26, 16), Vector2(0, 0), dk, 2.0)
			_ink_poly(PackedVector2Array([Vector2(-26, -14), Vector2(26, -14), Vector2(0, -14 + 18 * cos(beat * PI))]), lt, 2.5)
			draw_circle(Vector2(0, 2), 5.0, Color(0.75, 0.15, 0.15))   # the wax seal
			return Vector2(0, 2)
		"notebook":   # its covers are its wings; the pages riffle as it flies or walks
			var flap := sin(_t * (12.0 if act else 6.0))
			if not flies():
				_wire_legs([-10, 10], f, 10.0, act)
			for s: float in [-1.0, 1.0]:
				var tip := Vector2(s * 34, -6 - flap * 14.0)
				_ink_poly(PackedVector2Array([Vector2(0, -12), tip, tip + Vector2(0, 26), Vector2(0, 14)]), c)
				draw_line(Vector2(0, -6), tip + Vector2(-s * 4, 6), Color(0.95, 0.93, 0.86), 3.0)
			for k in range(5):   # the spiral binding
				draw_arc(Vector2(0, -10 + k * 6), 3.0, 0, TAU, 10, STEEL, 1.6, true)
			return Vector2(4 * f, -2)
		"stamp":   # a rubber stamp: wooden knob and handle on an inked base; it slams down to land
			_wire_legs([-14, 14], f, 16.0, act)
			var press := 6.0 if tell else 0.0
			_ink_poly(PackedVector2Array([Vector2(-24, 18), Vector2(-24, 8), Vector2(24, 8), Vector2(24, 18)]), c)
			draw_line(Vector2(-22, 18), Vector2(22, 18), dk, 3.0)
			_ink_poly(PackedVector2Array([Vector2(-6, 8), Vector2(-5, -12 + press), Vector2(5, -12 + press), Vector2(6, 8)]), WOOD)
			_shell(Vector2(0, -18 + press), Vector2(12, 9), WOOD.darkened(0.1), WOOD.darkened(0.4), Color(1, 0.95, 0.85))
			return Vector2(8 * f, 12)
		_:   # paper plane
			var dirv := (_aim if act else Vector2(f, sin(_t * 2.0) * 0.15)).normalized()
			draw_set_transform(Vector2.ZERO, dirv.angle(), Vector2.ONE)
			_ink_poly(PackedVector2Array([Vector2(32, 0), Vector2(-24, -18), Vector2(-14, 0)]), c, 2.5)
			_ink_poly(PackedVector2Array([Vector2(32, 0), Vector2(-14, 0), Vector2(-24, 14)]), lt, 2.5)
			draw_line(Vector2(32, 0), Vector2(-18, 4), dk, 1.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return Vector2(10, 0).rotated(dirv.angle())


# ------------------------------------------------------------------ attack tells
## Drawn over the body and the floor while the attack winds up. Each kind shows what it will do:
## a charge throws a row of arrows along the floor it will cross, a leap rings the spot where it
## will land, a swoop draws the line it will fly, a spit fills a glowing drop at the mouth.
func _draw_tell(f: float, eye: Vector2) -> void:
	var hot := Color(eye_col.r, eye_col.g, eye_col.b, 1.0)
	var pale := hot.lerp(Color(1, 0.97, 0.88), 0.55)
	if state == S.WINDUP:
		var k := _tell
		var pulse := 0.6 + 0.4 * sin(_t * 18.0)
		match arch:
			"charger":
				var y := HALF.y - 6.0
				for i in range(5):   # arrows run out along the floor ahead, nearest first
					var on := clampf(k * 5.5 - float(i), 0.0, 1.0)
					if on <= 0.0:
						continue
					var x := f * (HALF.x + 30.0 + i * 58.0)
					var a := on * (0.95 - i * 0.12) * pulse
					var tip := Vector2(x + f * 30.0, y - 14.0)
					var chev := PackedVector2Array([Vector2(x - f * 8.0, y - 36.0), Vector2(x + f * 8.0, y - 36.0), tip,
						Vector2(x + f * 8.0, y + 8.0), Vector2(x - f * 8.0, y + 8.0), Vector2(x + f * 12.0, y - 14.0)])
					draw_colored_polygon(chev, Color(hot, a * 0.55))
					draw_polyline(PackedVector2Array([chev[0], chev[1], tip, chev[3], chev[4], chev[5], chev[0]]), Color(OUTLINE, a), 7.0)
					draw_polyline(PackedVector2Array([chev[0], chev[1], tip, chev[3], chev[4]]), Color(pale, a), 3.5)
				for i in range(3):   # the back paw scrapes: grit kicked up behind
					var ph := fposmod(_t * 4.0 + i * 0.33, 1.0)
					var g := Vector2(-f * (HALF.x * 0.6 + ph * 46.0), HALF.y - 4.0 - sin(ph * PI) * 22.0)
					draw_circle(g, 4.0 * (1.0 - ph) + 1.5, Color(dark, 0.7 * (1.0 - ph)))
			"hopper":
				if _mark != Vector2.INF:
					var m := to_local(_mark)
					var rad := lerpf(150.0, 52.0, k)   # the ring tightens on the spot it will land
					draw_set_transform(m, 0.0, Vector2(1.0, 0.32))
					draw_circle(Vector2.ZERO, rad, Color(hot, 0.12 + 0.18 * k))
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
					_ring(m, Vector2(rad, rad * 0.32), Color(OUTLINE, 0.8), 10.0)
					_ring(m, Vector2(rad, rad * 0.32), Color(pale, 0.45 + 0.55 * k * pulse), 4.5)
					var bob := sin(_t * 9.0) * 5.0
					draw_colored_polygon(PackedVector2Array([m + Vector2(-18, -70 + bob), m + Vector2(18, -70 + bob), m + Vector2(0, -38 + bob)]), Color(OUTLINE, 0.85))
					draw_colored_polygon(PackedVector2Array([m + Vector2(-12, -66 + bob), m + Vector2(12, -66 + bob), m + Vector2(0, -44 + bob)]), Color(pale, 0.5 + 0.5 * k))
					for i in range(1, 6):   # the arc it will travel, in dots
						var t := float(i) / 6.0
						var pt := Vector2(lerpf(0.0, m.x, t), -sin(t * PI) * 150.0 + lerpf(0.0, m.y - HALF.y, t))
						var on := clampf(k * 6.0 - float(i), 0.0, 1.0)
						draw_circle(pt, 8.0, Color(OUTLINE, 0.6 * on))
						draw_circle(pt, 5.5, Color(pale, (0.3 + 0.6 * k) * on))
			"flyer":
				var dirv := (_aim if _locked else _to_p.normalized())
				var reach := minf(_to_p.length() + 120.0, SIGHT) * clampf(k * 1.6, 0.0, 1.0)
				var steps := int(reach / 34.0)
				for i in range(steps):   # a dashed line out to the hero; solid and bright once set
					var a0 := dirv * (40.0 + i * 34.0)
					var a1 := dirv * (40.0 + i * 34.0 + (34.0 if _locked else 18.0))
					draw_line(a0, a1, Color(OUTLINE, 0.7), 11.0)
					draw_line(a0, a1, Color(pale if _locked else hot, 0.5 + 0.5 * pulse), 5.0)
				for s: float in [-1.0, 1.0]:   # wings thrown wide
					draw_arc(Vector2.ZERO, 46.0 + 8.0 * k, -PI * 0.5 + s * 0.9, -PI * 0.5 + s * (0.9 + 0.9 * k), 8, Color(pale, 0.45 * k), 3.0)
			"shooter":
				var mouth := Vector2(f * 30.0, -10.0)
				var rr := 6.0 + 22.0 * k
				draw_circle(mouth, rr + 10.0, Color(hot, 0.14 * k))
				draw_circle(mouth, rr + 3.0, Color(OUTLINE, 0.8))
				draw_circle(mouth, rr, Color(hot, 0.9))
				draw_circle(mouth, rr * 0.45, Color(1, 1, 0.92, 0.9))
				for i in range(7):   # ink drawn in from the air around it
					var ph := fposmod(_t * 2.2 + i * 0.143, 1.0)
					var ang := i * TAU / 7.0 + _t
					var at := mouth + Vector2(cos(ang), sin(ang)) * (90.0 * (1.0 - ph) + rr)
					draw_line(at, at.lerp(mouth, 0.3), Color(pale, 0.8 * ph * k), 4.0)
				draw_line(mouth + _aim * (rr + 10.0), mouth + _aim * (rr + 10.0 + 120.0 * k), Color(OUTLINE, 0.5 * k), 9.0)
				draw_line(mouth + _aim * (rr + 10.0), mouth + _aim * (rr + 10.0 + 120.0 * k), Color(pale, 0.55 * k), 4.0)
	if _glint > 0.0:   # the instant it goes: a four-point glint and a ring flying out
		var g := 1.0 - _glint / 0.3
		var at := eye if arch != "shooter" else Vector2(f * 30.0, -10.0)
		var sz := 10.0 + 40.0 * sin(minf(g * 1.4, 1.0) * PI)
		var star := PackedVector2Array()
		for i in range(8):
			var ang := i * PI * 0.25
			star.append(at + Vector2(cos(ang), sin(ang)) * (sz if i % 2 == 0 else sz * 0.18))
		draw_colored_polygon(star, Color(1, 0.98, 0.9, 1.0 - g))
		_ring(at, Vector2.ONE * (20.0 + g * 70.0), Color(pale, 0.8 * (1.0 - g)), 4.0 * (1.0 - g) + 1.0)


func _ring(c: Vector2, r: Vector2, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in range(25):
		var a := i * TAU / 24.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_polyline(pts, color, width)
