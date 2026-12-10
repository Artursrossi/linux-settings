#!/bin/bash

###################################################################################################################################

# Install Apps using Flatpak
# List of Flatpak apps to install
# - pgAdmin4
# - NotepadQQ
# - Discord
# - Brave Browser
# - Postman
# - Bruno (API Client)
# - Spotify
# - RedisInsight
# - MongoDB Compass
# - DBeaver Community Edition
# - OBS Studio
# - Flatseal (Manage flatpak apps permissions)
# - Gradia (Screenshot tool)
# - FileZilla
# - AnyDesk
# - Switcheroo
# - Obsidian
# - Resources
# - gThumb (Image viewer and organizer for HEIC format)
# - Draw.io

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

# Define Apps origin from Flathub
FLATPAK_APPS=(
    org.pgadmin.pgadmin4
    com.notepadqq.Notepadqq
    com.discordapp.Discord
    com.brave.Browser
    com.getpostman.Postman
    com.usebruno.Bruno
    com.spotify.Client
    com.redis.RedisInsight
    com.mongodb.Compass
    io.dbeaver.DBeaverCommunity
    com.obsproject.Studio
    com.github.tchx84.Flatseal
    be.alexandervanhee.gradia
    org.filezillaproject.Filezilla
    com.anydesk.Anydesk
    io.gitlab.adhami3310.Converter
    md.obsidian.Obsidian
    net.nokyan.Resources
    org.gnome.gThumb
    com.jgraph.drawio.desktop
)

###################################################################################################################################

# Add Flathub repository if not already added
echo "🔄 Updating flathub..."
sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
# On a fresh Fedora install Flathub can exist but be disabled (third-party repos off): --if-not-exists won't fix that
sudo flatpak remote-modify --enable flathub

###################################################################################################################################

# Install Flatpak Apps
echo "📦 Installing Flatpak apps..."
sudo flatpak install -y flathub "${FLATPAK_APPS[@]}"

###################################################################################################################################

echo "🚀 Done!"