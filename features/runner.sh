#!/usr/bin/env bash
set -euo pipefail

# Cucumber-like bootstrapping -----------------------------------------------

# Load environment hooks (optional)
if [[ -f "$(dirname "$0")/support/env.sh" ]]; then
  source "$(dirname "$0")/support/env.sh"
fi

# Load step definitions
source "$(dirname "$0")/steps.sh"

# ---------------------------------------------------------------------------

run_feature() {
  local feature="$1"
  local line

  echo "=== Running feature: ${feature##*/} ==="

  while IFS= read -r line || [[ -n "$line" ]]; do
    # Trim leading whitespace
    line="${line#"${line%%[![:space:]]*}"}"

    # Skip blanks + comments
    [[ -z "$line" ]] && continue
    [[ "$line" == \#* ]] && continue

    case "$line" in
      Feature:* )
        echo "  $line"
        ;;
      Scenario:* )
        SCENARIO_RESET=0
        echo "  $line"
        ;;
      Given* )
        step_given "$line"
        ;;
      When* )
        step_when "$line"
        ;;
      Then*|And* )
        step_then "$line"
        ;;
      * )
        echo "!! Unrecognized step: $line"
        exit 1
        ;;
    esac
  done < "$feature"

  echo "--- Passed: ${feature##*/} ---"
  echo
}

# Run all or selected feature files --------------------------------------------
root="$(dirname "$0")"

if [[ $# -gt 0 ]]; then
  # Run only the features explicitly provided
  for feat in "$@"; do
    [[ -f "$feat" ]] || fail "Feature file not found: $feat"
    run_feature "$feat"
  done
else
  # Auto-discover all .feature files
  for feat in "$root"/*.feature; do
    [[ -f "$feat" ]] && run_feature "$feat"
  done
fi

echo "ALL FEATURES PASSED"
