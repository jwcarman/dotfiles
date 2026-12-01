#!/usr/bin/env bash
#
# Bootstrap / re-sync this machine from the dotfiles repo. Idempotent - re-run
# after pulling changes or after moving the repo directory.
#
#   1. Install Homebrew packages from the Brewfile
#   2. Symlink every file under config/ into ~/.config/ (existing files are
#      backed up to <file>.bak)
#   3. Install mise-managed tools
#   4. Install and load the daily update-tools launchd job

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LABEL="com.jwcarman.update-tools"
PLIST_DEST="$HOME/Library/LaunchAgents/$LABEL.plist"

echo "==> Homebrew bundle"
brew bundle install --file="$REPO_DIR/Brewfile"

echo "==> Linking config/ into ~/.config/"
while IFS= read -r -d '' src; do
  rel="${src#"$REPO_DIR/config/"}"
  dest="$HOME/.config/$rel"
  mkdir -p "$(dirname "$dest")"
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
    echo "    ok      $rel"
    continue
  fi
  if [[ -e "$dest" && ! -L "$dest" ]]; then
    mv "$dest" "$dest.bak"
    echo "    backup  $rel -> $rel.bak"
  fi
  ln -sfn "$src" "$dest"
  echo "    linked  $rel"
done < <(find "$REPO_DIR/config" -type f -print0)

echo "==> mise install"
mise install --yes

echo "==> launchd job $LABEL"
mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
chmod +x "$REPO_DIR/update-tools.sh"
sed -e "s|__REPO_DIR__|$REPO_DIR|g" -e "s|__HOME__|$HOME|g" \
  "$REPO_DIR/launchd/$LABEL.plist" > "$PLIST_DEST"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST_DEST"
echo "    loaded; run now with: launchctl kickstart gui/$(id -u)/$LABEL"

echo "==> Done"
