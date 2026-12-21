"""STORY_SCENES.md and the bilingual text table (Godot translation CSV) for the illustrated story scenes."""
import sys, os, csv
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from scenes_data import SC
ROOT = os.path.dirname(HERE)
parts = []
for sid, title, trig, panels, lines in SC:
    rows = '\n'.join(f"| {a} | {e} |" for a, e in lines)
    parts.append(f"""### {sid}: {title}
- **متى:** {trig}.
- **اللقطات:** {panels}.

| العربي | الإنجليزي |
|---|---|
{rows}
""")
md = f"""# مشاهد القصة المرسومة

> بطلب صاحب اللعبة: لقطات مرسومة (مو فيديو) تطلع بلحظات مهمة وتكمل القصة. {len(SC)} مشهد: {len([s for s in SC if s[0].startswith('S')])} على طول الرحلة و{len([s for s in SC if s[0].startswith('E')])} نهايات.
> الكلام بالعربي والإنجليزي، واللاعب يختار اللغة من الإعدادات. النصوص كلها بملف `localization/story_scenes.csv` بصيغة جاهزة لترجمات المحرك.

## قواعد المشاهد
1. **لوحات مو فيديو:** كل مشهد ٢ لـ٥ لوحات مرسومة بالطابع الناضج، والكاميرا تتحرك عليها ببطء (تقريب، انزلاق، طبقات تتحرك بعمق).
2. **حركة خفيفة:** حبر يسيل، رماد ينزل، فانوس يرف، قماش يتحرك. مو رسوم متحركة كاملة.
3. **سطر لكل لوحة:** سطر قصير يطلع بخط يد وينكتب حرف حرف، بأسفل الشاشة. ما في حوار طويل.
4. **ينضغط للتقديم:** ضغطة تكمل السطر، والثانية تنقل للوحة الجاية، والضغط المطوّل يتخطى المشهد كامل.
5. **يتعاد:** كل مشهد شافه اللاعب ينحفظ بالدفتر بقائمة الإيقاف ويقدر يعيده.
6. **مو أثناء اللعب:** المشاهد بين اللعب، فقاعدة "ما في كلام أثناء اللعب" تبقى كما هي.
7. **الصوت:** موسيقى المنطقة تهدى، وصوت قلم يكتب ويا كل سطر. بلا تعليق صوتي بالإصدار الأول.

## المشاهد
""" + '\n'.join(parts)
open(os.path.join(ROOT, 'STORY_SCENES.md'), 'w', encoding='utf-8').write(md)
os.makedirs(os.path.join(ROOT, 'localization'), exist_ok=True)
with open(os.path.join(ROOT, 'localization', 'story_scenes.csv'), 'w', encoding='utf-8', newline='') as f:
    wr = csv.writer(f); wr.writerow(['keys', 'en', 'ar'])
    for sid, title, trig, panels, lines in SC:
        for i, (a, e) in enumerate(lines, 1): wr.writerow([f'SCENE_{sid}_{i}', e, a])
print(len(SC), 'scenes')
