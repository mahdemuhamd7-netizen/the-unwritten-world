#!/usr/bin/env python3
"""Build Docs/Design/registry.generated.json: what the code and room data of PALIMORIA contain.

The registry is the "what is really built" side of the design database. It is generated, never
hand-edited, so it can't drift from the game. Run it before a design session:

    python3 .claude/skills/palimoria-world-architect/scripts/build_registry.py [--root PATH] [--print]

It reads (read-only):
  Resources/Rooms/*.json        rooms, their region, enemies, pickups, bosses
  Scripts/Enemies/Creature.gd   KINDS: creature id, behaviour (arch), body (shape), hp, region
  Scripts/Enemies/*.gd          the hand-written enemies (moth, wisp, lead letter)
  Scripts/Items/ItemCatalog.gd  item ids and Arabic titles
  Scripts/Bosses/*.gd           BOSS_ID constants
  Scripts/UI/Lang.gd            DIALOGUE keys (who speaks)
  Docs/Reference/world.md       the region table
  tools/make_rooms.py           FLYERS: kinds the generator places in air slots
"""
import argparse
import glob
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))

# Behaviour and body words in Creature.gd mapped to the tag vocabulary (references/tags.yaml).
ARCH_VERBS = {
    "walker": ["walk_patrol"],
    "charger": ["walk_patrol", "charge"],
    "hopper": ["walk_patrol", "hop"],
    "flyer": ["hover", "swoop"],
    "shooter": ["hover", "shoot"],
}
SHAPE_TAGS = {
    "spiky": "spiky", "flower": "flower", "winged": "winged", "comma": "comma", "orb": "orb_eye",
    "insect": "insect_legs", "needle": "needle", "wheel": "wheel", "flame": "flame", "blob": "blob",
    "page": "page_sheet", "shard": "shard", "block": "block", "star": "star", "wax": "wax_drip",
    "kite": "kite", "serpent": "serpent", "scribble": "scribble_lines", "hound": "hound",
    "puppet": "puppet_jointed",
}
# Room data uses these enemy type names for the hand-written enemies.
HANDMADE = {
    "moth": {"script": "Scripts/Enemies/MarginMoth.gd", "verbs": ["walk_patrol", "eat_links"],
             "shape": ["round", "winged"], "region": "city"},
    "wisp": {"script": "Scripts/Enemies/PageWisp.gd", "verbs": ["hover", "swoop"],
             "shape": ["page_sheet"], "region": "archive"},
    "letter": {"script": "Scripts/Enemies/LeadLetter.gd", "verbs": ["walk_patrol", "hop"],
               "shape": ["letterform", "block"], "region": "press"},
}


def read(root, rel):
    p = os.path.join(root, rel)
    return open(p, encoding="utf-8").read() if os.path.exists(p) else ""


def rooms(root):
    regions, boss_rooms = {}, []
    for path in sorted(glob.glob(os.path.join(root, "Resources/Rooms/*.json"))):
        try:
            d = json.load(open(path, encoding="utf-8"))
        except (json.JSONDecodeError, OSError):
            continue
        if not isinstance(d, dict) or "id" not in d:
            continue
        reg = d.get("region") or "city"
        r = regions.setdefault(reg, {"rooms": [], "enemies": {}, "pickups": 0, "lecterns": 0,
                                     "vendors": 0, "coins": 0})
        r["rooms"].append(d["id"])
        for e in d.get("enemies", []) or []:
            t = e.get("type", "?")
            r["enemies"][t] = r["enemies"].get(t, 0) + 1
        r["pickups"] += len(d.get("pickups", []) or [])
        r["lecterns"] += len(d.get("lecterns", []) or [])
        r["vendors"] += len(d.get("vendors", []) or [])
        r["coins"] += len(d.get("coins", []) or [])
        if d.get("boss"):
            boss_rooms.append({"room": d["id"], "region": reg})
    return regions, boss_rooms


def creatures(root):
    text = read(root, "Scripts/Enemies/Creature.gd")
    out, region_no, region_name = {}, None, None
    block = text.split("const KINDS", 1)[-1].split("\n}\n", 1)[0] if "const KINDS" in text else ""
    for line in block.splitlines():
        m = re.match(r"\s*#\s*(\d+)\s+(.+?)\s+—", line)
        if m:
            region_no, region_name = int(m.group(1)), m.group(2)
            continue
        m = re.match(r'\s*"(\w+)":\s*\{"arch":\s*"(\w+)",\s*"shape":\s*"(\w+)",\s*"hp":\s*(\d+)', line)
        if m:
            kid, arch, shape, hp = m.group(1), m.group(2), m.group(3), int(m.group(4))
            out[kid] = {"arch": arch, "shape": shape, "hp": hp, "region_order": region_no,
                        "region_name": region_name, "verbs": ARCH_VERBS.get(arch, []),
                        "shape_tags": [SHAPE_TAGS.get(shape, shape)],
                        "source": "Scripts/Enemies/Creature.gd"}
    for kid, h in HANDMADE.items():
        if os.path.exists(os.path.join(root, h["script"])):
            out[kid] = {"arch": "handmade", "shape": "", "hp": None, "region": h["region"],
                        "verbs": h["verbs"], "shape_tags": h["shape"], "source": h["script"]}
    return out


def items(root):
    text = read(root, "Scripts/Items/ItemCatalog.gd")
    return {m.group(1): m.group(2) for m in
            re.finditer(r'^\s*"(\w+)":\s*\{[^\n]*?"title":\s*"([^"]*)"', text, re.M)}


def bosses(root):
    out = {}
    for path in sorted(glob.glob(os.path.join(root, "Scripts/Bosses/*.gd"))):
        for m in re.finditer(r'const BOSS_ID\s*:?=\s*"(\w+)"', open(path, encoding="utf-8").read()):
            out[m.group(1)] = os.path.relpath(path, root)
    return out


def dialogue(root):
    text = read(root, "Scripts/UI/Lang.gd")
    block = text.split("const DIALOGUE", 1)[-1].split("\n}\n", 1)[0] if "const DIALOGUE" in text else ""
    return sorted(set(re.findall(r'^\t"(\w+)":\s*\[', block, re.M)))


def world_table(root):
    rows = []
    for line in read(root, "Docs/Reference/world.md").splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) >= 7 and cells[0].isdigit():
            m = re.match(r"(.+?)\s*\((.+)\)", cells[1])
            rows.append({"order": int(cells[0]), "en": m.group(1) if m else cells[1],
                         "ar": m.group(2) if m else "", "status": cells[2], "mood": cells[3],
                         "teaches": cells[4], "enemy_family": cells[5], "boss": cells[6]})
    return rows


def air_slot_kinds(root):
    """Kinds tools/make_rooms.py places in air slots (its FLYERS set)."""
    m = re.search(r"^FLYERS\s*=\s*\{(.*?)\}", read(root, "tools/make_rooms.py"), re.S | re.M)
    return sorted(re.findall(r'"(\w+)"', m.group(1))) if m else []


def commit(root):
    try:
        return subprocess.run(["git", "-C", root, "rev-parse", "--short", "HEAD"],
                              capture_output=True, text=True, check=True).stdout.strip()
    except (subprocess.CalledProcessError, FileNotFoundError):
        return ""


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--root", default=DEFAULT_ROOT, help="repository root")
    ap.add_argument("--out", default="Docs/Design/registry.generated.json")
    ap.add_argument("--print", action="store_true", help="print a summary")
    a = ap.parse_args()
    root = os.path.abspath(a.root)
    if not os.path.exists(os.path.join(root, "project.godot")):
        sys.exit(f"not a PALIMORIA checkout: {root}")
    regions, boss_rooms = rooms(root)
    reg = {
        "note": "Generated by build_registry.py from code and room data. Do not edit by hand.",
        "commit": commit(root),
        "regions": regions,
        "world_md_regions": world_table(root),
        "creatures": creatures(root),
        "items": items(root),
        "bosses": bosses(root),
        "boss_rooms": boss_rooms,
        "dialogue_keys": dialogue(root),
        "air_slot_kinds": air_slot_kinds(root),
    }
    out = os.path.join(root, a.out)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8") as f:
        json.dump(reg, f, ensure_ascii=False, indent=1, sort_keys=True)
        f.write("\n")
    n_rooms = sum(len(r["rooms"]) for r in regions.values())
    print(f"registry: {len(regions)} regions, {n_rooms} rooms, {len(reg['creatures'])} creature kinds, "
          f"{len(reg['items'])} items, {len(reg['bosses'])} boss scripts, "
          f"{len(reg['world_md_regions'])} regions in world.md -> {a.out}")
    if a.print:
        for k in sorted(regions):
            r = regions[k]
            print(f"  {k:12} rooms {len(r['rooms']):3}  enemies {sum(r['enemies'].values()):3}  "
                  f"kinds {', '.join(sorted(r['enemies']))}")


if __name__ == "__main__":
    main()
