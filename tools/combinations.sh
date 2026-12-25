#!/usr/bin/env bash
# Runs adv_dex/tests/drivers/combinations.lua with the eleven sets of
# docs/dev/split-plan.md: the pack with its five mods, each one alone, and the
# five minus one.  Fails if any set does.
#
#   VERSION=emerald EMERALD_ROM=<path> tools/combinations.sh
#
# Environment: tools/driver.sh's, but DRIVER_MODS, which it sets.  LOG_DIR
# keeps each run's output (default a temporary folder, named at the end).
set -uo pipefail
cd "$(dirname "$0")/.."
MEMBERS=(adv_wild adv_dexnav adv_pokedex adv_shiny adv_evos)
LOG_DIR="${LOG_DIR:-$(mktemp -d)}"
mkdir -p "$LOG_DIR"
failed=0

run_set() {  # <name> <id>...
  local name="$1" log="$LOG_DIR/${VERSION:-emerald}-$1.log"
  shift
  local result=ok
  DRIVER_MODS="$*" tools/driver.sh adv_dex/tests/drivers/combinations.lua >"$log" 2>&1 || result=FAIL
  [ "$result" = ok ] || failed=$((failed + 1))
  echo "$result $name: $(grep 'checks passed' "$log" | tail -1)"
  grep '^FAIL' "$log"
}

run_set pack adv_dex "${MEMBERS[@]}"
for id in "${MEMBERS[@]}"; do run_set "only-$id" "$id"; done
for id in "${MEMBERS[@]}"; do
  rest=()
  for other in "${MEMBERS[@]}"; do [ "$other" = "$id" ] || rest+=("$other"); done
  run_set "without-$id" "${rest[@]}"
done
echo "$((11 - failed))/11 sets passed; logs in $LOG_DIR"
[ "$failed" = 0 ]
