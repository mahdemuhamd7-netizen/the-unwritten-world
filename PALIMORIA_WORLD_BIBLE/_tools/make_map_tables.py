"""Rewrite the generated tables inside WORLD_MAP.md from world_data (between '## مكان كل منطقة' and '## الحلقات الكبيرة')."""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import world_data as w
from collections import defaultdict
ROOT = os.path.dirname(HERE)
ar = str.maketrans('0123456789', '٠١٢٣٤٥٦٧٨٩'); A = lambda n: str(n).translate(ar)
K = {'main': 'رئيسي', 'side': 'فرع', 'short': 'مختصر'}
adj = defaultdict(set)
for a, b, *_ in w.EDGES: adj[a].add(b); adj[b].add(a)
out = ["## مكان كل منطقة\n", "| # | المنطقة | الطبقة | المكان (عمود، صف، عرض، ارتفاع) | تتصل بـ |", "|---|---|---|---|---|"]
for n, (name, x, y, bw, bh, b, ac, lay) in w.REGIONS.items():
    out.append(f"| {A(n)} | {name} | {lay} | {A(x)}، {A(y)}، {A(bw)}، {A(bh)} | {'، '.join(A(m) for m in sorted(adj[n]))} |")
out += ["", f"## كل الروابط ({A(len(w.EDGES))})\n", "| من | إلى | الاتجاه | النوع | القدرة المطلوبة | كيف يبين بالمكان |", "|---|---|---|---|---|---|"]
for a, b, d, g, k, note in w.EDGES:
    gate = f"{w.ABIL[g]} ({A(g)})" if g else "لا شي"
    out.append(f"| {w.REGIONS[a][0]} ({A(a)}) | {w.REGIONS[b][0]} ({A(b)}) | {d} | {K[k]} | {gate} | {note} |")
out += ["", "## الرجوع للمناطق القديمة\n", "كل قدرة تفتح طرق بمناطق قبلها. هذا الجدول من الروابط بس؛ السكتشات اللي تنفتح بكل قدرة مذكورة بملف كل منطقة.\n",
        "| القدرة | من المنطقة | تفتح طريق بين |", "|---|---|---|"]
back = defaultdict(list)
for a, b, d, g, k, note in w.EDGES:
    if g and min(a, b) < g: back[g].append(f"{w.REGIONS[a][0]} و{w.REGIONS[b][0]}")
for g in sorted(back): out.append(f"| {w.ABIL[g]} | {A(g)} | {'؛ '.join(back[g])} |")
p = os.path.join(ROOT, 'WORLD_MAP.md'); s = open(p, encoding='utf-8').read()
head = s.split('## مكان كل منطقة')[0]; tail = '## الحلقات الكبيرة' + s.split('## الحلقات الكبيرة')[1]
open(p, 'w', encoding='utf-8').write(head + '\n'.join(out) + '\n\n' + tail)
print(len(w.EDGES))
