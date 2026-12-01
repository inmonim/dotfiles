#!/bin/bash

# Exit immediately if a command exits with a non-zero status
set -e

echo "🚀 Starting Dotfiles Installation..."

# Define directories
DOTFILES_DIR="$HOME/dotfiles"
OMZ_DIR="$HOME/.oh-my-zsh"

# 1. Detect OS and Install System Packages
if [ -f /etc/debian_version ]; then
    echo "📦 Debian/Ubuntu detected. Installing dependencies via apt..."
    sudo apt-get update

    # Add gierens.de repo only if official apt does not provide eza (e.g. older Ubuntu/Debian)
    if ! apt-cache show eza >/dev/null 2>&1; then
        echo "📦 Adding eza repository (gierens.de)..."
        sudo apt-get install -y gpg wget
        sudo mkdir -p /etc/apt/keyrings
        wget -qO- https://raw.githubusercontent.com/eza-community/eza/main/deb.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/gierens.gpg
        echo "deb [signed-by=/etc/apt/keyrings/gierens.gpg] http://deb.gierens.de stable main" | sudo tee /etc/apt/sources.list.d/gierens.list >/dev/null
        sudo chmod 644 /etc/apt/keyrings/gierens.gpg /etc/apt/sources.list.d/gierens.list
        sudo apt-get update
    fi

    # Core shell & rich CLI productivity suite
    APT_PACKAGES=(
        zsh curl wget git tmux unzip tree
        eza bat zoxide fzf ripgrep fd-find
        htop btop ncdu duf
        jq neovim fastfetch tealdeer git-delta lazygit
        lsof iproute2 bind9-dnsutils lm-sensors smartmontools
    )

    # Install only packages available in the current distro's repositories
    INSTALL_LIST=()
    for pkg in "${APT_PACKAGES[@]}"; do
        if apt-cache show "$pkg" >/dev/null 2>&1; then
            INSTALL_LIST+=("$pkg")
        else
            echo "ℹ️  Skipping unavailable package: $pkg"
        fi
    done

    sudo apt-get install -y "${INSTALL_LIST[@]}"

    # Setup standard binary symlinks for Debian/Ubuntu naming differences
    mkdir -p "$HOME/.local/bin"
    if command -v batcat >/dev/null 2>&1 && ! command -v bat >/dev/null 2>&1; then
        ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"
    fi
    if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
        ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
    fi

elif [ "$(uname)" = "Darwin" ]; then
    echo "📦 macOS detected. Checking for Homebrew..."
    if ! command -v brew >/dev/null 2>&1; then
        echo "⚠️ Homebrew not found. Please install it first: https://brew.sh/"
        exit 1
    fi
    echo "Installing dependencies via brew..."
    brew install \
        zsh git tmux tree \
        eza bat zoxide fzf ripgrep fd \
        htop btop ncdu duf \
        jq neovim fastfetch tealdeer git-delta lazygit starship
else
    echo "⚠️ Unsupported OS. Please install zsh, git, tmux, eza, bat, zoxide, fzf, ripgrep, fd, btop, starship manually."
fi

# 2. Install Starship (Linux only, since macOS brew handles it)
if [ "$(uname)" != "Darwin" ]; then
    if ! command -v starship >/dev/null 2>&1 && [ ! -x "$HOME/.local/bin/starship" ]; then
        echo "⭐ Installing Starship prompt to ~/.local/bin..."
        mkdir -p "$HOME/.local/bin"
        curl -sS https://starship.rs/install.sh | sh -s -- -y -b "$HOME/.local/bin"
    else
        echo "✅ Starship is already installed."
    fi
fi

# 3. Install Oh My Zsh
if [ ! -d "$OMZ_DIR" ]; then
    echo "🐚 Installing Oh My Zsh..."
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
else
    echo "✅ Oh My Zsh is already installed."
fi

# 4. Install Oh My Zsh Plugins
ZSH_CUSTOM_DIR="${ZSH_CUSTOM:-$OMZ_DIR/custom}"
mkdir -p "$ZSH_CUSTOM_DIR/plugins"

if [ ! -d "$ZSH_CUSTOM_DIR/plugins/zsh-autosuggestions" ]; then
    echo "🔌 Cloning zsh-autosuggestions..."
    git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM_DIR/plugins/zsh-autosuggestions"
fi

if [ ! -d "$ZSH_CUSTOM_DIR/plugins/zsh-syntax-highlighting" ]; then
    echo "🔌 Cloning zsh-syntax-highlighting..."
    git clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$ZSH_CUSTOM_DIR/plugins/zsh-syntax-highlighting"
fi

# 5. Configure git-delta pager (without touching user.name/email)
if command -v delta >/dev/null 2>&1; then
    echo "🎨 Configuring git-delta for readable diffs..."
    git config --global core.pager delta
    git config --global interactive.diffFilter "delta --color-only"
    git config --global delta.navigate true
    git config --global delta.line-numbers true
    git config --global merge.conflictstyle zdiff3
fi

# 6. Update tldr cache if tealdeer is installed
if command -v tldr >/dev/null 2>&1; then
    echo "📚 Updating tldr cheat-sheet cache..."
    tldr --update >/dev/null 2>&1 || true
fi

# 7. Create Symlinks
echo "🔗 Creating symlinks..."

backup_and_link() {
    local src="$1"
    local dest="$2"
    if [ -f "$dest" ] && [ ! -L "$dest" ]; then
        echo "💾 Backing up existing $dest to ${dest}.backup"
        mv "$dest" "${dest}.backup"
    fi
    ln -sf "$src" "$dest"
}

backup_and_link "$DOTFILES_DIR/zshrc" "$HOME/.zshrc"

mkdir -p "$HOME/.config/tmux"
backup_and_link "$DOTFILES_DIR/tmux.conf" "$HOME/.config/tmux/tmux.conf"
# Remove legacy ~/.tmux.conf symlink if it points to our dotfiles
if [ -L "$HOME/.tmux.conf" ]; then
    rm -f "$HOME/.tmux.conf"
fi

mkdir -p "$HOME/.config"
backup_and_link "$DOTFILES_DIR/starship.toml" "$HOME/.config/starship.toml"

echo "✨ Installation complete!"
echo "👉 Run the following command to switch your shell to zsh:"
echo "   chsh -s \$(which zsh)"
echo "👉 Then restart your terminal or run: exec zsh"
