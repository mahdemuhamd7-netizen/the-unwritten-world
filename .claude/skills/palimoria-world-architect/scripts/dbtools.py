"""Shared loading for the PALIMORIA design database scripts (check_db.py, find_similar.py)."""
import glob
import json
import os
import sys

import yaml

HERE = os.path.dirname(os.path.abspath(__file__))
SKILL = os.path.dirname(HERE)
DEFAULT_ROOT = os.path.abspath(os.path.join(SKILL, "..", "..", ".."))
TAG_FIELDS = ("verbs", "shape", "material", "story")
KINDS = {"region", "character", "enemy_family", "enemy", "boss", "relation", "ability", "weapon",
         "tool", "item", "quest", "secret", "lore", "system", "puzzle", "event", "set_piece",
         "ui_screen"}
STATUSES = {"built", "skeleton", "approved", "proposed", "requested", "retired"}


def load_tags():
    with open(os.path.join(SKILL, "references", "tags.yaml"), encoding="utf-8") as f:
        data = yaml.safe_load(f) or {}
    return {k: set(v or []) for k, v in data.items()}


def load_db(root):
    """Return (entries, problems). Each entry gets `_file`."""
    entries, problems = [], []
    for path in sorted(glob.glob(os.path.join(root, "Docs/Design/db/*.yaml"))):
        rel = os.path.relpath(path, root)
        try:
            data = yaml.safe_load(open(path, encoding="utf-8")) or []
        except yaml.YAMLError as e:
            problems.append(f"{rel}: bad YAML: {e}")
            continue
        if not isinstance(data, list):
            problems.append(f"{rel}: must be a YAML list of entries")
            continue
        for e in data:
            if isinstance(e, dict):
                e["_file"] = rel
                entries.append(e)
            else:
                problems.append(f"{rel}: entry is not a mapping: {e!r}")
    return entries, problems


def load_registry(root):
    path = os.path.join(root, "Docs/Design/registry.generated.json")
    if not os.path.exists(path):
        return None
    return json.load(open(path, encoding="utf-8"))


def region_by_order(entries):
    return {e.get("order"): e.get("id") for e in entries if e.get("kind") == "region"}


def registry_creatures(registry, entries):
    """Creature kinds from the code as pseudo-entries (kind: enemy)."""
    if not registry:
        return []
    by_order = region_by_order(entries)
    family_of = {}
    for e in entries:
        for k in e.get("kinds", []) or []:
            family_of[k] = e
    out = []
    for kid, c in sorted(registry.get("creatures", {}).items()):
        fam = family_of.get(kid, {})
        out.append({
            "id": kid, "kind": "enemy", "name": {"en": kid.replace("_", " ")},
            "region": c.get("region") or by_order.get(c.get("region_order"), "?"),
            "status": "built", "verbs": list(c.get("verbs", [])), "shape": list(c.get("shape_tags", [])),
            "material": list(fam.get("material", []) or []), "story": [],
            "family": fam.get("id"), "_file": "registry: " + c.get("source", ""),
        })
    return out


def check_root(root):
    if not os.path.exists(os.path.join(root, "project.godot")):
        sys.exit(f"not a PALIMORIA checkout: {root} (use --root)")
