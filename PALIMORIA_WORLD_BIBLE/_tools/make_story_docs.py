"""Story pass: per-region Story.md and the place-by-place section of MAIN_STORY.md."""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import world_data as w
from make_creature_docs import R, S, all_regular, all_rare, folder, A, dot
ROOT = os.path.dirname(HERE)
ACT = lambda n: 'الأول: الهامش' if n <= 6 else 'الثاني: المتن' if n <= 16 else 'الثالث: حرب الأدوات' if n <= 24 else 'الرابع: يد الكاتب'
for n in range(1, 33):
    name = w.REGIONS[n][0]
    en = '\n'.join(f"- **{e[0]}:** {e[3]}" for e in all_regular(n))
    ra = '\n'.join(f"- **{r[0]}:** {r[3]}" for r in all_rare(n))
    bo = '\n\n'.join(f"### {b[0]}\n{dot(S[n]['boss'][i])}" for i, b in enumerate(R[n]['bosses']))
    md = f"""# المنطقة {A(n)}: {name}: الحكاية

> مرحلة القصة. الفصل {ACT(n)}. القصة تنحكى بالمكان والشخصيات والسطور الأصلية، مو بكلام على الشاشة.

## حكاية المكان
{dot(S[n]['place'])}

## حكايات الأعداء
{en}

### النادرين
{ra}

## حكايات الزعماء
{bo}

## وين تنحكى بالعب
- **المكان:** رسوم الجدران والأطلال تحكي حكاية المكان، والمقرأ يورّي رسمة منها.
- **الأعداء:** حركة كل عدو تبين حكايته (اللي يحرس يوقف بباب، واللي جوعان يدور).
- **الزعماء:** بطاقة الاسم بسطر واحد قبل القتال، والباقي يطلع بالسطور الأصلية وكلام الشخصيات بعده.
"""
    open(os.path.join(folder(n), 'Story.md'), 'w', encoding='utf-8').write(md)

ms = os.path.join(ROOT, 'MAIN_STORY.md'); s = open(ms, encoding='utf-8').read()
B, E = '<!-- places:start -->', '<!-- places:end -->'
if B in s: s = s[:s.index(B)] + s[s.index(E) + len(E):].lstrip('\n')
body = '\n\n'.join(f"**{A(n)}. {w.REGIONS[n][0]}:** {dot(S[n]['place'])}" for n in range(1, 33))
s = s.rstrip('\n') + f"""

{B}
## حكاية الكتاب مكان بمكان
> مرحلة القصة. حكاية البطل كاملة بـ`HERO_STORY.md`، وحكاية كل عدو وزعيم بملف `Story.md` بمجلد منطقته.
> الخيط اللي يربط كلشي: كل مكان أداة حبت الكتاب بطريقتها، ولما وقف القلم كل وحدة حاولت تحميه بطريقة أذت غيرها.

{body}
{E}
"""
open(ms, 'w', encoding='utf-8').write(s)
print('ok')
