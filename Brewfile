# =============================================================================
# Version Control
# =============================================================================

# Distributed version control system
brew "git"

# =============================================================================
# Development Tools & Languages
# =============================================================================

# Polyglot tool/runtime version manager - owns language runtimes (Java, Node,
# Python, Go), build tools (Maven, Gradle), most CLIs (gh, jq, uv, aws, az,
# httpie, kubectl, actionlint) and most language servers
# (see config/mise/config.toml, linked to ~/.config/mise/config.toml)
brew "mise"

# GNU Privacy Guard - encryption and signing tool
brew "gnupg"

# macOS passphrase dialog for GnuPG (commit/release signing)
brew "pinentry-mac"

# Shell script linter and test runner - for the scripts in home/.local/bin
brew "shellcheck"
brew "bats-core"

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

# Fast, GPU-accelerated native terminal (bundles JetBrains Mono + Nerd Font symbols)
cask "ghostty"

# Fast, customizable cross-shell prompt
brew "starship"

# JetBrains Mono with Nerd Font glyphs - starship icons in apps other than
# Ghostty (which bundles its own copy), e.g. the IntelliJ terminal
cask "font-jetbrains-mono-nerd-font"

# =============================================================================
# Applications
# =============================================================================

# Google Chrome web browser
cask "google-chrome"

# JetBrains Toolbox - installs and updates IntelliJ IDEA and other JetBrains IDEs
cask "jetbrains-toolbox"
