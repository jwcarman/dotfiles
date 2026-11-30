# =============================================================================
# Version Control
# =============================================================================

# Distributed version control system
brew "git"

# =============================================================================
# Development Tools & Languages
# =============================================================================

# Polyglot tool/runtime version manager - owns language runtimes (Java, Node,
# Python, Go), build tools (Maven, Gradle), most CLIs (gh, jq, aws, az,
# httpie, kubectl, actionlint) and most language servers
# (see ~/.config/mise/config.toml)
brew "mise"

# Python package/project manager. Stays in Homebrew (not mise) so MCP servers
# launched outside an interactive shell can find uvx on a fixed PATH.
brew "uv"

# GNU Privacy Guard - encryption and signing tool
brew "gnupg"

# macOS passphrase dialog for GnuPG (commit/release signing)
brew "pinentry-mac"

# =============================================================================
# Language Servers (LSP) - code intelligence for Claude Code and editors
# (pyright, typescript-language-server and gopls are managed by mise)
# =============================================================================

# Eclipse JDT Language Server - Java. Stays in Homebrew: mise's registry has no
# jdtls, and Eclipse ships it from download.eclipse.org, not GitHub releases.
brew "jdtls"

# JetBrains Kotlin language server
cask "kotlin-lsp"

# =============================================================================
# Containerization & Virtualization
# =============================================================================

# Docker Desktop - containerization platform
cask "docker-desktop"

# =============================================================================
# Terminal & Shell
# =============================================================================

# Modern terminal emulator for macOS with advanced features
cask "iterm2"

# Fast, GPU-accelerated native terminal (bundles JetBrains Mono + Nerd Font symbols)
cask "ghostty"

# Fast, customizable cross-shell prompt
brew "starship"

# JetBrains Mono with Nerd Font glyphs - terminal font for iTerm2 / starship icons
cask "font-jetbrains-mono-nerd-font"

# =============================================================================
# Applications
# =============================================================================

# Google Chrome web browser
cask "google-chrome"

# JetBrains Toolbox - installs and updates IntelliJ IDEA and other JetBrains IDEs
cask "jetbrains-toolbox"
