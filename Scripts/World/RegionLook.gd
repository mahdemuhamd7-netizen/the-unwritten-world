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
}
const WALL := {
	"city": Color.WHITE, "archive": Color(0.52, 0.78, 0.84), "press": Color(0.92, 0.66, 0.52),
	"garden": Color(0.62, 0.86, 0.6), "tower": Color(0.82, 0.86, 0.98), "bindery": Color(0.95, 0.55, 0.55),
	"ash": Color(0.72, 0.6, 0.55), "glass": Color(0.6, 0.9, 0.95), "footnote": Color(0.9, 0.78, 0.55),
	"seal": Color(0.9, 0.55, 0.45), "wind": Color(0.95, 0.95, 1.0), "sea": Color(0.55, 0.7, 0.95),
	"clock": Color(0.95, 0.8, 0.5), "edge": Color(1.0, 1.0, 1.0), "desk": Color(0.85, 0.7, 0.55),
	"concordance": Color(1.0, 0.88, 0.6), "gutter": Color(0.5, 0.55, 0.7), "calligraphy": Color(0.55, 0.9, 0.8),
	"theatre": Color(0.95, 0.6, 0.55), "draft": Color(0.92, 0.92, 0.9),
}
const MUSIC := {
	"city": "city_of_margins", "archive": "drowned_archive", "press": "lead_press",
	"garden": "blooming_garden", "tower": "inverted_tower", "bindery": "bindery", "ash": "ash_index",
	"glass": "glass_inkwells", "footnote": "footnote_caverns", "seal": "seal_vaults", "wind": "wind_scriptorium",
	"sea": "palimpsest_sea", "clock": "clockwork_calendar", "edge": "edge_of_page", "desk": "writers_desk",
	"concordance": "lost_concordance", "gutter": "gutter_of_ink", "calligraphy": "garden_calligraphy",
	"theatre": "theatre_stories", "draft": "first_draft",
}
