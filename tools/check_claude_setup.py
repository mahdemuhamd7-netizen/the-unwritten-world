"""Checks the PALIMORIA Claude Code setup in .claude/ and CLAUDE.md.

- every skill: SKILL.md with YAML frontmatter, `name` equal to its folder, a description under
  1024 characters, and every file path it mentions exists
- every agent: name, description, tools; every skill it preloads exists
- every command: description; every skill it names exists
- every rule: valid `paths` frontmatter
- CLAUDE.md: every file path and skill/command/agent it names exists
Run: python3 tools/check_claude_setup.py
"""
import glob
import os
import re
import sys

import yaml

problems = []
SKILLS = {os.path.basename(os.path.dirname(p)) for p in glob.glob(".claude/skills/*/SKILL.md")}
AGENTS = {os.path.basename(p)[:-3] for p in glob.glob(".claude/agents/*.md")}
COMMANDS = {os.path.basename(p)[:-3] for p in glob.glob(".claude/commands/*.md")}
PATH_RE = re.compile(r"(?<![\w/.])((?:Docs|Scripts|Systems|Tests|tools|Assets|Resources|\.claude|\.github)/[\w./<>*-]+)")


def front(path):
    text = open(path, encoding="utf-8").read()
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    if not m:
        problems.append(f"{path}: no YAML frontmatter")
        return {}, text
    try:
        return yaml.safe_load(m.group(1)) or {}, text
    except yaml.YAMLError as e:
        problems.append(f"{path}: bad YAML: {e}")
        return {}, text


def check_paths(path, text, base=""):
    for p in PATH_RE.findall(text):
        p = p.rstrip(".,):")
        if "<" in p or "*" in p or p.endswith("/"):
            continue
        cand = [p, os.path.join(base, p)] if base else [p]
        if not any(os.path.exists(c) for c in cand):
            problems.append(f"{path}: mentions {p}, which does not exist")


def check_names(path, text):
    for s in set(re.findall(r"palimoria-[a-z-]+", text)):
        if s not in SKILLS and s not in COMMANDS:
            problems.append(f"{path}: names {s}, which is neither a skill nor a command")


for skill in sorted(SKILLS):
    path = f".claude/skills/{skill}/SKILL.md"
    fm, text = front(path)
    if fm.get("name") != skill:
        problems.append(f"{path}: name '{fm.get('name')}' differs from folder '{skill}'")
    d = fm.get("description", "")
    if not d or len(d) > 1024:
        problems.append(f"{path}: description missing or over 1024 characters ({len(d)})")
    check_paths(path, text, f".claude/skills/{skill}")
    check_names(path, text)

for agent in sorted(AGENTS):
    path = f".claude/agents/{agent}.md"
    fm, text = front(path)
    for key in ("name", "description", "tools"):
        if not fm.get(key):
            problems.append(f"{path}: missing {key}")
    if fm.get("name") != agent:
        problems.append(f"{path}: name '{fm.get('name')}' differs from file name")
    for s in fm.get("skills", []):
        if s not in SKILLS:
            problems.append(f"{path}: preloads unknown skill {s}")
    check_paths(path, text)

for cmd in sorted(COMMANDS):
    path = f".claude/commands/{cmd}.md"
    fm, text = front(path)
    if not fm.get("description"):
        problems.append(f"{path}: missing description")
    check_paths(path, text)
    check_names(path, text)

for rule in glob.glob(".claude/rules/*.md"):
    fm, text = front(rule)
    if not isinstance(fm.get("paths"), list):
        problems.append(f"{rule}: paths must be a list")
    check_paths(rule, text)

text = open("CLAUDE.md", encoding="utf-8").read()
check_paths("CLAUDE.md", text)
check_names("CLAUDE.md", text)
for a in ("art-director", "game-designer", "godot-developer", "qa-tester"):
    if a not in AGENTS:
        problems.append(f"CLAUDE.md: names agent {a}, which does not exist")

print(f"skills: {len(SKILLS)}, agents: {len(AGENTS)}, commands: {len(COMMANDS)}, rules: {len(glob.glob('.claude/rules/*.md'))}")
for p in problems:
    print("PROBLEM:", p)
print("CLAUDE SETUP OK" if not problems else f"{len(problems)} problem(s)")
sys.exit(1 if problems else 0)
