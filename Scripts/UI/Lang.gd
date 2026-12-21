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
	"map_item": ["خريطة العالم: ترسم كل مكان مشيته\nالسعر: %d حبر ذهبي", "World map: draws every place you have walked\nPrice: %d golden ink"],
	"buy_map": ["اشترِ الخريطة", "Buy the map"],
	"have_map": ["الخريطة صارت عندك", "The map is yours"],
	"shop_map_title": ["خريطة العالم", "World map"],
	"map_desc": ["ترسم كل مكان مشيته", "Draws every place you have walked"],
	"refill_title": ["تعبئة أدوات الحزام", "Restock the belt"],
	"refill_desc": ["ترجع كل أداة مليانة بدون ما ترجع للمقرأ", "Every tool full again, no lectern needed"],
	"refill_none": ["أدواتك مليانة", "Your tools are full"],
	"price": ["%d حبر ذهبي", "%d golden ink"],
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
}

## What characters say. Each entry: [arabic, english].
const DIALOGUE := {
	"cartographer_greet": [
		["أوه... حبرٌ يمشي. ما شفت واحد مثلك من زمان.", "Oh... walking ink. I haven't seen one like you in ages."],
		["أرسم كل طريق ينمشي. خريطتي بعشرين قطرة ذهب، ولا قطرة أقل.", "I draw every road that's walked. My map costs twenty drops of gold, not one less."],
	],
	"cartographer_poor": [
		["جيبك خفيف. العثّ يحمل ذهب، لو تگدر عليه.", "Your pockets are light. The moths carry gold, if you can catch them."],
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


static func kind(k: int) -> String:
	return t("kind_%d" % k)


static func toggle() -> void:
	SettingsManager.set_value("language", "ar" if is_english() else "en")
