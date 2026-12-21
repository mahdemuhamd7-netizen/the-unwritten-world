class_name Landmarks
extends RefCounted
## The kingdom's great buildings, one for each region (Dec 21, the owner: castles, cities, towers
## and palaces, each with its story). Each stands far off behind its region's rooms
## (Assets/Art/Landmarks/<region>.png, tools/make_landmarks.py) and has a chronicle stone in the
## region's first room that tells its story when the hero stands by it.

const DATA := {
	"city": {"name": ["قلعة الحواف", "The Castle of Margins"],
		"story": ["أول ما كتب الكاتب كتب قلعة، وعلى حيطانها كتب أسماء اللي راح يسكنون المدينة. وقف بنص السطر، وظلّت الأبراج تنتظر الكلمة اللي تكمّلها.",
			"The first thing the Writer wrote was a castle, and on its walls the names of all who would live in the city. He stopped mid-line, and the towers still wait for the word that finishes them."]},
	"archive": {"name": ["قبة الحبر الغارق", "The Dome of Drowned Ink"],
		"story": ["تحت القبة خزنوا كل سطر انمحى، حتى لا يضيع. الحبر نزل عليهم من فوق، وصارت القبة بير، والرفوف بعدها تقرا بصوت واطي.",
			"Under the dome they kept every line that was erased, so none would be lost. The ink came down on them from above; the dome became a well, and the shelves still read aloud, very softly."]},
	"press": {"name": ["مسابك المطبعة الأم", "The Foundries of the Mother Press"],
		"story": ["هنا صبّوا كلام الكاتب رصاص، ألف نسخة بكل ضربة. يوم وقف الكاتب ظلّت المداخن تدخن، والحروف اللي ما انصفّت تعلّمت تزحف.",
			"Here the Writer's words were cast in lead, a thousand copies at a stroke. When the Writer stopped, the chimneys kept smoking, and the type that was never set learned to crawl."]},
	"garden": {"name": ["بيت الزجاج للهوامش", "The Glasshouse of Margins"],
		"story": ["الكاتب كان يرسم ورد بالهوامش من يتعب، فبنوا للورد بيت زجاج. البستانية ما قبلت ورد ما مكتوب بالأصل، فصارت تمحي اللي يطلع.",
			"The Writer drew flowers in the margins when he was tired, so they built the flowers a house of glass. The gardener would not keep a flower that was not in the text, and began erasing whatever grew."]},
	"tower": {"name": ["البرج المعلّق", "The Hanging Tower"],
		"story": ["الكاتب قلب الصفحة وهو يكتب البرج، فطلع البرج من السما للأرض. اللي سكنوه تعلّموا يمشون على السقوف، وكل شي يوكع عندهم يوكع لفوق.",
			"The Writer turned the page while writing this tower, so it grew from the sky down to the ground. Those who lived in it learned to walk on ceilings, and anything they drop falls up."]},
	"bindery": {"name": ["أبراج الإبر", "The Needle Spires"],
		"story": ["بهالأبراج خيّطوا كتب المملكة كلها بخيط أحمر. الخيّاطة ظلّت تخيّط حتى بعد ما خلصت الأوراق، وصارت تخيّط اللي يعبر.",
			"In these spires every book of the kingdom was sewn with red thread. The seamstress went on sewing after the pages ran out, and now she sews whoever passes."]},
	"ash": {"name": ["قصر الأسماء المحروق", "The Burnt Palace of Names"],
		"story": ["بالقصر كان فهرس بكل اسم انكتب. واحد من الوزراء حرق الأسماء اللي ما يحبها حتى ينساهم الكاتب، والنار بعدها ماشبعت.",
			"The palace held an index of every name ever written. A minister burned the names he did not like, so the Writer would forget them, and the fire has never had enough."]},
	"glass": {"name": ["قصر المحابر", "The Palace of Inkwells"],
		"story": ["كل محبرة بالقصر تشوف بيها انعكاس غير اللي واقف قدامها. يگولون الكاتب جرّب هنا شلون يكتب نفس السطر بطريقتين.",
			"Every inkwell in this palace shows a reflection other than the one standing before it. They say the Writer came here to try writing the same line two ways."]},
	"footnote": {"name": ["مدينة الحواشي", "The City of Footnotes"],
		"story": ["تحت النص عاشوا ناس صغار يشرحون كل كلمة. بنوا مدينتهم من الشروح، وكل جسر بيها يودّي لشرح ثاني.",
			"Beneath the text lived small folk who explained every word. They built their city out of notes, and every bridge in it leads to another note."]},
	"seal": {"name": ["حصن الأختام", "The Fortress of Seals"],
		"story": ["هنا قفلوا الرسائل اللي ما لازم تنقرا، كل وحدة بختم شمع. الحارس يعرف كل ختم، بس نسى شنو مكتوب جوّه.",
			"Here they locked away the letters that must not be read, each under a wax seal. The keeper knows every seal, but has forgotten what is written inside."]},
	"wind": {"name": ["طاحونة الصفحات", "The Mill of Pages"],
		"story": ["الطاحونة كانت تنشّف حبر الصفحات بالريح. يوم انگطع السطر ظلّت تدور، والريح تشيل الصفحات قبل لا تنشف.",
			"The mill dried the ink of the pages with the wind. When the line broke off it kept turning, and the wind takes the pages before they dry."]},
	"sea": {"name": ["منارة المسودات", "The Lighthouse of Drafts"],
		"story": ["البحر مكتوب فوق بعضه ألف مرة، والمنارة تدل على السطر الأول. اللي يضيع بالمسودات يمشي ورا ضوها.",
			"The sea is written over itself a thousand times, and the lighthouse shows the way to the first line. Whoever is lost in the drafts follows its light."]},
	"clock": {"name": ["برج الساعات", "The Tower of Hours"],
		"story": ["الكاتب كتب لكل يوم بالمملكة تاريخ، والبرج يعدّهم. من وقف القلم وقفت الأيام، والعقارب بعدها تتحرك على يوم ما يجي.",
			"The Writer gave every day of the kingdom a date, and this tower counted them. When the pen stopped, the days stopped, and the hands still move toward a day that never comes."]},
	"edge": {"name": ["المدينة الممزقة", "The Torn City"],
		"story": ["هنا انتهت الورقة، والمدينة انگصّت بنصّها. نصها الثاني ضاع ويا الورقة، والجسر بعده يوصل للفراغ.",
			"Here the page ends, and the city was cut in half. Its other half was lost with the paper, and the bridge still reaches into nothing."]},
	"desk": {"name": ["محبرة الكاتب", "The Writer's Inkwell"],
		"story": ["المحبرة اللي كتبت المملكة كلها، كبيرة مثل قلعة. القلم بعده واقف بيها، والنقطة الأخيرة اللي بالقلم هي اللي صارت مداد.",
			"The inkwell that wrote the whole kingdom, as great as a castle. The pen still stands in it, and the last drop in the pen is the one that became Midad."]},
	"concordance": {"name": ["قبة الإحالات", "The Dome of Cross-References"],
		"story": ["كل كلمة بالمملكة الها مكان بهالقبة يدل على كل مكان انكتبت بيه. المُطابِق يحرس الترتيب، وأي شي ينكتب غلط يمحيه.",
			"Every word in the kingdom has a place under this dome that points to everywhere it was written. The Concordant guards the order, and erases anything written out of place."]},
	"gutter": {"name": ["قنطرة الحبر المسكوب", "The Aqueduct of Spilled Ink"],
		"story": ["القنطرة كانت تنقل الحبر للمطبعة. يوم انسكبت المحبرة صار الحبر يجري بيها نهر أسود، ومنه طلعت اللطخة.",
			"The aqueduct carried ink to the Press. When the inkwell spilled, the ink ran through it in a black river, and the Blot rose out of it."]},
	"calligraphy": {"name": ["جسر الخط", "The Bridge of Script"],
		"story": ["الخطاطين كتبوا حروف طويلة حتى صارت أشجار، وربطوها بجسر. سيّد القصبة يكتب بعده، وكل حرف يكتبه يكبر.",
			"The calligraphers drew their letters so long they became trees, and tied them together with a bridge. The Master of the Reed still writes, and every letter he writes grows."]},
	"theatre": {"name": ["قصر الحكايات", "The Palace of Stories"],
		"story": ["بالمسرح كانوا يمثّلون الكتاب كل ليلة قبل لا ينكتب. الراوي حفظ النهاية، ومن وقف الكاتب صار يمثّلها هو.",
			"In this theatre they acted the book every night before it was written. The Narrator learned the ending by heart, and since the Writer stopped he plays it himself."]},
	"draft": {"name": ["القلعة المرسومة بالرصاص", "The Pencilled Castle"],
		"story": ["قبل ما ينكتب أي شي، الكاتب رسم القلعة بالرصاص. هنا بعده يگعد، يفكر شلون تنتهي الحكاية.",
			"Before anything was written, the Writer drew the castle in pencil. He still sits here, wondering how the story ends."]},
}


static func name_of(region: String) -> String:
	var d: Dictionary = DATA.get(region, {})
	if d.is_empty():
		return ""
	return String(d["name"][1] if Lang.is_english() else d["name"][0])


static func story_of(region: String) -> String:
	var d: Dictionary = DATA.get(region, {})
	if d.is_empty():
		return ""
	return String(d["story"][1] if Lang.is_english() else d["story"][0])
