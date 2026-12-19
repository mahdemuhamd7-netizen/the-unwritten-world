class_name ItemCatalog
extends RefCounted
## Every collectible in the world: its art, its name and what it does (Docs/ArtDirection/ITEMS_DESIGN.md).

const ITEMS := {
	"line": {"sprite": "original_line", "color": Color(1.0, 0.85, 0.45), "title": "سطرٌ أصلي",
		"text": "سطر نسيه الكاتب. السطور تحكي ما مُحي من العالم."},
	"heart_shard": {"sprite": "heart_shard", "color": Color(1.0, 0.95, 0.85), "title": "شظية قلب الرَّق",
		"text": "أربع شظايا تخيط قناعاً جديداً."},
	"ink_vessel": {"sprite": "ink_vessel", "color": Color(0.4, 0.95, 0.9), "title": "قارورة الحبر",
		"text": "حبرٌ إضافي: اكتب علاقة أكثر في غرف الاستكشاف والقتال."},
	"quill": {"sprite": "quill_margin", "color": Color(1.0, 0.88, 0.5), "title": "ريشة الهامش",
		"text": "ضربة قلمك صارت أقوى بالنصف."},
	"seal_recurrence": {"sprite": "seal_recurrence", "color": Color(1.0, 0.75, 0.25), "title": "ختم الدوران",
		"text": "تعلّمت الدوران: ما يخرج من جهة يعود من الجهة نفسها."},
	"seal_inversion": {"sprite": "seal_inversion", "color": Color(1.0, 0.35, 0.3), "title": "ختم الانعكاس",
		"text": "تعلّمت الانعكاس. الأختام الحمراء صارت تنفكّ لك."},
}


static func info(kind: String) -> Dictionary:
	return ITEMS.get(kind, ITEMS["line"])
