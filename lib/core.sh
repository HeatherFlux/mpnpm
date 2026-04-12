#!/usr/bin/env bash
# mpnpm core library - shared utilities for output compression
# Philosophy: success = minimal output, failure = actionable output

set -euo pipefail

# Resolve the real path of the mpnpm installation (follows symlinks)
_mp_resolve_real_dir() {
  local source="${BASH_SOURCE[1]}"
  while [[ -L "$source" ]]; do
    local dir
    dir="$(cd -P "$(dirname "$source")" && pwd)"
    source="$(readlink "$source")"
    [[ "$source" != /* ]] && source="$dir/$source"
  done
  echo "$(cd -P "$(dirname "$source")" && pwd)"
}
MPNPM_BIN_DIR="$(_mp_resolve_real_dir)"
MPNPM_LIB_DIR="$(dirname "$MPNPM_BIN_DIR")/lib"

# Colors (only when stdout is a terminal)
if [[ -t 1 ]]; then
  RED='\033[0;31m'
  GREEN='\033[0;32m'
  YELLOW='\033[0;33m'
  DIM='\033[0;2m'
  BOLD='\033[1m'
  RESET='\033[0m'
else
  RED='' GREEN='' YELLOW='' DIM='' BOLD='' RESET=''
fi

# Print a compact status line
mp_ok()    { echo -e "${GREEN}✓${RESET} $*"; }
mp_fail()  { echo -e "${RED}✗${RESET} $*"; }
mp_warn()  { echo -e "${YELLOW}!${RESET} $*"; }
mp_dim()   { echo -e "${DIM}$*${RESET}"; }
mp_bold()  { echo -e "${BOLD}$*${RESET}"; }

# Run a command, capture output, show condensed result
# Usage: mp_run_quiet <label> <command...>
# On success: prints one-line summary
# On failure: prints filtered output + exit code
mp_run_quiet() {
  local label="$1"
  shift

  local tmpfile
  tmpfile=$(mktemp /tmp/mp-output.XXXXXX)
  trap "rm -f '$tmpfile'" RETURN

  local exit_code=0
  "$@" > "$tmpfile" 2>&1 || exit_code=$?

  if [[ $exit_code -eq 0 ]]; then
    local lines
    lines=$(wc -l < "$tmpfile" | tr -d ' ')
    mp_ok "${label} ${DIM}(${lines} lines suppressed)${RESET}"
  else
    mp_fail "${label} (exit ${exit_code})"
    cat "$tmpfile"
  fi

  return $exit_code
}

# Count lines in a string/output
mp_count_lines() {
  echo "$1" | wc -l | tr -d ' '
}

# Detect which package manager the current project uses
mp_detect_pm() {
  if [[ -f "pnpm-lock.yaml" ]]; then
    echo "pnpm"
  elif [[ -f "yarn.lock" ]]; then
    echo "yarn"
  elif [[ -f "bun.lockb" ]] || [[ -f "bun.lock" ]]; then
    echo "bun"
  elif [[ -f "package-lock.json" ]]; then
    echo "npm"
  else
    echo "pnpm"  # default
  fi
}

# Detect test runner from package.json
mp_detect_test_runner() {
  if [[ ! -f "package.json" ]]; then
    echo "unknown"
    return
  fi

  local pkg
  pkg=$(cat package.json)

  if echo "$pkg" | grep -q '"vitest"'; then
    echo "vitest"
  elif echo "$pkg" | grep -q '"jest"'; then
    echo "jest"
  elif echo "$pkg" | grep -q '"mocha"'; then
    echo "mocha"
  else
    echo "unknown"
  fi
}

# Detect linter from package.json / config files
mp_detect_linter() {
  if [[ -f "biome.json" ]] || [[ -f "biome.jsonc" ]]; then
    echo "biome"
  elif [[ -f ".eslintrc" ]] || [[ -f ".eslintrc.js" ]] || [[ -f ".eslintrc.json" ]] || [[ -f ".eslintrc.cjs" ]] || [[ -f "eslint.config.js" ]] || [[ -f "eslint.config.mjs" ]] || [[ -f "eslint.config.cjs" ]]; then
    echo "eslint"
  else
    # Check package.json for eslint config
    if [[ -f "package.json" ]] && grep -q '"eslint"' package.json; then
      echo "eslint"
    else
      echo "unknown"
    fi
  fi
}

# Format a duration from seconds
mp_duration() {
  local seconds=$1
  if (( seconds < 60 )); then
    echo "${seconds}s"
  else
    echo "$((seconds / 60))m $((seconds % 60))s"
  fi
}
