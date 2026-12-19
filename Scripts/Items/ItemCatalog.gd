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
	"tool_nib": {"sprite": "", "color": Color(0.8, 0.85, 1.0), "title": "سن القلم",
		"text": "أداة: ترميه بعيد فيصيب الأعداء ويحرّك المفاتيح البعيدة. ضعها بحزامك من قائمة الأدوات."},
	"tool_bomb": {"sprite": "", "color": Color(0.5, 0.5, 0.95), "title": "قنبلة الحبر",
		"text": "أداة: تنرمى بقوس وتنفجر حبر، تضرب كل اللي حواليها وتكسر الأرضيات الهشّة."},
	"tool_snare": {"sprite": "", "color": Color(0.95, 0.35, 0.35), "title": "شَرَك الخيط",
		"text": "أداة: خيط يلف أول عدو يصيبه ويكشفه لضربتك."},
	"seal_inversion": {"sprite": "seal_inversion", "color": Color(1.0, 0.35, 0.3), "title": "ختم الانعكاس",
		"text": "تعلّمت الانعكاس. الأختام الحمراء صارت تنفكّ لك."},
}


const ENGLISH := {
	"line": ["An Original Line", "A line the writer forgot. The lines tell what was erased from the world."],
	"heart_shard": ["Shard of the Vellum Heart", "Four shards stitch a new mask."],
	"ink_vessel": ["Ink Vessel", "More ink: write one more relation in rooms of exploring and fighting."],
	"quill": ["The Margin Quill", "Your pen strikes half again as hard."],
	"seal_recurrence": ["Seal of Recurrence", "You learned Recurrence: what leaves one side returns from the same side."],
	"tool_nib": ["Nib Dart", "Tool: thrown far, hits enemies and trips distant switches. Put it on your belt from the Tools menu."],
	"tool_bomb": ["Ink Bomb", "Tool: lobbed in an arc, bursts into ink, hits everything around and breaks brittle floors."],
	"tool_snare": ["Thread Snare", "Tool: a thread that binds the first enemy it meets and opens it to your blade."],
	"seal_inversion": ["Seal of Inversion", "You learned Inversion. The red seals open for you now."],
}


static func info(kind: String) -> Dictionary:
	var d: Dictionary = ITEMS.get(kind, ITEMS["line"]).duplicate()
	if Lang.is_english() and ENGLISH.has(kind):
		d["title"] = ENGLISH[kind][0]
		d["text"] = ENGLISH[kind][1]
	return d
