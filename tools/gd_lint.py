"""Catches GDScript mistakes that broke past PALIMORIA builds, before the cloud build does.

Checks every .gd file under Scripts/, Systems/ and Tests/:
 1. `for x in [...]` over an untyped literal, then `var y := ... x ...` in the loop body
    (Godot: "Cannot infer the type of y because the value doesn't have a set type").
 2. `var y := <untyped array or dictionary element>` such as `var a := arr[0]` when arr is untyped.
 3. `set_anchors_preset(Control.PRESET_FULL_RECT)` without offsets (left controls at size zero).
 4. Sizable gameplay text written straight into on-screen strings instead of Lang.t (warning only).
Run: python3 tools/gd_lint.py   (exit code 1 when an error is found)
"""
import os
import re
import sys

ROOTS = ["Scripts", "Systems", "Tests"]
errors, warnings = [], []


def _at_top_level(code, name):
    """True when name occurs outside any parentheses or brackets in code."""
    depth = 0
    for mt in re.finditer(r"[()\[\]]|\b%s\b" % re.escape(name), code):
        t = mt.group(0)
        if t in "([":
            depth += 1
        elif t in ")]":
            depth -= 1
        elif depth == 0:
            return True
    return False

for root in ROOTS:
    for dirpath, _, files in os.walk(root):
        for fn in files:
            if not fn.endswith(".gd"):
                continue
            path = os.path.join(dirpath, fn)
            lines = open(path, encoding="utf-8").read().split("\n")
            loop_vars = []   # (indent, name) of untyped loop variables
            untyped = set()  # names of untyped arrays/dictionaries declared with plain `var x = [`
            for i, line in enumerate(lines, 1):
                stripped = line.lstrip("\t ")
                indent = len(line) - len(stripped)
                if stripped.startswith("#") or not stripped:
                    continue
                loop_vars = [(d, n) for d, n in loop_vars if indent > d]
                m = re.match(r"for (\w+) in \[", stripped)
                if m:
                    loop_vars.append((indent, m.group(1)))
                m = re.match(r"var (\w+) = [\[{]", stripped)
                if m:
                    untyped.add(m.group(1))
                m = re.match(r"var (\w+) := (.+)", stripped)
                if m:
                    rhs = m.group(2)
                    code = rhs.split("#")[0]
                    if " if " in code and " else " in code:   # a ternary's condition doesn't set the type
                        code = code.split(" if ")[0] + " " + code.split(" else ")[-1]
                    for _, name in loop_vars:
                        # inference fails only when the untyped value sits in the bare expression
                        # (a cast "x as T" or an argument of a typed call/constructor is fine)
                        if " as " in code or not _at_top_level(code, name):
                            continue
                        errors.append(f"{path}:{i}: '{m.group(1)} :=' uses untyped loop variable '{name}'; give the loop a type (for {name}: float in ...) or the var a type")
                        break
                    for name in untyped:
                        if re.match(r"%s\[" % re.escape(name), rhs):
                            errors.append(f"{path}:{i}: '{m.group(1)} :=' reads an element of untyped '{name}'; add a type")
                if "set_anchors_preset(Control.PRESET_FULL_RECT)" in stripped:
                    errors.append(f"{path}:{i}: use set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); without offsets the control can stay at size zero")
                if re.search(r'\.text = "[^"]*[\u0600-\u06FF][^"]*"', stripped) and "Lang." not in stripped:
                    warnings.append(f"{path}:{i}: Arabic text set directly; route it through Lang.t for English")

for w in warnings:
    print("warning:", w)
for e in errors:
    print("ERROR:", e)
print(f"gd_lint: {len(errors)} error(s), {len(warnings)} warning(s)")
sys.exit(1 if errors else 0)
