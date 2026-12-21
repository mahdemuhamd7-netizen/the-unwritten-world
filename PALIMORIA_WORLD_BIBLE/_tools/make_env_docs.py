"""Write Environment_Design.md for every region from env_*.py (phase 3, docs only)."""
import sys, os, glob, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import world_data as w, env_a, env_b, env_c, env_d, items_data as it
ENV = {}
for m in (env_a, env_b, env_c, env_d): ENV.update(m.ENV)
ar = str.maketrans('0123456789', '٠١٢٣٤٥٦٧٨٩')
A = lambda v: str(v).translate(ar)
ROOT = os.path.dirname(HERE)

def dims(n):
    """Region footprint in screens: grows in width AND height (owner's rule, Dec 21)."""
    wide = round(10 + 1.5 * n)
    tall = 6 + n
    return wide, tall

def bullets(items):
    return '\n'.join(f'- {x}' for x in items)

for n in range(1, 33):
    e = ENV[n]
    name = w.REGIONS[n][0]
    folder = glob.glob(os.path.join(ROOT, f'R{n:02d}_*'))[0]
    pages = 20 + 3 * n
    wide, tall = dims(n)
    vert = math.ceil(pages * 0.4)
    far, mid, fog, game, near = e['layers']
    md = f"""# المنطقة {A(n)}: {name}: تصميم البيئة

> المرحلة الثالثة. يكمّل `Region_Design.md` بتفاصيل المباني والعناصر. الألوان والطابع العام هناك.

## الشكل والأبعاد
بطلب صاحب اللعبة: المنطقة ضخمة بالعرض والارتفاع، مو ممر طويل.
- **المساحة:** حوالي {A(wide)} شاشة بالعرض × {A(tall)} شاشة بالارتفاع.
- **الصفحات:** {A(pages)} صفحة، منها {A(vert)} على الأقل عمودية (آبار، أبراج، شقوق) حتى الحركة تكون لفوق ولتحت مثل ما هي يمين ويسار.
- **الترتيب:** الصفحات مرتبة شبكة بطبقات داخل المنطقة، وكل طبقة تتصل باللي فوقها وتحتها بأكثر من مكان.

## قاعدة الحافة (وين يمشي اللاعب)
{e['edge']}. أي شي بلا هذي الحافة ديكور ما ينوقف عليه.

## المباني والهندسة المعمارية
{bullets(e['arch'])}

## الأشجار والنباتات
{bullets(e['flora'])}

## الصخور والتضاريس
{bullets(e['terrain'])}

## الآثار القديمة
{bullets(e['ruins'])}

## الآلات الغريبة
{bullets(e['machines'])}

## الأبواب والبوابات
{bullets(e['gates'])}

## المصاعد والمنصات
{bullets(e['lifts'])}

## الفخاخ البيئية
{bullets(e['traps'])}

## العناصر المتحركة
{bullets(e['moving'])}

## أشياء تتفاعل ويا اللاعب
بطلب صاحب اللعبة: العالم يحس بمِداد. غير القواعد العامة بـ`GAMEPLAY_SYSTEMS.md`، هذي خاصة بالمنطقة:
{bullets(it.REACT[n])}

## الديكورات اللي تحچي القصة
{bullets(e['decor'])}

## طبقات المشهد
| الطبقة | المحتوى |
|---|---|
| بعيدة | {far} |
| وسطى | {mid} |
| جو (ضباب وضوء) | {fog} |
| طبقة اللعب | {game}، وهي أوضح طبقة دائماً |
| مقدمة | {near}، قليلة وبالحواف بس |
| ذرات طايفة | {e['particles']} |
"""
    open(os.path.join(folder, 'Environment_Design.md'), 'w', encoding='utf-8').write(md)
print('written', len(ENV))
