#!/usr/bin/env bash
#
# Bootstrap / re-sync this machine from the dotfiles repo. Idempotent - re-run
# after pulling changes or after moving the repo directory.
#
#   1. Install Homebrew packages from the Brewfile
#   2. Install Oh My Zsh if missing
#   3. Symlink every file under config/ into ~/.config/ and under home/ into ~/
#      (existing files are backed up to <file>.bak)
#   4. Install mise-managed tools
#   5. Install and load the daily update-tools launchd job

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LABEL="com.jwcarman.update-tools"
PLIST_DEST="$HOME/Library/LaunchAgents/$LABEL.plist"

echo "==> Homebrew bundle"
brew bundle install --file="$REPO_DIR/Brewfile"

echo "==> Oh My Zsh"
if [[ -d "$HOME/.oh-my-zsh" ]]; then
  echo "    ok      already installed"
else
  git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
fi

# link_tree <repo subdir> <destination dir>: symlink every file under the
# subdir into the destination, preserving relative paths.
link_tree() {
  local src_root="$REPO_DIR/$1" dest_root="$2" src rel dest
  echo "==> Linking $1/ into $dest_root/"
  while IFS= read -r -d '' src; do
    rel="${src#"$src_root/"}"
    dest="$dest_root/$rel"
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
  done < <(find "$src_root" -type f -print0)
}

link_tree config "$HOME/.config"
link_tree home "$HOME"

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
