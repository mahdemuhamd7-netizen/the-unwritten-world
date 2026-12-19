"""Project knowledge graph in the graphify format (graphify-out/graph.json, GRAPH_REPORT.md, graph.html).

graphify itself cannot run here (no network to install it, and it has no GDScript parser), so this
script builds the same three outputs for this Godot project with networkx:
  nodes  = scripts (GDScript classes and autoloads), scenes, rooms, art/audio folders, design docs, tools
  edges  = extends, uses (a class name or autoload mentioned in code), emits/listens (EventBus signals),
           loads (res:// paths and art folders), links (room openings), generates (tool -> asset folder),
           documents (doc -> the systems it describes)
Each edge carries graphify's audit tag: EXTRACTED (read straight from the file) or INFERRED (a name match).
Communities come from Louvain modularity; "god nodes" are the most connected nodes.
Run from the project root: python3 tools/project_graph.py
"""
import json, os, re, glob, html
from collections import Counter, defaultdict
import networkx as nx

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "graphify-out")
os.makedirs(OUT, exist_ok=True)
G = nx.DiGraph()

def rel(p): return os.path.relpath(p, ROOT).replace(os.sep, "/")
def add(n, kind, **kw): G.add_node(n, kind=kind, **{k: v for k, v in kw.items() if v is not None})
def edge(a, b, rel_, tag="EXTRACTED"):
    if a != b and a in G and b in G:
        G.add_edge(a, b, relation=rel_, confidence=tag)

# ---------------------------------------------------------------- scripts
scripts = {}
for f in sorted(glob.glob(os.path.join(ROOT, "**/*.gd"), recursive=True)):
    if "/graphify-out/" in f: continue
    src = open(f, encoding="utf-8").read()
    m = re.search(r"^class_name\s+(\w+)", src, re.M)
    name = m.group(1) if m else os.path.splitext(os.path.basename(f))[0]
    ext = re.search(r"^extends\s+(\w+)", src, re.M)
    doc = re.search(r'^##\s*(.+)$', src, re.M)
    scripts[name] = (f, src, ext.group(1) if ext else None)
    add(name, "script", file=rel(f), lines=src.count("\n") + 1, extends=ext.group(1) if ext else None,
        summary=doc.group(1).strip() if doc else None, folder=rel(os.path.dirname(f)))

autoloads = []
proj = open(os.path.join(ROOT, "project.godot"), encoding="utf-8").read()
for name, path in re.findall(r'^(\w+)="\*res://([^"]+)"', proj, re.M):
    autoloads.append(name)
    stem = os.path.splitext(os.path.basename(path))[0]
    if stem in G and stem != name:
        nx.relabel_nodes(G, {stem: name}, copy=False)
        scripts[name] = scripts.pop(stem)
    if name in G:
        G.nodes[name]["autoload"] = True

names = set(scripts)
signals = defaultdict(lambda: {"emit": set(), "listen": set()})
for name, (f, src, ext) in scripts.items():
    if ext in names: edge(name, ext, "extends")
    code = re.sub(r'#.*', '', src)
    for other in names:
        if other != name and re.search(r'\b%s\b' % re.escape(other), code):
            edge(name, other, "uses", "EXTRACTED" if other in autoloads or other == ext else "INFERRED")
    for s in re.findall(r'EventBus\.(\w+)\.emit', code): signals[s]["emit"].add(name)
    for s in re.findall(r'EventBus\.(\w+)\.connect', code): signals[s]["listen"].add(name)
    for p in re.findall(r'res://([\w/\.\-]+)', code):
        target = "Audio" if p.startswith("Audio") else p.split("/")[0]
        if target in G: edge(name, target, "loads")
    for folder in re.findall(r'ArtLibrary\.(?:frames|texture)\("([\w]+)', code):
        n = "art:" + folder
        if n not in G: add(n, "art", folder="Assets/Art/" + folder)
        edge(name, n, "loads")

for s, who in signals.items():
    n = "signal:" + s
    add(n, "signal")
    for a in who["emit"]: edge(a, n, "emits")
    for b in who["listen"]: edge(n, b, "notifies")

# ---------------------------------------------------------------- rooms (the world map)
for f in sorted(glob.glob(os.path.join(ROOT, "Resources/Rooms/*.json"))):
    r = json.load(open(f, encoding="utf-8"))
    n = "room:" + r["id"]
    add(n, "room", title=r.get("title"), size=r.get("size"), world_pos=r.get("world_pos"),
        items=len(r.get("pickups", [])), lecterns=len(r.get("lecterns", [])))
for f in sorted(glob.glob(os.path.join(ROOT, "Resources/Rooms/*.json"))):
    r = json.load(open(f, encoding="utf-8"))
    for l in r.get("links", []):
        edge("room:" + r["id"], "room:" + l["to"], "links_" + l["side"])
    if r.get("boss"): edge("room:" + r["id"], "BossController", "spawns")
    if r.get("enemies"): edge("room:" + r["id"], "MarginMoth", "spawns")
    if r.get("pickups"): edge("room:" + r["id"], "ItemPickup", "spawns")
    if r.get("lecterns"): edge("room:" + r["id"], "Lectern", "spawns")
if "RoomData" in G:
    for n in [x for x in G if x.startswith("room:")]: edge("RoomData", n, "contains")

# ---------------------------------------------------------------- assets, tools, docs
for d in sorted(glob.glob(os.path.join(ROOT, "Assets/Art/*/"))):
    n = "art:" + os.path.basename(d.rstrip("/"))
    if n not in G: add(n, "art", folder=rel(d))
    G.nodes[n]["files"] = len(glob.glob(os.path.join(d, "**/*.png"), recursive=True))
add("Audio", "audio", folder="Audio", files=len(glob.glob(os.path.join(ROOT, "Audio/**/*.*"), recursive=True)))
edge("AudioManager", "Audio", "loads")

for f in sorted(glob.glob(os.path.join(ROOT, "tools/*.py"))):   # tools/legacy/ holds superseded generators and is left out
    n = "tool:" + os.path.basename(f)
    src = open(f, encoding="utf-8").read()
    doc = re.search(r'"""(.+?)(?:\n|""")', src)
    add(n, "tool", file=rel(f), summary=doc.group(1).strip() if doc else None)
    for folder in set(re.findall(r'(?:save|out)\(f?"([A-Z][\w]+)/', src)) | set(re.findall(r'FOLDER = "(\w+)"', src)):
        if "art:" + folder in G: edge(n, "art:" + folder, "generates")
    if "Resources/Rooms" in src or "RoomData.gd" in src:
        edge(n, "RoomData", "generates")
        for r in [x for x in G if x.startswith("room:")]: pass
    if "Audio" in src and "sfx" in src: edge(n, "Audio", "generates")
    if "Resources/Rooms" in src and "make_rooms" not in n: edge(n, "RoomData", "reads")
    if "SurfaceResolver" in src or "palimpsest" in n: edge(n, "SurfaceResolver", "mirrors", "INFERRED")
    for imp in re.findall(r'^import (make_\w+|preview_scene)', src, re.M):
        edge(n, "tool:" + imp + ".py", "imports")

DOCS = {"README.md": ["Main", "SeamManager", "RoomData"], "Assets/Art/ART_BIBLE.md": ["art:Characters", "art:Environment"],
        "Assets/Art/ITEMS_DESIGN.md": ["ItemCatalog", "ItemPickup", "Lectern"],
        "Docs/ART_DIRECTION.md": ["art:Characters", "art:Items", "SeamManager"], "Docs/PROJECT_MAP.md": ["Main"]}
for d in DOCS:
    if os.path.exists(os.path.join(ROOT, d)):
        add("doc:" + d, "doc", file=d)
for d, targets in DOCS.items():
    for t in targets: edge("doc:" + d, t, "documents", "INFERRED")

# ---------------------------------------------------------------- analysis
U = G.to_undirected()
comms = nx.community.louvain_communities(U, seed=7, resolution=1.1)
comms = sorted(comms, key=len, reverse=True)
def label(c):
    kinds = Counter(G.nodes[n]["kind"] for n in c)
    folders = Counter(G.nodes[n].get("folder", "").split("/")[1] if G.nodes[n].get("folder", "").count("/") else "" for n in c)
    if kinds["room"] > len(c) / 2: return "World map (rooms and their openings)"
    top = [f for f, _ in folders.most_common(2) if f]
    names_ = {"Palimpsest": "PALIMPSEST surface relations", "Bosses": "Boss fight", "Player": "Player", "UI": "Interface",
              "World": "World building", "Items": "Items and save points", "Enemies": "Enemies", "Combat": "Combat",
              "Systems": "Core systems (autoloads)", "Art": "Art pipeline"}
    if kinds["tool"] > len(c) / 2: return "Art and data generators (tools)"
    if kinds["tool"] == 1 and len(c) == 1: return "Stand-alone check"
    return " + ".join(names_.get(t, t) for t in top) or "Signals and glue"
for i, c in enumerate(comms):
    for n in c: G.nodes[n]["community"] = i
deg = sorted(G.degree, key=lambda x: -x[1])
bc = nx.betweenness_centrality(U)
bridges = sorted(bc.items(), key=lambda x: -x[1])[:8]
cycles = [c for c in nx.simple_cycles(G.subgraph([n for n in G if G.nodes[n]["kind"] == "script"])) if 1 < len(c) <= 3][:10]
orphans = [n for n in G if G.degree(n) == 0]

data = nx.node_link_data(G, edges="links")
data["communities"] = [{"id": i, "label": label(c), "nodes": sorted(c)} for i, c in enumerate(comms)]
json.dump(data, open(os.path.join(OUT, "graph.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

conf = Counter(d["confidence"] for _, _, d in G.edges(data=True))
lines = ["# GRAPH_REPORT: THE UNWRITTEN WORLD", "",
         f"{G.number_of_nodes()} nodes, {G.number_of_edges()} edges ({conf['EXTRACTED']} EXTRACTED, {conf['INFERRED']} INFERRED), {len(comms)} communities.", "",
         "## God nodes (most connected)", ""]
for n, d in deg[:12]:
    lines.append(f"- **{n}** ({G.nodes[n]['kind']}, {d} links){' : ' + G.nodes[n]['summary'] if G.nodes[n].get('summary') else ''}")
lines += ["", "## Communities", ""]
for i, c in enumerate(comms):
    lines.append(f"### {i}. {label(c)} ({len(c)} nodes)")
    lines.append(", ".join(sorted(c)))
    lines.append("")
lines += ["## Bridges (nodes that join communities)", ""]
for n, v in bridges:
    lines.append(f"- {n}: betweenness {v:.3f}")
lines += ["", "## Signals", ""]
for s, who in sorted(signals.items()):
    lines.append(f"- `{s}`: emitted by {', '.join(sorted(who['emit'])) or 'nobody'}; heard by {', '.join(sorted(who['listen'])) or 'nobody'}")
lines += ["", "## Audit", ""]
dead = [s for s, w in signals.items() if not w["listen"]]
lines.append(f"- Signals nobody listens to: {', '.join(sorted(dead)) or 'none'}")
lines.append(f"- Short dependency cycles between scripts: {len(cycles)}" + ("".join(f"\n  - {' -> '.join(c)} -> {c[0]}" for c in cycles) if cycles else ""))
lines.append(f"- Unconnected nodes: {', '.join(orphans) or 'none'}")
open(os.path.join(OUT, "GRAPH_REPORT.md"), "w", encoding="utf-8").write("\n".join(lines) + "\n")

# ---------------------------------------------------------------- interactive HTML (vis-network from cdnjs)
palette = ["#e0b44f", "#7c8cff", "#ff7a6b", "#5fd3c6", "#c48cff", "#9ad15a", "#ff9ad5", "#f2f2f2", "#6fb0ff", "#ffb36b", "#8fe39b", "#d0a0ff"]
shape = {"script": "dot", "room": "square", "signal": "diamond", "art": "triangle", "audio": "triangle", "tool": "hexagon", "doc": "star"}
vn = [{"id": n, "label": n.split(":")[-1], "group": G.nodes[n]["community"], "shape": shape.get(G.nodes[n]["kind"], "dot"),
       "value": G.degree(n) + 1, "title": html.escape(json.dumps({k: v for k, v in G.nodes[n].items()}, ensure_ascii=False))} for n in G]
ve = [{"from": a, "to": b, "label": d["relation"], "dashes": d["confidence"] == "INFERRED", "arrows": "to"} for a, b, d in G.edges(data=True)]
groups = {i: {"color": {"background": palette[i % len(palette)], "border": "#1a1530"}} for i in range(len(comms))}
legend = "".join(f'<div><span style="background:{palette[i % len(palette)]}"></span>{html.escape(label(c))} ({len(c)})</div>' for i, c in enumerate(comms))
page = f"""<!DOCTYPE html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><title>خريطة مشروع العالم غير المكتوب</title>
<script src="https://cdnjs.cloudflare.com/ajax/libs/vis-network/9.1.9/standalone/umd/vis-network.min.js"></script>
<style>body{{margin:0;background:#0d0b1e;color:#efe6cf;font-family:system-ui,sans-serif}}#g{{position:absolute;inset:0}}
#legend{{position:absolute;top:12px;right:12px;background:#1a1533e6;padding:12px 14px;border-radius:10px;font-size:13px;max-width:330px;border:1px solid #e0b44f55}}
#legend h1{{font-size:16px;margin:0 0 8px;color:#e0b44f}}#legend span{{display:inline-block;width:11px;height:11px;border-radius:3px;margin-left:7px}}
#legend p{{margin:8px 0 0;color:#b9b0d8;font-size:12px}}</style></head><body><div id="g"></div>
<div id="legend"><h1>خريطة المشروع</h1>{legend}<p>دائرة: سكربت · مربع: غرفة · معيّن: إشارة · مثلث: رسوم/أصوات · سداسي: أداة · نجمة: وثيقة. الخط المتقطع ربط مستنتج.</p></div>
<script>const nodes=new vis.DataSet({json.dumps(vn, ensure_ascii=False)});const edges=new vis.DataSet({json.dumps(ve, ensure_ascii=False)});
new vis.Network(document.getElementById('g'),{{nodes,edges}},{{groups:{json.dumps(groups)},nodes:{{font:{{color:'#efe6cf',size:13}},scaling:{{min:6,max:34}}}},
edges:{{color:{{color:'#6f6aa0',opacity:.55}},font:{{size:8,color:'#9a94c4',strokeWidth:0}},smooth:{{type:'continuous'}}}},
physics:{{solver:'forceAtlas2Based',forceAtlas2Based:{{gravitationalConstant:-60,springLength:90}},stabilization:{{iterations:250}}}},interaction:{{hover:true}}}});</script></body></html>"""
open(os.path.join(OUT, "graph.html"), "w", encoding="utf-8").write(page)
print(f"graph: {G.number_of_nodes()} nodes, {G.number_of_edges()} edges, {len(comms)} communities -> graphify-out/")
