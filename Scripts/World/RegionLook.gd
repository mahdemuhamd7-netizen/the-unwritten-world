class_name RegionLook
extends RefCounted
## Each region's painted layers (Assets/Art/Environment/<folder>), wall tint and music theme.

const ART := {
	"city": "CityOfMargins", "archive": "DrownedArchive", "press": "LeadPress",
	"garden": "BloomingGarden", "tower": "InvertedTower", "bindery": "Bindery", "ash": "AshIndex",
	"glass": "GlassInkwells", "footnote": "FootnoteCaverns", "seal": "SealVaults", "wind": "WindScriptorium",
	"sea": "PalimpsestSea", "clock": "ClockworkCalendar", "edge": "EdgeOfPage", "desk": "WritersDesk",
	"concordance": "LostConcordance", "gutter": "GutterOfInk", "calligraphy": "GardenCalligraphy",
	"theatre": "TheatreStories", "draft": "FirstDraft",
	"quarry": "EraserQuarries", "steppe": "RulerSteppe", "stapler": "StaplerFortress", "sharpener": "SharpenerMills", "folded": "FoldedLands", "pinboard": "PinboardAtlas", "postal": "PostalTubes", "glacier": "WhiteoutGlacier", "highlighter": "HighlighterCaves", "observatory": "CompassObservatory", "scissors": "ScissorsCanyon", "typewriter": "TypewriterHighlands",
}
const WALL := {
	"city": Color.WHITE, "archive": Color(0.52, 0.78, 0.84), "press": Color(0.92, 0.66, 0.52),
	"garden": Color(0.62, 0.86, 0.6), "tower": Color(0.82, 0.86, 0.98), "bindery": Color(0.95, 0.55, 0.55),
	"ash": Color(0.72, 0.6, 0.55), "glass": Color(0.6, 0.9, 0.95), "footnote": Color(0.9, 0.78, 0.55),
	"seal": Color(0.9, 0.55, 0.45), "wind": Color(0.95, 0.95, 1.0), "sea": Color(0.55, 0.7, 0.95),
	"clock": Color(0.95, 0.8, 0.5), "edge": Color(1.0, 1.0, 1.0), "desk": Color(0.85, 0.7, 0.55),
	"concordance": Color(1.0, 0.88, 0.6), "gutter": Color(0.5, 0.55, 0.7), "calligraphy": Color(0.55, 0.9, 0.8),
	"theatre": Color(0.95, 0.6, 0.55), "draft": Color(0.92, 0.92, 0.9),
	"quarry": Color(0.95, 0.7, 0.78), "steppe": Color(0.95, 0.85, 0.6), "stapler": Color(0.78, 0.82, 0.9), "sharpener": Color(0.95, 0.78, 0.55), "folded": Color(0.95, 0.92, 0.85), "pinboard": Color(0.92, 0.78, 0.6), "postal": Color(0.65, 0.9, 0.72), "glacier": Color(0.92, 0.95, 1), "highlighter": Color(0.6, 0.75, 0.65), "observatory": Color(0.7, 0.75, 0.95), "scissors": Color(0.95, 0.75, 0.7), "typewriter": Color(0.78, 0.75, 0.7),
}
## What grows on each region's walkable tops: [kind, dark, light]. Kinds: grass (ink grass), reeds,
## crystals (glass and ice shards), paper (curled leaves of paper).
const FOLIAGE := {
	"city": ["grass", "#1a1430", "#8a78c8"], "archive": ["reeds", "#0c2a2e", "#6fb8b0"], "press": ["grass", "#2a140c", "#d08a52"],
	"garden": ["grass", "#12301c", "#9ae08a"], "tower": ["crystals", "#5a6a8a", "#eef4ff"], "bindery": ["reeds", "#3a0c10", "#e0707a"],
	"ash": ["grass", "#1c100c", "#b0603a"], "glass": ["crystals", "#1a5a6a", "#c8fbff"], "footnote": ["reeds", "#2a200c", "#d8b868"],
	"seal": ["grass", "#2a0c0c", "#d89060"], "wind": ["paper", "#6a7d96", "#ffffff"], "sea": ["reeds", "#0e2640", "#8fc8f0"],
	"clock": ["grass", "#2a1e0a", "#e8c070"], "edge": ["paper", "#a8a8a6", "#ffffff"], "desk": ["paper", "#3a2414", "#f0d8a8"],
	"concordance": ["grass", "#2e240a", "#f0d880"], "gutter": ["reeds", "#06080e", "#6a7aaa"], "calligraphy": ["reeds", "#0e2a22", "#9affd6"],
	"theatre": ["paper", "#3a0e14", "#ffd08a"], "draft": ["paper", "#8a8a88", "#ffffff"],
	"quarry": ["grass", "#3a1a24", "#f0a0b8"], "steppe": ["grass", "#2e2810", "#e8d080"], "stapler": ["grass", "#1a1c24", "#a8b0c0"], "sharpener": ["paper", "#3a200c", "#e8b070"], "folded": ["paper", "#5a6a7a", "#fff4e0"], "pinboard": ["grass", "#2a1a0c", "#d8a868"], "postal": ["paper", "#0e2a18", "#e8f0d0"], "glacier": ["crystals", "#7a8a9e", "#ffffff"], "highlighter": ["crystals", "#0a0a14", "#b8ff3a"], "observatory": ["crystals", "#141830", "#ffe08a"], "scissors": ["paper", "#3a1010", "#f0d0c0"], "typewriter": ["paper", "#1a1a1c", "#e8e0c8"],
}
const MUSIC := {
	"city": "city_of_margins", "archive": "drowned_archive", "press": "lead_press",
	"garden": "blooming_garden", "tower": "inverted_tower", "bindery": "bindery", "ash": "ash_index",
	"glass": "glass_inkwells", "footnote": "footnote_caverns", "seal": "seal_vaults", "wind": "wind_scriptorium",
	"sea": "palimpsest_sea", "clock": "clockwork_calendar", "edge": "edge_of_page", "desk": "writers_desk",
	"concordance": "lost_concordance", "gutter": "gutter_of_ink", "calligraphy": "garden_calligraphy",
	"theatre": "theatre_stories", "draft": "first_draft",
	"quarry": "eraser_quarries", "steppe": "ruler_steppe", "stapler": "stapler_fortress", "sharpener": "sharpener_mills", "folded": "folded_lands", "pinboard": "pinboard_atlas", "postal": "postal_tubes", "glacier": "whiteout_glacier", "highlighter": "highlighter_caves", "observatory": "compass_observatory", "scissors": "scissors_canyon", "typewriter": "typewriter_highlands",
}
