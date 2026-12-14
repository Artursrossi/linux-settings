#!/bin/bash

###################################################################################################################################

# Gnome Configuration Script
# Icons Theme: Yaru
# Cursor Theme: Yaru
# Legacy Applications Theme: Yaru
# Sounds Theme: Yaru
# Interface Text Font: Ubuntu Regular (12 px)
# Document Text Font: Ubuntu Regular (12 px)
# Monospace Text Font: Ubuntu Mono Regular (14 px)
# Clock: 24-hour format, with weekday and seconds
# Power Saving: Automatic Screen Blank (10 min), Automatic Suspend (1 hour)
# Gnome Extensions:
# - dash-to-dock

###################################################################################################################################

# Stop the script on the first error
set -e

###################################################################################################################################

# Ensure the script is run without sudo privileges
if [ "$EUID" -eq 0 ]; then
  echo "❌ You cannot run this script with sudo privileges."
  exit 1
fi

# Ensure the script is run inside a GNOME session (gsettings/gnome-extensions don't apply from a TTY or SSH)
if [[ "$XDG_CURRENT_DESKTOP" != *GNOME* ]] || [ -z "$DBUS_SESSION_BUS_ADDRESS" ]; then
  echo "❌ Run this script from a terminal inside your GNOME desktop session."
  exit 1
fi

###################################################################################################################################

# Install gnome-tweaks
echo "📦 Installing gnome-tweaks..."
sudo dnf install -y gnome-tweaks

###################################################################################################################################

# Install yaru-theme
echo "📦 Installing yaru-theme..."
sudo dnf install -y yaru-theme

# Apply Yaru themes
echo "🔌 Applying Yaru icons, cursor, legacy applications and sounds themes..."
gsettings set org.gnome.desktop.interface icon-theme 'Yaru'
gsettings set org.gnome.desktop.interface cursor-theme 'Yaru'
gsettings set org.gnome.desktop.interface gtk-theme 'Yaru'
gsettings set org.gnome.desktop.sound theme-name 'Yaru'

###################################################################################################################################

# Install gnome-shell-extension-dash-to-dock
echo "📦 Installing gnome-shell-extension-dash-to-dock..."
sudo dnf install -y gnome-shell-extension-dash-to-dock

# Do NOT copy the extension to ~/.local/share/gnome-shell/extensions/: a local copy takes precedence over the
# system one and is never updated by dnf, so after a Fedora/GNOME upgrade it becomes incompatible and gets disabled.
# Remove a stale local copy left by older versions of this script.
EXTENSION_UUID="dash-to-dock@micxgx.gmail.com"
LOCAL_EXTENSION_DIR="$HOME/.local/share/gnome-shell/extensions/$EXTENSION_UUID"
if [ -d "$LOCAL_EXTENSION_DIR" ]; then
    echo "🧹 Removing stale local copy of dash-to-dock extension..."
    rm -rf "$LOCAL_EXTENSION_DIR"
fi

###################################################################################################################################

# Activate dash-to-dock extension
# gnome-extensions only knows extensions the running shell has scanned (newly installed ones need a re-login on Wayland),
# so fall back to adding it to the enabled-extensions list directly; it loads on next login.
echo "🔌 Activating dash-to-dock extension..."
gsettings set org.gnome.shell disable-user-extensions false  # Global "Extensions" switch must be on
if ! gnome-extensions enable "$EXTENSION_UUID" 2>/dev/null; then
    ENABLED="$(gsettings get org.gnome.shell enabled-extensions)"
    if [[ "$ENABLED" != *"'$EXTENSION_UUID'"* ]]; then
        if [[ "$ENABLED" == "@as []" || "$ENABLED" == "[]" ]]; then
            gsettings set org.gnome.shell enabled-extensions "['$EXTENSION_UUID']"
        else
            gsettings set org.gnome.shell enabled-extensions "${ENABLED%]}, '$EXTENSION_UUID']"
        fi
    fi
    echo "🚪 Log out and log back in to load the dock."
fi

###################################################################################################################################

# Set dark mode
echo "🔌 Setting dark mode..."
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'

# Show Minimize and Maximize buttons on all windows (same as GNOME Tweaks > Windows > Titlebar Buttons)
echo "🔌 Showing minimize and maximize buttons on windows..."
gsettings set org.gnome.desktop.wm.preferences button-layout 'appmenu:minimize,maximize,close'

# Top bar clock: 24-hour format, show weekday and seconds (Settings > System > Date & Time)
echo "🔌 Setting clock to 24-hour format with weekday and seconds..."
gsettings set org.gnome.desktop.interface clock-format '24h'
gsettings set org.gnome.desktop.interface clock-show-weekday true
gsettings set org.gnome.desktop.interface clock-show-seconds true

# Power saving: blank screen after 10 minutes of inactivity (Settings > Power > Automatic Screen Blank)
echo "🔌 Setting automatic screen blank to 10 minutes..."
gsettings set org.gnome.desktop.session idle-delay 600

# Power saving: suspend after 1 hour of inactivity, both plugged in and on battery (Settings > Power > Automatic Suspend)
echo "🔌 Setting automatic suspend to 1 hour..."
gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'suspend'
gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-timeout 3600
gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-battery-type 'suspend'
gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-battery-timeout 3600

# Auto-hide the dock
echo "🔌 Auto-hide the dock (dash-to-dock extension)..."
gsettings set org.gnome.shell.extensions.dash-to-dock autohide true
gsettings set org.gnome.shell.extensions.dash-to-dock dock-fixed false

# Disable panel mode (Dock with 100 screen width)
echo "🔌 Disabling panel mode (dash-to-dock extension)..."
gsettings set org.gnome.shell.extensions.dash-to-dock extend-height false

# Set dock icon size to 40
echo "🔌 Setting dock icon size to 40 (dash-to-dock extension)..."
gsettings set org.gnome.shell.extensions.dash-to-dock dash-max-icon-size 40

# Set dock position to bottom
echo "🔌 Setting dock position to bottom (dash-to-dock extension)..."
gsettings set org.gnome.shell.extensions.dash-to-dock dock-position 'BOTTOM'

# Remove trash from dock
echo "🔌 Removing trash from dock (dash-to-dock extension)..."
gsettings set org.gnome.shell.extensions.dash-to-dock show-trash false

# Enable multiple dots style for running indicators
echo "🔌 Setting multiple dots indicator for running apps (dash-to-dock extension)..."
gsettings set org.gnome.shell.extensions.dash-to-dock running-indicator-style 'DOTS'

###################################################################################################################################

# Ubuntu fonts (not packaged in Fedora repos)
# Source: Google Fonts repository (same files as https://fonts.google.com/specimen/Ubuntu and /specimen/Ubuntu+Mono)
GOOGLE_FONTS_URL="https://raw.githubusercontent.com/google/fonts/main/ufl"

install_font_family() {
    local src_dir="$1" dest_dir="$2"
    shift 2
    if [ -d "$dest_dir" ]; then
        echo "✔️  $(basename "$dest_dir") fonts are already installed. Skipping."
        return
    fi
    echo "⬇️  Downloading $(basename "$dest_dir") fonts..."
    local tmp_dir
    tmp_dir="$(mktemp -d)"
    for font in "$@"; do
        curl -fsSL -o "$tmp_dir/$font" "$GOOGLE_FONTS_URL/$src_dir/$font"
    done
    curl -fsSL -o "$tmp_dir/LICENCE.txt" "$GOOGLE_FONTS_URL/$src_dir/LICENCE.txt"
    sudo mkdir -p "$dest_dir"
    sudo cp "$tmp_dir"/* "$dest_dir/"
    sudo chmod 644 "$dest_dir"/*
    rm -rf "$tmp_dir"
}

install_font_family ubuntu /usr/share/fonts/Ubuntu \
    Ubuntu-Light.ttf Ubuntu-LightItalic.ttf \
    Ubuntu-Regular.ttf Ubuntu-Italic.ttf \
    Ubuntu-Medium.ttf Ubuntu-MediumItalic.ttf \
    Ubuntu-Bold.ttf Ubuntu-BoldItalic.ttf

install_font_family ubuntumono /usr/share/fonts/Ubuntu_Mono \
    UbuntuMono-Regular.ttf UbuntuMono-Italic.ttf \
    UbuntuMono-Bold.ttf UbuntuMono-BoldItalic.ttf

# Update font cache
echo "🔄 Updating font cache..."
sudo fc-cache -f

# Apply fonts
echo "🔌 Setting interface, document and monospace fonts..."
gsettings set org.gnome.desktop.interface font-name 'Ubuntu 12'
gsettings set org.gnome.desktop.interface document-font-name 'Ubuntu 12'
gsettings set org.gnome.desktop.interface monospace-font-name 'Ubuntu Mono 14'

###################################################################################################################################

echo "🚀 Done!"