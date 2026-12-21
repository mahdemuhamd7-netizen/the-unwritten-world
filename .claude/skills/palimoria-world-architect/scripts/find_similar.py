#!/usr/bin/env python3
"""Find designs in PALIMORIA that are similar to a new idea, or scan the whole world for overlaps.

    # compare a candidate (a YAML file with one entry or a list) with everything that exists
    python3 .claude/skills/palimoria-world-architect/scripts/find_similar.py candidate.yaml [--top 8]

    # scan every pair in the database and the code's creature kinds
    python3 .claude/skills/palimoria-world-architect/scripts/find_similar.py --scan [--min 0.6] [--out Docs/Design/overlaps.md]

Similarity is by function and form, never paint: a weighted overlap (Jaccard) of the tag fields
  verbs 0.45 · shape 0.30 · material 0.15 · story 0.10
over the fields where at least one side has tags (a field only one side filled counts as 0).
Colour, size, hp, damage and names are ignored on purpose: a recoloured or resized copy is a copy.
Only comparable kinds are compared (creatures with creatures, abilities with abilities and with
regions' traversal, and so on). Bands: >= 0.6 near-duplicate, 0.4-0.6 related, < 0.4 distinct.
--scan skips expected pairs (a family and its kinds, an ability and the region that teaches it,
entries with the same `series`, explicit `links`) and pairs that share only one tag field.
"""
import argparse
import os
import sys

import yaml

from dbtools import DEFAULT_ROOT, check_root, load_db, load_registry, registry_creatures

WEIGHTS = {"verbs": 0.45, "shape": 0.30, "material": 0.15, "story": 0.10}
GROUPS = {
    "creature": {"enemy", "enemy_family", "boss", "character"},
    "movement": {"ability", "relation", "region", "weapon", "tool", "system"},
    "item": {"item", "weapon", "tool"},
    "story": {"quest", "lore", "secret", "event", "set_piece", "puzzle", "region"},
    "ui": {"ui_screen", "system"},
}


def groups_of(kind):
    return {g for g, ks in GROUPS.items() if kind in ks}


def comparable(a, b):
    return bool(groups_of(a.get("kind")) & groups_of(b.get("kind")))


def related(a, b):
    """Pairs that are the same thing at two levels (a family and its kinds, explicit links)."""
    ida, idb = a.get("id"), b.get("id")
    if ida in (b.get("kinds") or []) or idb in (a.get("kinds") or []):
        return True
    if ida in (b.get("links") or []) or idb in (a.get("links") or []):
        return True
    if a.get("family") and a.get("family") == idb or b.get("family") and b.get("family") == ida:
        return True
    # an ability or relation is expected to match the region that teaches it
    if a.get("kind") == "region" and b.get("region") == ida or b.get("kind") == "region" and a.get("region") == idb:
        return True
    # members of a deliberate series (the relation seals, the endings) are meant to rhyme
    if a.get("series") and a.get("series") == b.get("series"):
        return True
    return False


def score(a, b):
    num = den = 0.0
    shared = {}
    for f, w in WEIGHTS.items():
        sa, sb = set(a.get(f) or []), set(b.get(f) or [])
        if not sa and not sb:
            continue
        den += w
        if sa and sb:
            inter = sa & sb
            num += w * len(inter) / len(sa | sb)
            if inter:
                shared[f] = sorted(inter)
    return (num / den if den else 0.0), shared


def label(e):
    n = e.get("name") or {}
    return f"{e.get('id')} ({e.get('kind')}, {e.get('region')}{', ' + n['en'] if n.get('en') and n['en'] != e.get('id', '').replace('_', ' ') else ''})"


def band(s):
    return "NEAR-DUPLICATE" if s >= 0.6 else "related" if s >= 0.4 else "distinct"


def everything(root):
    entries, problems = load_db(root)
    for p in problems:
        print("WARNING:", p, file=sys.stderr)
    reg = load_registry(root)
    if reg is None:
        print("WARNING: no registry; run build_registry.py to include the code's creatures", file=sys.stderr)
    known = {e.get("id") for e in entries}
    pool = [e for e in entries if e.get("status") != "retired"]
    pool += [c for c in registry_creatures(reg, entries) if c["id"] not in known]
    return pool


def compare(cands, pool, top):
    for c in cands:
        print(f"\n== {label(c)}")
        rows = []
        for e in pool:
            if e.get("id") == c.get("id") or not comparable(c, e):
                continue
            s, shared = score(c, e)
            rows.append((s, e, shared))
        rows.sort(key=lambda r: -r[0])
        if not rows:
            print("   nothing comparable")
        for s, e, shared in rows[:top]:
            same = "; ".join(f"{f}: {', '.join(v)}" for f, v in shared.items()) or "-"
            print(f"   {s:.2f} {band(s):15} {label(e)}  same in {same}")
        best = rows[0][0] if rows else 0.0
        print(f"   verdict: {band(best)} (top {best:.2f}). Colour, size and numbers were ignored.")


def scan(pool, min_score, out):
    ids = {e.get("id") for e in pool}
    # a family whose kinds are all in the pool is an aggregate of them; compare the kinds instead
    pool = [e for e in pool if not (e.get("kind") == "enemy_family" and e.get("kinds")
                                    and set(e["kinds"]) <= ids)]
    pairs = []
    for i, a in enumerate(pool):
        for b in pool[i + 1:]:
            if not comparable(a, b) or related(a, b):
                continue
            s, shared = score(a, b)
            # one shared field (e.g. two collectibles that are both "collect") is weak evidence
            if s >= min_score and len(shared) >= 2:
                pairs.append((s, a, b, shared))
    pairs.sort(key=lambda p: (-p[0], p[1]["id"], p[2]["id"]))
    lines = ["# Design overlaps (generated by find_similar.py --scan)", "",
             f"Pairs scoring {min_score:.2f} or more on function and form (verbs, shape, material, story).",
             "Colour, size and numbers are ignored. Read each pair: real duplicate, deliberate echo, or",
             "false alarm. Regenerate after changes; do not edit by hand.", "",
             f"Entries compared: {len(pool)}. Pairs listed: {len(pairs)}.", "",
             "| Score | A | B | Same in |", "|---|---|---|---|"]
    for s, a, b, shared in pairs:
        same = "; ".join(f"{f}: {', '.join(v)}" for f, v in shared.items())
        lines.append(f"| {s:.2f} | {label(a)} | {label(b)} | {same} |")
    text = "\n".join(lines) + "\n"
    if out:
        with open(out, "w", encoding="utf-8") as f:
            f.write(text)
        print(f"{len(pairs)} pairs >= {min_score:.2f} written to {out}")
    else:
        print(text)


def main():
    ap = argparse.ArgumentParser(description="similar designs in PALIMORIA")
    ap.add_argument("candidate", nargs="?", help="YAML file with one entry or a list of entries")
    ap.add_argument("--scan", action="store_true", help="scan all pairs")
    ap.add_argument("--min", type=float, default=0.6, help="lowest score listed by --scan")
    ap.add_argument("--top", type=int, default=8)
    ap.add_argument("--out", help="write the --scan report to this file")
    ap.add_argument("--root", default=DEFAULT_ROOT)
    a = ap.parse_args()
    root = os.path.abspath(a.root)
    check_root(root)
    pool = everything(root)
    if a.scan:
        out = a.out if not a.out or os.path.isabs(a.out) else os.path.join(root, a.out)
        scan(pool, a.min, out)
    elif a.candidate:
        data = yaml.safe_load(open(a.candidate, encoding="utf-8"))
        cands = data if isinstance(data, list) else [data]
        compare([c for c in cands if isinstance(c, dict)], pool, a.top)
    else:
        ap.error("give a candidate file or --scan")


if __name__ == "__main__":
    main()
