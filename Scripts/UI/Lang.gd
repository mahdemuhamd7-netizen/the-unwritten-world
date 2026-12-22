class_name Lang
extends RefCounted
## Every word the game shows, in Arabic and English. The language is a setting ("language": "ar" or
## "en", default Arabic) switched from the settings page. Use Lang.t("key"); keys with %d take format
## arguments the usual way: Lang.t("need") % [have, price].
## Dialogue lines for characters live here too, as arrays under their speaker's key.

const TEXT := {
	"paused": ["متوقف", "Paused"],
	"continue": ["متابعة", "Continue"],
	"map": ["الخريطة", "Map"],
	"restart": ["العودة لآخر مدخل", "Back to last entrance"],
	"settings": ["الإعدادات", "Settings"],
	"main_menu": ["القائمة الرئيسية", "Main menu"],
	"button_size": ["حجم الأزرار", "Button size"],
	"button_opacity": ["وضوح الأزرار", "Button opacity"],
	"volume": ["الصوت", "Volume"],
	"vibration": ["الاهتزاز", "Vibration"],
	"touch_buttons": ["أزرار اللمس", "Touch buttons"],
	"edit_layout": ["تعديل مواضع الأزرار", "Move the buttons"],
	"reset_layout": ["إعادة المواضع الافتراضية", "Reset button positions"],
	"edit_done": ["إنهاء التعديل", "Done"],
	"edit_help": ["اسحب الأزرار إلى المكان الذي يريحك، ثم اضغط إنهاء", "Drag the buttons where they feel right, then press Done"],
	"back": ["رجوع", "Back"],
	"on": ["تشغيل", "On"],
	"off": ["إيقاف", "Off"],
	"language": ["اللغة: العربية", "Language: English"],
	"shop": ["تسوّق", "Shop"],
	"rest": ["استرح", "Rest"],
	"cartographer": ["رسّامة الخرائط", "The Cartographer"],
	"map_item": ["خريطة المنطقة: ترسم كل أماكنها\nالسعر: %d ورقة ذهبية", "Region map: draws every place in it\nPrice: %d golden pages"],
	"buy_map": ["اشترِ الخريطة", "Buy the map"],
	"have_map": ["الخريطة صارت عندك", "The map is yours"],
	"inventory": ["الحقيبة", "Satchel"],
	"inv_tools": ["الأدوات", "Tools"],
	"inv_relations": ["الأساليب", "Relations"],
	"inv_items": ["الأغراض", "Items"],
	"inv_general": ["المقتنيات", "Belongings"],
	"inv_upgrades": ["التطوير", "Upgrades"],
	"inv_upgrades_help": ["ارتاح هنا وطوّر سيفك وأدواتك بالأوراق الذهبية.", "Rest here and improve your sword and tools with golden pages."],
	"inv_upgrades_away": ["التطوير يصير عند منبر الراحة.", "Upgrades are made at a lectern."],
	"upg_sword": ["السيف، المستوى %d", "Sword, level %d"],
	"upg_sword_text": ["كل شحذ يزيد ضربتك ربعاً.", "Each sharpening adds a quarter to your blow."],
	"upg_tool_text": ["كل تطوير يزيد حمولتها واحدة.", "Each upgrade lets it carry one more."],
	"upg_max": ["الحد الأعلى", "At its best"],
	"inv_wheel_help": ["اختار أربع علاقات تكون بعجلة القراءة. الاتصال دائماً بيها.", "Choose four relations for the reading wheel. Continuity is always on it."],
	"inv_on": ["بالعجلة", "On wheel"],
	"inv_off": ["ضيفها", "Add"],
	"inv_items_none": ["بعدك ما لگيت أغراض. فتّش الزوايا الصعبة.", "Nothing found yet. Search the hard-to-reach corners."],
	"inv_coins_text": ["تلگاها بالجرار والمقالم والمكاتب القديمة اللي تكسرها، وتصرفها عند راسم الخرائط.", "Found in the old jars, pen cases and desks you break; spent at the cartographer."],
	"inv_maps": ["الخرائط: %d", "Maps: %d"],
	"inv_maps_none": ["بعدك ما اشتريت خريطة. راسم الخرائط ينتظر بكل منطقة.", "No maps yet. A cartographer waits in every region."],
	"inv_bosses": ["الزعماء المهزومين: %d", "Bosses defeated: %d"],
	"kind_desc_0": ["العلاقة الأساسية: تربط حافتين، تطلع من وحدة وتكمل من الثانية بنفس سرعتك.", "The basic relation: links two edges; you leave one and go on from the other at your speed."],
	"shop_map_title": ["خريطة %s", "Map of %s"],
	"map_desc": ["كل أماكن هذه المنطقة، حتى اللي ما مشيتها", "Every place in this region, even where you have not walked"],
	"map_unknown": ["ما عندك خريطة هذه المنطقة: يبين بس اللي مشيته", "No map of this region yet: only where you have walked shows"],
	"refill_title": ["تعبئة أدوات الحزام", "Restock the belt"],
	"refill_desc": ["ترجع كل أداة مليانة بدون ما ترجع للمقرأ", "Every tool full again, no lectern needed"],
	"refill_none": ["أدواتك مليانة", "Your tools are full"],
	"price": ["%d ورقة ذهبية", "%d golden pages"],
	"buy": ["اشترِ", "Buy"],
	"need": ["عندك %d. تحتاج %d", "You have %d. You need %d"],
	"have": ["عندك %d", "You have %d"],
	"no_map": ["ما عندك خريطة", "You have no map"],
	"continue_journey": ["أكمل الرحلة", "Continue the journey"],
	"new_journey": ["رحلة جديدة", "New journey"],
	"begin": ["ابدأ الرحلة", "Begin the journey"],
	"completion": ["اكتمال اللعبة: %d٪", "Game complete: %d%%"],
	"subtitle": ["باليموريا", "The world that was never finished"],
	"boss_calligrapher": ["الخطّاط الأعمى", "The Blind Calligrapher"],
	"parry": ["صدّ!", "Parry!"],
	"tools": ["الأدوات", "Tools"],
	"tools_help": ["اختار شنو تحمل بحزامك: كل أداة تحطها بالخانة ١ أو ٢", "Choose what goes on your belt: put each tool in slot 1 or 2"],
	"tools_none": ["بعدك ما لگيت أي أداة", "You have not found any tools yet"],
	"slot_1": ["١", "1"],
	"slot_2": ["٢", "2"],
	"tool_nib": ["عقب القلم الأخير", "The Last Pencil Stub"],
	"tool_bomb": ["جمرة العرش", "Throne Ember"],
	"tool_snare": ["خيط المسّاح", "Surveyor's Thread"],
	"map_title": ["الخريطة", "The Map"],
	"map_close": ["اضغط بأي مكان للإغلاق", "Tap anywhere to close"],
	"boss_reward": ["هُزم الخطّاط الأعمى. حصلت على السطر الأصلي الأول.", "The Blind Calligrapher has fallen. You gained the first original line."],
	"info_line": ["العلاقات المفتوحة: %s   ·   السطور الأصلية: %d", "Relations: %s   ·   Original lines: %d"],
	"kind_0": ["اتصال", "Continuity"],
	"kind_1": ["انعكاس", "Inversion"],
	"kind_2": ["دوران", "Recurrence"],
	"kind_3": ["ارتداد", "Rebound"],
	"kind_4": ["اندفاع", "Dash"],
	"kind_5": ["وثبة", "Spring"],
	"kind_6": ["ريشة", "Feather"],
	"kind_7": ["وقفة", "Pause"],
	"kind_8": ["تكرار", "Repetition"],
	"kind_9": ["كتابة حرة", "Free Writing"],
}

## What characters say. Each entry: [arabic, english].
const DIALOGUE := {
	"cartographer_greet": [
		["أوه... حبرٌ يمشي. ما شفت واحد مثلك من زمان.", "Oh... walking ink. I haven't seen one like you in ages."],
		["أرسم كل طريق ينمشي. لكل منطقة خريطتها، وثمنها أوراق ذهبية، ولا ورقة أقل.", "I draw every road that's walked. Each region has its own map, paid in golden pages, not one less."],
	],
	"cartographer_poor": [
		["جيبك خفيف. الناس خبّوا أوراقهم الذهبية بالجرار والمقالم والمكاتب القديمة. اكسرها.", "Your pockets are light. People hid their golden pages in old jars, pen cases and desks. Break them."],
	],
	"cartographer_thanks": [
		["خذها. كل خطوة تمشيها، أنا أرسمها.", "Take it. Every step you take, I'll draw."],
	],
	"cartographer_after": [
		["الحبر الضايع ينزل للأرشيف تحت المدينة. دير بالك من الصفحات الطايرة.", "Lost ink sinks to the Archive under the city. Mind the flying pages."],
	],
}


static func is_english() -> bool:
	return String(SettingsManager.get_value("language", "ar")) == "en"


static func t(key: String) -> String:
	var pair: Array = TEXT.get(key, [key, key])
	return String(pair[1] if is_english() else pair[0])


static func lines(key: String) -> PackedStringArray:
	var out := PackedStringArray()
	for pair: Array in DIALOGUE.get(key, []):
		out.append(String(pair[1] if is_english() else pair[0]))
	return out


## Each region's name, as its rooms and the world bible call it.
const REGIONS := {
	"city": ["مدينة الهوامش", "City of Margins"], "archive": ["الأرشيف", "The Archive"],
	"wind": ["صومعة الريح", "Wind Scriptorium"], "bindery": ["مخيط الكعوب", "Bindery of Threads"],
	"press": ["المطبعة", "The Press"], "garden": ["حديقة الهوامش المزهرة", "Blooming Margin Garden"],
	"footnote": ["كهوف الحواشي", "Footnote Caverns"], "ash": ["فهرس الرماد", "Ash Index"],
	"seal": ["خزائن الأختام", "Seal Vaults"], "tower": ["البرج المقلوب", "Inverted Tower"],
	"clock": ["التقويم المسنّن", "Clockwork Calendar"], "edge": ["حافة الورقة", "Edge of the Page"],
	"glass": ["محابر الزجاج", "Glass Inkwells"], "gutter": ["مجرى الحبر المسكوب", "Gutter of Spilled Ink"],
	"concordance": ["الفهرس المفقود", "The Lost Concordance"], "sea": ["بحر الطِّرس", "Palimpsest Sea"],
	"theatre": ["مسرح الحكايات", "Theatre of Stories"], "calligraphy": ["حديقة الخط", "Garden of Calligraphy"],
	"desk": ["مكتب الكاتب", "The Writer's Desk"], "draft": ["المسودة الأولى", "The First Draft"],
}


static func region(key: String) -> String:
	var pair: Array = REGIONS.get(key, [key, key.capitalize()])
	return String(pair[1] if is_english() else pair[0])


static func kind(k: int) -> String:
	return t("kind_%d" % k)


static func toggle() -> void:
	SettingsManager.set_value("language", "ar" if is_english() else "en")
