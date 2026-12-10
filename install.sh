#!/bin/bash

###################################################################################################################################

# Main installation script: runs every automated script on src/ in order.
# Not automated on purpose (critical system changes, run them manually and review first):
# - src/misc-config.sh     (swap file + /etc/fstab)
# - src/backups-config.sh  (snapper + grub-btrfs)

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

# Always run from the repository root, so src/ paths work from any current directory
cd "$(dirname "$(realpath "$0")")"

###################################################################################################################################

# Define the order of scripts to execute
# Order matters: terminal-config.sh creates ~/.zshrc (Oh My Zsh) before install-package-manager-apps.sh adds NVM to it
SCRIPTS=(
  "src/terminal-config.sh"
  "src/gnome-config.sh"
  "src/install-package-manager-apps.sh"
  "src/install-flatpack-apps.sh"
)

# Fail early if any script is missing
for SCRIPT in "${SCRIPTS[@]}"; do
  if [ ! -f "$SCRIPT" ]; then
    echo "❌ Script $SCRIPT not found."
    exit 1
  fi
done

###################################################################################################################################

# Ask for the sudo password once and keep it alive until this script ends
# (otherwise sudo asks again after 5 minutes, in the middle of long dnf/flatpak installs)
echo "🔑 Asking for sudo password..."
sudo -v
while true; do sudo -n true; sleep 60; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &
SUDO_KEEPALIVE_PID=$!
trap 'kill "$SUDO_KEEPALIVE_PID" 2>/dev/null' EXIT

###################################################################################################################################

# Execute each script in the defined order
for SCRIPT in "${SCRIPTS[@]}"; do
  echo ""
  echo "==================================================================================================================================="
  echo "🚀 Executing $SCRIPT..."
  echo "==================================================================================================================================="
  bash "$SCRIPT" || {
    echo "❌ Error occurred while executing $SCRIPT. Exiting."
    exit 1
  }
done

###################################################################################################################################

echo ""
echo "✅ All scripts executed successfully!"
echo ""
echo "📝 Not automated (run manually if needed, after reviewing them):"
echo "   - bash src/misc-config.sh      (16 GB swap file)"
echo "   - bash src/backups-config.sh   (snapper + grub-btrfs snapshots)"
echo ""
echo "🚪 Log out and log back in to apply: zsh as default shell, docker group, dash-to-dock and fonts."
