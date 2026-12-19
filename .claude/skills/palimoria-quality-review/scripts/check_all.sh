#!/usr/bin/env bash
# PALIMORIA local checks. Run from anywhere inside the project.
# Exit code is non-zero when any check fails.
set -u
cd "$(git rev-parse --show-toplevel 2>/dev/null || dirname "$0"/../../../..)"
fail=0
run() {
  echo "== $1"
  shift
  if ! "$@"; then echo "!! FAILED: $*"; fail=1; fi
}
run "GDScript lint" python3 tools/gd_lint.py
run "Room generator (links, overlaps, duplicates)" python3 tools/make_rooms.py
run "Rooms crossable with real jump numbers" python3 tools/check_reach.py
run "Climbing shafts" bash -c 'python3 tools/check_climbs.py | tail -1 | grep -q "ALL CLIMBS OK" && echo "ALL CLIMBS OK"'
echo "== Changed since last commit"
git status --short | head -40
if [ "$fail" -ne 0 ]; then echo "SOME CHECKS FAILED"; exit 1; fi
echo "ALL LOCAL CHECKS PASSED (the cloud build still has to run: import, tests, smoke, screenshots, APK)"
