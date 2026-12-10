#!/bin/bash

###################################################################################################################################

# Terminal Configuration Script
# Shell: Zsh
# Framework: Oh My Zsh [https://github.com/Artursrossi/fork-ohmyzsh]
# Plugins: zsh-autosuggestions, zsh-syntax-highlighting
# Theme: Dracula

###################################################################################################################################

# Stop the script on the first error
set -e

###################################################################################################################################

# Ensure the script is run without sudo privileges
if [ "$EUID" -eq 0 ]; then
  echo "❌ You cannot run this script with sudo privileges."
  exit 1
fi

###################################################################################################################################

ZSH_DIR="$HOME/.oh-my-zsh"
ZSH_CUSTOM_DIR="${ZSH_CUSTOM:-$ZSH_DIR/custom}"
ZSHRC="$HOME/.zshrc"

# Temporary directory for downloads (removed on exit)
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

###################################################################################################################################

# Install Shell
echo "📦 Installing zsh..."
sudo dnf install -y zsh

# Make default shell
chsh -s "$(command -v zsh)" || true

###################################################################################################################################

# Install Framework
echo "📦 Installing ohmyzsh..."
if [ -d "$ZSH_DIR" ]; then
    echo "✔️  Oh My Zsh is already installed. Skipping."
else
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/Artursrossi/fork-ohmyzsh/master/tools/install.sh)" "" --keep-zshrc --unattended
fi

###################################################################################################################################

# Install terminal theme
echo "📦 Installing zsh-dracula-theme..."
git clone --depth 1 https://github.com/Artursrossi/fork-zsh-dracula-theme.git "$TEMP_DIR/fork-zsh-dracula-theme"

echo "🔌 Setting up zsh-dracula-theme..."
cp "$TEMP_DIR/fork-zsh-dracula-theme/dracula.zsh-theme" "$ZSH_DIR/themes/dracula.zsh-theme"
rm -rf "$ZSH_DIR/themes/lib"
cp -r "$TEMP_DIR/fork-zsh-dracula-theme/lib" "$ZSH_DIR/themes/lib"

###################################################################################################################################

# Install Plugins
install_plugin() {
    local name="$1" repo="$2"
    echo "📦 Installing $name..."
    if [ -d "$ZSH_CUSTOM_DIR/plugins/$name" ]; then
        echo "✔️  $name is already installed. Skipping."
    else
        git clone --depth 1 "$repo" "$ZSH_CUSTOM_DIR/plugins/$name"
    fi
}

install_plugin zsh-autosuggestions https://github.com/Artursrossi/fork-zsh-autosuggestions.git
install_plugin zsh-syntax-highlighting https://github.com/Artursrossi/fork-zsh-syntax-highlighting.git

###################################################################################################################################

# Apply Theme && Plugins configurations on ~/.zshrc
echo "🔌 Applying theme and plugins on ~/.zshrc..."

if [ ! -f "$ZSHRC" ]; then
    cp "$ZSH_DIR/templates/zshrc.zsh-template" "$ZSHRC"
fi

# Backup before editing
cp "$ZSHRC" "$ZSHRC.backup-$(date +%Y%m%d-%H%M%S)"

# Replace ZSH_THEME and the plugins=(...) block (single or multi-line).
# If either is missing, insert it before Oh My Zsh is loaded (it must be set before 'source $ZSH/oh-my-zsh.sh').
awk '
    function print_theme()   { print "ZSH_THEME=\"dracula\""; theme_done = 1 }
    function print_plugins() { print "plugins=(\n\tgit\n\tzsh-autosuggestions\n\tzsh-syntax-highlighting\n)"; plugins_done = 1 }

    skipping { if ($0 ~ /\)/) skipping = 0; next }

    /^ZSH_THEME=/ { print_theme(); next }

    /^plugins=\(/ {
        print_plugins()
        if ($0 !~ /\)/) skipping = 1
        next
    }

    /^source .*oh-my-zsh\.sh/ {
        if (!theme_done)   print_theme()
        if (!plugins_done) print_plugins()
    }

    { print }
' "$ZSHRC" > "$TEMP_DIR/zshrc" && cat "$TEMP_DIR/zshrc" > "$ZSHRC"

echo "✅ ~/.zshrc updated (theme: dracula | plugins: git, zsh-autosuggestions, zsh-syntax-highlighting)."
echo "🚪 Open a new terminal (or log out and back in) to use zsh with the new configuration."

###################################################################################################################################

# Apply Dracula color palette on Ptyxis (Fedora's default terminal app, built-in 'dracula' palette)
echo "🔌 Setting Dracula palette on Ptyxis terminal..."
PTYXIS_PROFILE="$(gsettings get org.gnome.Ptyxis default-profile-uuid | tr -d "'")"
if [ -z "$PTYXIS_PROFILE" ]; then
    # Fresh install: Ptyxis creates its profile only on first launch, so create it now
    PTYXIS_PROFILE="$(uuidgen | tr -d '-')"
    gsettings set org.gnome.Ptyxis profile-uuids "['$PTYXIS_PROFILE']"
    gsettings set org.gnome.Ptyxis default-profile-uuid "$PTYXIS_PROFILE"
fi
gsettings set "org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$PTYXIS_PROFILE/" palette 'dracula'

###################################################################################################################################

echo "🚀 Done!"
