"""Write the 'place in the kingdom' section into each Region_Design.md and the kingdom table into KINGDOM.md."""
import sys, os, glob
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import world_data as w
from kingdom_data import K, HOUSES
ROOT = os.path.dirname(HERE)
ar = str.maketrans('0123456789', '٠١٢٣٤٥٦٧٨٩'); A = lambda v: str(v).translate(ar)
B, E = '<!-- kingdom:start -->', '<!-- kingdom:end -->'
def put(path, block, after):
    s = open(path, encoding='utf-8').read()
    if B in s: s = s[:s.index(B)] + s[s.index(E) + len(E):].lstrip('\n')
    i = s.index(after); j = s.index('\n## ', i + len(after))
    s = s[:j] + '\n' + block + '\n' + s[j:]
    open(path, 'w', encoding='utf-8').write(s)
for n, k in K.items():
    f = glob.glob(os.path.join(ROOT, f'R{n:02d}_*'))[0]
    marks = '\n'.join(f"  - **{a}:** {b}." for a, b in k['marks'])
    block = f"""{B}
## مكانها بالمملكة
**{k['title']}** ({k['kind']}، تحت {HOUSES[k['house']][0]}).
- **دورها بالمملكة:** {k['role']}.
- **الحاكم:** {k['lord']}.
- **العمارة:** {k['arch']}.
- **البنايات الكبرى:**
{marks}
- **أهلها:** {k['people']}.
- **اللي صار بيها:** {k['event']}.
{E}"""
    put(os.path.join(f, 'Region_Design.md'), block, '## الفكرة')
rows = '\n'.join(f"| {A(n)} | {w.REGIONS[n][0]} | {k['title']} | {k['kind']} | {HOUSES[k['house']][0]} | {k['lord'].split('،')[0]} |" for n, k in K.items())
kp = os.path.join(ROOT, 'KINGDOM.md'); s = open(kp, encoding='utf-8').read()
if B in s: s = s[:s.index(B)] + s[s.index(E) + len(E):].lstrip('\n')
s = s.rstrip('\n') + f"""

{B}
## كل أماكن المملكة
| المنطقة | اسمها باللعبة | مكانها بالمملكة | نوعها | تحت حكم | حاكمها |
|---|---|---|---|---|---|
{rows}
{E}
"""
open(kp, 'w', encoding='utf-8').write(s)
print('ok')
