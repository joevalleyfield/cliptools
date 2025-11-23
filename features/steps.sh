#!/usr/bin/env zsh
set -euo pipefail

# Global test environment
TESTDIR="$(mktemp -d -t cliptools-test.XXXXXX)"
LEDGER="$TESTDIR/session.jsonl"
export CLIPTOOLS_LEDGER="$LEDGER"
CLIPBOARD="$TESTDIR/clipboard.txt"
export CLIPTOOLS_FAKE_CLIPBOARD="$CLIPBOARD"

# Load the plugin so clipfiles/cliprun/cliprender/clipclear are available
source "$(dirname "$0")/../cliptools.plugin.zsh"

ensure_ledger_dir() {
  command mkdir -p "$(command dirname "$LEDGER")"
}

SCENARIO_RESET=0

fail() {
  echo "TEST FAILURE: $*" >&2
  exit 1
}

# -------------------------
# Helpers
# -------------------------

# Trim leading/trailing whitespace (spaces, tabs)
strip_ws() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"   # left trim
  s="${s%"${s##*[![:space:]]}"}"   # right trim
  printf "%s" "$s"
}

clipboard_contents() {
  if [[ -n "${CLIPTOOLS_FAKE_CLIPBOARD:-}" && -f "$CLIPTOOLS_FAKE_CLIPBOARD" ]]; then
    cat "$CLIPTOOLS_FAKE_CLIPBOARD"
  else
    pbpaste
  fi
}

# Extract quoted substring: Given a file "NAME" containing:
extract_quoted() {
  local line="$1"
  # Find the first quote
  line="${line#*\"}"
  # Cut at the next quote
  printf "%s" "${line%%\"*}"
}

# -------------------------
# Given steps
# -------------------------
step_given() {
  local line="$1"

  case "$line" in
    Given\ a\ file\ \"*\"\ containing:* )
      step_given_file "$line"
      ;;
    * )
      fail "Unrecognized Given: $line"
      ;;
  esac
}

step_given_file() {
  local line="$1"
  local filename content raw block
  local sentinel='"""'

  filename="$(extract_quoted "$line")"
  [[ -z "$filename" ]] && fail "Could not extract filename from: $line"

  # Read until we find the triple-quote start line
  while IFS= read -r raw; do
    block="$(strip_ws "$raw")"
    [[ -z "$block" ]] && continue
    break
  done

  [[ "$block" == "$sentinel" ]] || \
    fail "Expected '$sentinel' found '$(printf "%s" "$block")'"

  content=""
  while IFS= read -r raw; do
    block="$(strip_ws "$raw")"
    [[ "$block" == "$sentinel" ]] && break
    content+="$raw"$'\n'
  done

  echo -n "$content" > "$TESTDIR/$filename"
}

# -------------------------
# When steps
# -------------------------
step_when() {
  local line="$1"

  case "$line" in
    When\ I\ run:* )
      step_when_run "$line"
      ;;
    * )
      fail "Unrecognized When: $line"
      ;;
  esac
}

step_when_run() {
  local line="$1"
  local cmd="${line#When I run: }"

  echo "  → Running: $cmd"

  if [[ "${SCENARIO_RESET:-0}" -eq 0 ]]; then
    ensure_ledger_dir
    __clip_reset_ledger
    SCENARIO_RESET=1
  fi

  (
    cd "$TESTDIR" || exit 1
    set +e
    eval "$cmd"
    rc=$?
    set -e
    exit "$rc"
  ) || true
}

# -------------------------
# Then steps
# -------------------------
step_then() {
  local line="$1"

  case "$line" in
    Then\ the\ ledger\ should\ contain*|And\ the\ ledger\ should\ contain* )
      step_then_ledger_contains "$line"
      ;;
    Then\ pbpaste\ should\ contain:\ *|And\ pbpaste\ should\ contain:\ * )
      step_then_pbpaste_block "$line"
      ;;
    Then\ the\ clipboard\ bundle\ should\ show*|And\ the\ clipboard\ bundle\ should\ show* )
      step_then_clipboard_shows "$line"
      ;;
    Then\ pbpaste\ should\ contain*|And\ pbpaste\ should\ contain* )
      step_then_pbpaste_contains "$line"
      ;;
    * )
      fail "Unrecognized Then/And: $line"
      ;;
  esac
}

step_then_ledger_contains() {
  local line="$1"
  local expected count

  # Extract integer after 'contain '
  expected="${line##*contain }"
  expected="${expected%% *}"    # trim any following text

  # Basic validation
  [[ "$expected" =~ '^[0-9]+$' ]] || fail "Invalid count: $expected"

  count="$(wc -l < "$LEDGER" | tr -d '[:space:]')"

  [[ "$count" -eq "$expected" ]] || \
    fail "Ledger has $count entries, expected $expected"
}

step_then_clipboard_shows() {
  local line="$1"
  local needle="${line#*show }"
  clipboard_contents | grep -F "$needle" >/dev/null || fail "Clipboard missing '$needle'"
}

step_then_pbpaste_contains() {
  local line="$1"
  local quoted="${line#*contain }"

  # Remove the surrounding quotes
  quoted="${quoted#\"}"
  quoted="${quoted%\"}"

  clipboard_contents | grep -F "$quoted" >/dev/null || \
    fail "Clipboard missing '$quoted'"
}

step_then_pbpaste_block() {
  local sentinel='"""' raw block content=""
  # read until sentinel line
  while IFS= read -r raw; do
    block="$(strip_ws "$raw")"
    [[ -z "$block" ]] && continue
    break
  done
  [[ "$block" == "$sentinel" ]] || fail "Expected '$sentinel' after pbpaste should contain:"
  while IFS= read -r raw; do
    block="$(strip_ws "$raw")"
    [[ "$block" == "$sentinel" ]] && break
    content+="$raw"$'\n'
  done
  clipboard_contents | grep -F "$content" >/dev/null || fail "Clipboard missing expected block"
}
