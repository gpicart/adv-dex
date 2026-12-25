#!/usr/bin/env bash
# The story bot: plays a game's story by itself, on foot, from NEW GAME to
# the Hall of Fame, with the mods installed, and reports each stop.
# Development only; docs/dev/story-bot-plan.md says what it is for.
#
#   EMERALD_ROM=<path> tools/story/run.sh [<extra mod folder>...]
#
# It is tools/driver.sh with the bot as its driver: every mod of this
# repository goes in, and the extra folders (the other repositories' mods).
#
# Environment: tools/driver.sh's (DRIVER_MODS=none plays without mods), and
#   STORY_FROM   the stop to start at, from the save the one before it left
#                (default the opening, a new game).  A wrong name lists them.
#   STORY_TO     the last stop (default the end of the story).
#   STORY_OUT    where report.md, the pictures and the saves go (default
#                /tmp/adv-story/<game>).  A run that starts halfway needs the
#                same folder as the one it goes on from.
#   STORY_LIMIT  seconds before a run is stopped (default 1800).
#   STORY_DATE   the clock's date (default 2026-01-15T12:00:00), the same
#                each run so that two runs can be compared.
#
# Exit 0 when the last stop was reached and no check failed.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
VERSION="${VERSION:-emerald}"
[ -f "$ROOT/tools/story/$VERSION.lua" ] || { echo "no story for $VERSION yet" >&2; exit 2; }

OUT="${STORY_OUT:-/tmp/adv-story/$VERSION}"
mkdir -p "$OUT/saves"
OUT="$(cd "$OUT" && pwd)"
export VERSION SHOT_DIR="$OUT" EM_STORY_CKPT="$OUT/saves"
export DRIVER_SPEED="${DRIVER_SPEED:-60}"
export POKEPORT_RTC="${STORY_DATE:-2026-01-15T12:00:00}"

result=0
timeout "${STORY_LIMIT:-1800}" "$ROOT/tools/driver.sh" "$ROOT/tools/story/main.lua" "$@" >"$OUT/log.txt" 2>&1 || result=$?
grep -a -e '^\[story\]' -e '^mods installed' -e '^error' -e '^no ' "$OUT/log.txt" || tail -20 "$OUT/log.txt"
[ "$result" != 124 ] || echo "stopped after ${STORY_LIMIT:-1800} s"
echo "report: $OUT/report.md   log: $OUT/log.txt"
exit "$result"
