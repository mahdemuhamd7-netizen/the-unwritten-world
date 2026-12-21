"""Phase 8 consistency checks for the world bible. Prints problems; exit 1 if any."""
import sys, os, glob, re, collections
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import world_data as w, crea_a, crea_b, crea_c, crea_d
CR = {}
for m in (crea_a, crea_b, crea_c, crea_d): CR.update(m.R)
ROOT = os.path.dirname(HERE)
ar = str.maketrans('٠١٢٣٤٥٦٧٨٩', '0123456789')
probs = []
NEED = ['Region_Design.md','Environment_Design.md','Enemies.md','Bosses.md','NPCs.md','Quests.md','Secrets.md','Items.md','Puzzles.md']
adj = collections.defaultdict(set)
for a, b, *_ in w.EDGES: adj[a].add(b); adj[b].add(a)
names = {n: v[0] for n, v in w.REGIONS.items()}
for n in range(1, 33):
    d = glob.glob(os.path.join(ROOT, f'R{n:02d}_*'))[0]
    for f in NEED:
        if not os.path.exists(os.path.join(d, f)): probs.append(f'{n}: missing {f}')
    for f in ('board.jpg', 'README.md'):
        if not os.path.exists(os.path.join(d, 'Visual_References', f)): probs.append(f'{n}: missing visual {f}')
    s = open(os.path.join(d, 'Region_Design.md'), encoding='utf-8').read()
    main = CR[n]['bosses'][0][0]
    hdr = re.search(r'\| الزعماء \| (.+) \|', s).group(1)
    if main not in hdr: probs.append(f'{n}: main boss {main} not in header')
    for b in CR[n]['bosses'][1:]:
        if b[0] not in s: probs.append(f'{n}: boss {b[0]} not named in Region_Design')
    if w.ABIL[n] not in s and n < 32:
        probs.append(f'{n}: ability {w.ABIL[n]} not named in Region_Design')
    # links section: region names mentioned must be neighbours
    links = s.split('## الطرق المختصرة والارتباط')[1].split('\n## ')[0]
    for m, nm in names.items():
        if m != n and nm in links and m not in adj[n]:
            probs.append(f'{n}: links mention {nm} ({m}) which is not a map neighbour')
ov = open(os.path.join(ROOT, 'WORLD_OVERVIEW.md'), encoding='utf-8').read()
for n in range(1, 33):
    if CR[n]['bosses'][0][0] not in ov: probs.append(f'overview: main boss of {n} missing')
cnt = collections.Counter(e[0] for v in CR.values() for e in v['enemies'] + [v['rare']])
for k, c in cnt.items():
    if c > 1: probs.append(f'duplicate enemy name {k}')
# story pass: new enemies must not clash with any enemy, boss or NPC name, and every boss has a story
import story_a, story_b, story_c, story_d
ST = {}
for m in (story_a, story_b, story_c, story_d): ST.update(m.S)
allnames = collections.Counter(e[0] for v in CR.values() for e in v['enemies'] + [v['rare']] + v['bosses'] + v['npcs'])
for n, v in ST.items():
    for e in v['new'] + ([v['newrare']] if 'newrare' in v else []): allnames[e[0]] += 1
    if len(v['boss']) != len(CR[n]['bosses']): probs.append(f'region {n} boss stories {len(v["boss"])} != bosses')
    if len(v['lore']) != 5: probs.append(f'region {n} lore lines {len(v["lore"])}')
    want = 6 if n <= 8 else 8 if n <= 16 else 10 if n <= 24 else 12
    if len(CR[n]['enemies']) + len(v['new']) != want: probs.append(f'region {n} regular enemies != {want}')
    if (n >= 17) != ('newrare' in v): probs.append(f'region {n} extra rare mismatch')
for k, c in allnames.items():
    if c > 1: probs.append(f'name used twice across enemies/bosses/NPCs: {k}')
bn = collections.Counter(b[0] for v in CR.values() for b in v['bosses'])
for k, c in bn.items():
    if c > 1: probs.append(f'duplicate boss name {k}')
print('\n'.join(probs) if probs else 'no problems')
sys.exit(1 if probs else 0)
