#!/usr/bin/env python3
"""Check the PALIMORIA design database (Docs/Design/db) for broken or inconsistent entries.

    python3 .claude/skills/palimoria-world-architect/scripts/check_db.py [--against-registry] [--root PATH]

Errors (exit 1): bad YAML, missing required fields, duplicate ids, unknown kind or status, a region,
boss, family, link or kind id that points at nothing.
Warnings: tags not in references/tags.yaml, built entries with no source.
--against-registry also compares the database with the code (run build_registry.py first): regions
with rooms still marked requested, creature kinds in code that no family lists, family kinds missing
from code, built boss scripts with no boss entry, items in ItemCatalog.gd with no item entry,
creatures placed in slots their behaviour can't use (make_rooms.py FLYERS), and kinds placed 3 times
or fewer.
"""
import argparse
import os
import sys

from dbtools import (DEFAULT_ROOT, KINDS, STATUSES, TAG_FIELDS, check_root, load_db, load_registry,
                     load_tags)

REQUIRED = ("id", "kind", "name", "region", "status", "summary")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=DEFAULT_ROOT)
    ap.add_argument("--against-registry", action="store_true")
    a = ap.parse_args()
    root = os.path.abspath(a.root)
    check_root(root)
    entries, errors = load_db(root)
    warnings = []
    tags = load_tags()
    ids, regions = {}, set()
    for e in entries:
        if e.get("kind") == "region":
            regions.add(e.get("id"))
    for e in entries:
        where = f"{e['_file']}: {e.get('id', '?')}"
        for k in REQUIRED:
            if e.get(k) in (None, ""):
                errors.append(f"{where}: missing {k}")
        if e.get("id") in ids:
            errors.append(f"{where}: duplicate id (also in {ids[e['id']]})")
        ids[e.get("id")] = e["_file"]
        if e.get("kind") not in KINDS:
            errors.append(f"{where}: unknown kind {e.get('kind')}")
        if e.get("status") not in STATUSES:
            errors.append(f"{where}: unknown status {e.get('status')}")
        name = e.get("name")
        if not isinstance(name, dict) or not name.get("en") or not name.get("ar"):
            errors.append(f"{where}: name needs both en and ar")
        r = e.get("region")
        if r not in regions and r != "any":
            errors.append(f"{where}: region {r} is not in regions.yaml")
        for f in TAG_FIELDS:
            val = e.get(f, []) or []
            if not isinstance(val, list):
                errors.append(f"{where}: {f} must be a list")
                continue
            for t in val:
                if t not in tags.get(f, set()):
                    warnings.append(f"{where}: {f} tag '{t}' is not in references/tags.yaml")
        if e.get("status") == "built" and not e.get("source"):
            warnings.append(f"{where}: built but no source")
    for e in entries:
        where = f"{e['_file']}: {e.get('id')}"
        for key in ("boss", "enemy_family"):
            if e.get("kind") == "region" and e.get(key) and e[key] not in ids:
                errors.append(f"{where}: {key} {e[key]} has no entry")
        for c in e.get("connects", []) or []:
            if c not in regions:
                errors.append(f"{where}: connects to unknown region {c}")
        for l in e.get("links", []) or []:
            if l not in ids:
                errors.append(f"{where}: links to unknown id {l}")

    if a.against_registry:
        reg = load_registry(root)
        if not reg:
            errors.append("no Docs/Design/registry.generated.json: run build_registry.py first")
        else:
            by_id = {e.get("id"): e for e in entries}
            for rid, r in sorted(reg.get("regions", {}).items()):
                e = by_id.get(rid)
                if not e:
                    errors.append(f"registry region {rid} ({len(r['rooms'])} rooms) has no regions.yaml entry")
                elif e.get("status") in ("requested", "proposed"):
                    warnings.append(f"region {rid} has {len(r['rooms'])} rooms in code but is marked {e['status']}")
            listed = {k for e in entries for k in (e.get("kinds") or [])}
            code = set(reg.get("creatures", {}))
            for k in sorted(code - listed):
                warnings.append(f"creature kind {k} is in the code but in no enemy family's kinds")
            for k in sorted(listed - code):
                errors.append(f"an enemy family lists kind {k}, which is not in the code")
            # placement: a kind's behaviour must fit the slots the room generator gives it
            air = set(reg.get("air_slot_kinds", []))
            for k, c in sorted(reg.get("creatures", {}).items()):
                if c.get("arch") == "handmade":
                    continue
                if k in air and c.get("arch") != "flyer":
                    warnings.append(f"creature {k} is a {c.get('arch')} but make_rooms.py puts it in air slots (FLYERS)")
                if c.get("shape") == "winged" and c.get("arch") not in ("flyer",):
                    warnings.append(f"creature {k} has a winged body but a {c.get('arch')} behaviour (it walks)")
                if c.get("arch") == "flyer" and air and k not in air:
                    warnings.append(f"creature {k} flies but make_rooms.py puts it in ground slots")
            placed = {}
            for r in reg.get("regions", {}).values():
                for k, n in r.get("enemies", {}).items():
                    placed[k] = placed.get(k, 0) + n
            for k in sorted(code):
                if placed.get(k, 0) <= 3:
                    warnings.append(f"creature {k} is placed only {placed.get(k, 0)} time(s) in all rooms")
            for b in sorted(reg.get("bosses", {})):
                if b not in by_id:
                    errors.append(f"boss script {b} has no bosses.yaml entry")
                elif by_id[b].get("status") != "built":
                    warnings.append(f"boss {b} is built in code but marked {by_id[b].get('status')}")
            for it in sorted(reg.get("items", {})):
                if it not in by_id:
                    errors.append(f"item {it} in ItemCatalog.gd has no entry")
            wm = {row["order"]: row for row in reg.get("world_md_regions", [])}
            for e in entries:
                if e.get("kind") == "region" and e.get("order") in wm:
                    if wm[e["order"]]["en"].lower() != e["name"]["en"].lower():
                        warnings.append(f"region {e['order']}: world.md calls it {wm[e['order']]['en']}, "
                                        f"database {e['name']['en']}")
            for o in sorted(set(wm) - {e.get('order') for e in entries if e.get('kind') == 'region'}):
                errors.append(f"world.md region {o} ({wm[o]['en']}) has no regions.yaml entry")

    counts = {}
    for e in entries:
        counts[e.get("kind")] = counts.get(e.get("kind"), 0) + 1
    print("database:", ", ".join(f"{v} {k}" for k, v in sorted(counts.items())))
    for w in warnings:
        print("WARNING:", w)
    for p in errors:
        print("ERROR:", p)
    print("DESIGN DB OK" if not errors else f"{len(errors)} error(s)")
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
