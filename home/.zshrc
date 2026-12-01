# zsh config - linked to ~/.zshrc by install.sh. Prompt is starship, not an
# Oh My Zsh theme. Options: https://github.com/ohmyzsh/ohmyzsh/wiki/Settings

export ZSH="$HOME/.oh-my-zsh"

# Oh My Zsh plugins ($ZSH/plugins). Add wisely - each one costs startup time.
# history-substring-search must come after zsh-syntax-highlighting.
plugins=(
  # Version control
  git gh
  # Build tools / package managers
  mvn gradle npm uv
  # Containers / cloud
  docker docker-compose kubectl aws azure
  # Tooling
  mise httpie brew macos
  # Shell quality of life
  sudo z colored-man-pages
  zsh-autosuggestions zsh-syntax-highlighting history-substring-search
)

# PATH additions (must come before oh-my-zsh so the mise plugin's activation
# takes precedence)
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/.opencode/bin:$PATH"
# Added by LM Studio CLI (lms)
export PATH="$PATH:$HOME/.lmstudio/bin"

source "$ZSH/oh-my-zsh.sh"

eval "$(starship init zsh)"
