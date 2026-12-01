#!/usr/bin/env bash
#
# Unattended developer-tooling update: Homebrew (Brewfile + upgrades) and mise.
# Run daily by launchd (see launchd/com.jwcarman.update-tools.plist); safe to run by hand.
# Each layer runs independently - one failing does not stop the others.

set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$HOME/Library/Logs/update-tools.log"
MAX_LOG_BYTES=$((1024 * 1024))

# launchd starts jobs with a minimal PATH.
export PATH="/opt/homebrew/bin:/opt/homebrew/sbin:$HOME/.local/share/mise/shims:/usr/bin:/bin:/usr/sbin:/sbin"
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
  if ! "$@"; then
    echo "!!! $name failed"
    failures+=("$name")
  fi
}

echo
echo "===== update-tools $(date '+%Y-%m-%d %H:%M:%S') ====="

step "brew update"  brew update
step "brew bundle"  brew bundle install --file="$REPO_DIR/Brewfile"
step "brew upgrade" brew upgrade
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
