#!/usr/bin/env bash
#
# Unattended developer-tooling update: Homebrew (Brewfile + upgrades) and mise.
# Run daily by launchd (see launchd/com.jwcarman.update-tools.plist); safe to run by hand.
# Each layer runs independently - one failing does not stop the others.
#
# Unattended (no terminal on stdin, as under launchd) it upgrades command-line tools only.
# App (cask) upgrades can need sudo, which cannot ask for a password without a terminal:
# Homebrew then stops half-way, after it has already removed the old app (this is how
# Docker Desktop disappeared on 2026-12-09). Apps that update themselves keep doing so;
# run this script in a terminal to upgrade the rest.
#
# A step fails if its command exits non-zero OR prints an "Error:" line - brew bundle can
# report an error and still exit 0.
#
# Test hooks: UPDATE_TOOLS_PATH_PREFIX is put first on PATH, UPDATE_TOOLS_LOG replaces the
# log file, UPDATE_TOOLS_INTERACTIVE=1 forces the interactive behaviour.

set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="${UPDATE_TOOLS_LOG:-$HOME/Library/Logs/update-tools.log}"
MAX_LOG_BYTES=$((1024 * 1024))

# Decide before stdout/stderr go to the log.
if [[ -n "${UPDATE_TOOLS_INTERACTIVE:-}" || -t 0 ]]; then
  interactive=1
else
  interactive=0
fi

# launchd starts jobs with a minimal PATH.
export PATH="${UPDATE_TOOLS_PATH_PREFIX:+$UPDATE_TOOLS_PATH_PREFIX:}/opt/homebrew/bin:/opt/homebrew/sbin:$HOME/.local/share/mise/shims:/usr/bin:/bin:/usr/sbin:/sbin"
export HOMEBREW_NO_ENV_HINTS=1

# Keep the log from growing without bound.
if [[ -f "$LOG_FILE" ]] && (( $(stat -f%z "$LOG_FILE") > MAX_LOG_BYTES )); then
  mv "$LOG_FILE" "$LOG_FILE.1"
fi
exec >>"$LOG_FILE" 2>&1

failures=()

step() {
  local name="$1"
  shift
  echo "--- $name: $*"
  local output status
  output="$(mktemp)"
  "$@" 2>&1 | tee "$output"
  status=${PIPESTATUS[0]}
  if (( status != 0 )) || grep -q '^Error:' "$output"; then
    echo "!!! $name failed"
    failures+=("$name")
  fi
  rm -f "$output"
}

mode=unattended
(( interactive )) && mode=interactive
echo
echo "===== update-tools $(date '+%Y-%m-%d %H:%M:%S') ($mode) ====="

step "brew update"  brew update
step "brew bundle"  brew bundle install --no-upgrade --file="$REPO_DIR/Brewfile"
if (( interactive )); then
  step "brew upgrade" brew upgrade
else
  step "brew upgrade" brew upgrade --formula
  echo "--- apps skipped: unattended runs cannot answer sudo; run update-tools.sh in a terminal to upgrade them"
fi
step "brew cleanup" brew cleanup

step "mise upgrade" mise upgrade --yes
step "mise prune"   mise prune --yes

if (( ${#failures[@]} == 0 )); then
  echo "===== done: all steps succeeded ====="
  osascript -e 'display notification "All tooling up to date." with title "update-tools"'
else
  echo "===== done: failed: ${failures[*]} ====="
  osascript -e "display notification \"Failed: ${failures[*]} - see ~/Library/Logs/update-tools.log\" with title \"update-tools\""
  exit 1
fi
