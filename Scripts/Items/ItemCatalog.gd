class_name ItemCatalog
extends RefCounted
## Every collectible in the world: its art, its name and what it does (Docs/ArtDirection/ITEMS_DESIGN.md).

const ITEMS := {
	"line": {"sprite": "vellum_line", "color": Color(1.0, 0.8, 0.45), "title": "سطرٌ أصلي",
		"text": "قصاصة رق بخط الكاتب، بعدها تضوي. السطور تحكي ما مُحي من العالم."},
	"heart_shard": {"sprite": "writer_tear", "color": Color(1.0, 0.75, 0.45), "title": "دمعة الكاتب",
		"text": "دمعة بكاها الكاتب على الورق ليلة الوقفة. كل أربع دموع تصير رأس حبر جديد."},
	"ink_vessel": {"sprite": "deputy_quill", "color": Color(0.95, 0.8, 0.5), "title": "ريشة نائب",
		"text": "ريشة كتب بيها نائب حكم المملكة، رأسها مكسور واسمه على إسوارتها. حبر أكثر: علاقة زيادة بغرف الاستكشاف والقتال."},
	"quill": {"sprite": "raven_quill", "color": Color(1.0, 0.88, 0.5), "title": "ريشة الهامش",
		"text": "ضربة قلمك صارت أقوى بالنصف."},
	"seal_recurrence": {"sprite": "wax_seal_recurrence", "color": Color(1.0, 0.75, 0.25), "title": "ختم الدوران",
		"text": "علاقة اختيارية: الدوران يرجّعك من نفس الجهة اللي طلعت منها، وسرعتك تبقى. صارت بعجلة القراءة."},
	"tool_nib": {"sprite": "", "color": Color(1.0, 0.8, 0.45), "title": "عقب القلم الأخير",
		"text": "أداة: آخر قلم كتب بيه الكاتب، رأسه بعده يضوي. ترميه بعيد فيصيب الأعداء ويحرّك المفاتيح البعيدة. ضعه بحزامك من قائمة الأدوات."},
	"tool_bomb": {"sprite": "", "color": Color(1.0, 0.5, 0.2), "title": "جمرة العرش",
		"text": "أداة: فحمة من مسند عرش المملكة المحروق. تنرمى بقوس وتنفجر جمر، تضرب كل اللي حواليها وتكسر الأرضيات الهشّة."},
	"tool_snare": {"sprite": "", "color": Color(0.95, 0.35, 0.35), "title": "خيط المسّاح",
		"text": "أداة: خيط المسّاح اللي قاس حدود المملكة، بثقل رصاص. يلف أول عدو يصيبه ويكشفه لضربتك."},
	"seal_inversion": {"sprite": "wax_seal_inversion", "color": Color(1.0, 0.35, 0.3), "title": "ختم الانعكاس",
		"text": "علاقة اختيارية: الانعكاس يقلب جاذبيتك، والمرساة ترجّعها. صارت بعجلة القراءة، استعملها بالطريقة اللي تعجبك."},
	"seal_rebound": {"sprite": "wax_seal_rebound", "color": Color(0.4, 1.0, 0.88), "title": "ختم الارتداد",
		"text": "علاقة اختيارية: تطلع من الدرزة الثانية أسرع، وجريك على طولها ينعكس. ارتد بين جدارين متقابلين واصعد المداخن."},
	"seal_dash": {"sprite": "wax_seal_dash", "color": Color(1.0, 0.6, 0.25), "title": "ختم الاندفاع",
		"text": "علاقة اختيارية: تطلع من الدرزة بضعف سرعتك، والهوا ما يوقفك. اعبر فجوات كبيرة بركضة وحدة."},
	"seal_spring": {"sprite": "wax_seal_spring", "color": Color(0.72, 1.0, 0.4), "title": "ختم الوثبة",
		"text": "علاقة اختيارية: الدرزة الثانية تقذفك لفوق مثل النابض. توصل لأعالي ما توصلها قفزتك."},
	"seal_feather": {"sprite": "wax_seal_feather", "color": Color(0.94, 0.94, 1.0), "title": "ختم الريشة",
		"text": "علاقة اختيارية: تطلع من الدرزة وتنزل ببطء مثل ريشة، وتتحكم بنزولك بين الشفرات."},
	"seal_pause": {"sprite": "wax_seal_pause", "color": Color(0.78, 0.56, 1.0), "title": "ختم الوقفة",
		"text": "علاقة اختيارية: تطلع من الدرزة وتوقف بالهوا لحظة، وتقفز منها لما تقرر."},
	"seal_echo": {"sprite": "wax_seal_echo", "color": Color(0.7, 0.66, 0.8), "title": "ختم التكرار",
		"text": "علاقة اختيارية من المطبعة: من تعبر الدرزة، نسخة من حبر تطلع من الدرزة الأولى وتعيد آخر ثلاث ثواني سويتها، ضربة بضربة. قاتل جنب نفسك، أو اترك نفسك تمسك مفتاح."},
	"seal_quill": {"sprite": "wax_seal_quill", "color": Color(1.0, 0.92, 0.66), "title": "ختم الكتابة الحرة",
		"text": "علاقة اختيارية من حافة الصفحة: من تطلع من الدرزة، القلم يكتب تحت رجلك حافة حبر قصيرة تشيلك كم ثانية وبعدين تنشف. اعبر فجوة ما انكتبت."},
}


const ENGLISH := {
	"seal_rebound": ["Seal of Rebound", "An optional relation: you leave the second seam faster, your run along it turned back. Bounce between facing walls and climb the chimneys."],
	"seal_dash": ["Seal of Dash", "An optional relation: you leave the seam at twice your speed, and the air barely slows you. Cross great gaps in one run."],
	"seal_spring": ["Seal of Spring", "An optional relation: the second seam throws you upward like a spring. Reach heights your jump never could."],
	"seal_feather": ["Seal of Feather", "An optional relation: you leave the seam and drift down like a feather, steering between the blades."],
	"seal_pause": ["Seal of Pause", "An optional relation: you leave the seam and hang still in the air for a moment, then jump when you choose."],
	"seal_echo": ["Seal of Repetition", "An optional relation from the Press: when you pass a seam, a copy in ink stands up at the first seam and does again your last three seconds, cut for cut. Fight beside yourself, or leave yourself holding a lever."],
	"seal_quill": ["Seal of Free Writing", "An optional relation from the Edge of the page: as you leave a seam, the pen writes a short ledge of ink under your feet that holds a few seconds, then dries. Cross a gap the page left unwritten."],
	"line": ["An Original Line", "A scrap of vellum in the Writer's hand, still glowing. The lines tell what was erased from the world."],
	"heart_shard": ["The Writer's Tear", "A tear the Writer wept onto the page the night the story stopped. Four tears make a new head of ink."],
	"ink_vessel": ["A Deputy's Quill", "The quill of a deputy who ruled the kingdom, its nib broken, a name on its gold band. More ink: one more relation in rooms of exploring and fighting."],
	"quill": ["The Margin Quill", "Your pen strikes half again as hard."],
	"seal_recurrence": ["Seal of Recurrence", "An optional relation: what leaves one side returns from the same side, speed kept. It is on your reading wheel now."],
	"tool_nib": ["The Last Pencil Stub", "Tool: the last pencil the Writer used, its lead still lit. Thrown far, it hits enemies and trips distant switches. Put it on your belt from the Tools menu."],
	"tool_bomb": ["Throne Ember", "Tool: a coal from the burnt armrest of the kingdom's throne. Lobbed in an arc, it bursts into embers, hits everything around and breaks brittle floors."],
	"tool_snare": ["Surveyor's Thread", "Tool: the thread that measured the kingdom's borders, weighted with lead. It binds the first enemy it meets and opens it to your blade."],
	"seal_inversion": ["Seal of Inversion", "An optional relation: Inversion turns your gravity over, an anchor turns it back. It is on your reading wheel now; use it however you like."],
}


static func info(kind: String) -> Dictionary:
	var d: Dictionary = ITEMS.get(kind, ITEMS["line"]).duplicate()
	if Lang.is_english() and ENGLISH.has(kind):
		d["title"] = ENGLISH[kind][0]
		d["text"] = ENGLISH[kind][1]
	return d
