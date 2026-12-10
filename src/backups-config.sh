#!/bin/bash

###################################################################################################################################

# Snapper configuration
# Snapshots subvolume: 'snapshots' (top level), mounted on /.snapshots
# Snapper Cleanup: Enabled
# Snapper Timeline: Enabled
# Timeline Snapshots Retention:
# - Hourly: 0
# - Daily: 5
# - Weekly: 3
# - Monthly: 2
# - Yearly: 0
# - Number: 10
# GRUB menu entries for snapshots: grub-btrfs (auto-updated on new snapshots)

###################################################################################################################################

# Stop the script on the first error
set -e

###################################################################################################################################

# Ensure the script is run without sudo privileges
if [ "$EUID" -eq 0 ]; then
  echo "❌ You cannot run this script with sudo privileges."
  exit 1
fi

if [ "$(findmnt -no FSTYPE /)" != "btrfs" ]; then
  echo "❌ Root filesystem is not btrfs. This script only supports Fedora's default btrfs layout."
  exit 1
fi
BTRFS_UUID="$(findmnt -no UUID /)"

###################################################################################################################################

echo "📦  Installing snapper and btrfs-assistant..."
sudo dnf install -y snapper btrfs-assistant

###################################################################################################################################

# Create the snapper configuration for root (/)
# Snapshots are stored on a top-level 'snapshots' subvolume (not nested inside 'root'), so they survive a rollback of root.
SNAPSHOTS_SUBVOL="snapshots"
SNAPSHOTS_DIR="/.snapshots"

if sudo snapper list-configs 2>/dev/null | grep -qE '^root[[:space:]]' || sudo test -f /etc/snapper/configs/root; then
  echo "✔️  Snapper 'root' config already exists. Skipping creation."
elif [ -n "$(sudo ls -A "$SNAPSHOTS_DIR" 2>/dev/null)" ]; then
  # Safety: never unmount/replace a /.snapshots that already holds data
  echo "❌ $SNAPSHOTS_DIR is not empty but no snapper 'root' config exists. Check it manually before running this script."
  exit 1
else
  # 1. Create the 'snapshots' subvolume at the top level of the btrfs filesystem
  TOPLEVEL_MNT="$(mktemp -d)"
  sudo mount -o subvolid=5 "UUID=$BTRFS_UUID" "$TOPLEVEL_MNT"
  if sudo btrfs subvolume show "$TOPLEVEL_MNT/$SNAPSHOTS_SUBVOL" &>/dev/null; then
    echo "✔️  Subvolume '$SNAPSHOTS_SUBVOL' already exists."
  else
    echo "📂 Creating subvolume '$SNAPSHOTS_SUBVOL'..."
    sudo btrfs subvolume create "$TOPLEVEL_MNT/$SNAPSHOTS_SUBVOL"
  fi
  sudo umount "$TOPLEVEL_MNT"
  rmdir "$TOPLEVEL_MNT"

  # 2. Add its mount to /etc/fstab
  if ! grep -qE "^[^#]*[[:space:]]$SNAPSHOTS_DIR[[:space:]]" /etc/fstab; then
    echo "🔌 Adding $SNAPSHOTS_DIR mount to /etc/fstab..."
    sudo cp /etc/fstab "/etc/fstab.backup-$(date +%Y%m%d-%H%M%S)"
    echo "UUID=$BTRFS_UUID $SNAPSHOTS_DIR btrfs subvol=$SNAPSHOTS_SUBVOL,compress=zstd:1,x-systemd.device-timeout=0 0 0" | sudo tee -a /etc/fstab >/dev/null
    sudo systemctl daemon-reload
  fi

  # 3. 'snapper create-config' requires /.snapshots to not exist: unmount it, let snapper create its config
  #    (it creates a nested /.snapshots subvolume), then replace that nested subvolume with the top-level one
  if findmnt "$SNAPSHOTS_DIR" &>/dev/null; then
    sudo umount "$SNAPSHOTS_DIR"
  fi
  if [ -d "$SNAPSHOTS_DIR" ]; then
    sudo rmdir "$SNAPSHOTS_DIR"
  fi

  echo "🔌 Creating snapper 'root' config..."
  sudo snapper -c root create-config /

  sudo btrfs subvolume delete "$SNAPSHOTS_DIR"
  sudo mkdir "$SNAPSHOTS_DIR"
  sudo mount "$SNAPSHOTS_DIR"
  sudo chmod 750 "$SNAPSHOTS_DIR"
fi

# Validate /etc/fstab (a broken fstab can prevent the system from booting)
sudo findmnt --verify --tab-file /etc/fstab

###################################################################################################################################

# Snapper settings: user access, timeline and cleanup retention
echo "🔌 Configuring snapper retention..."
sudo snapper -c root set-config \
  ALLOW_USERS="$USER" SYNC_ACL=yes \
  TIMELINE_CREATE=yes TIMELINE_CLEANUP=yes NUMBER_CLEANUP=yes \
  TIMELINE_LIMIT_HOURLY=0 TIMELINE_LIMIT_DAILY=5 TIMELINE_LIMIT_WEEKLY=3 \
  TIMELINE_LIMIT_MONTHLY=2 TIMELINE_LIMIT_YEARLY=0 \
  NUMBER_LIMIT=10

echo "🔌 Enabling snapper timeline and cleanup timers..."
sudo systemctl enable --now snapper-timeline.timer snapper-cleanup.timer

###################################################################################################################################

# grub-btrfs: adds a "Fedora snapshots" submenu to GRUB to boot into a snapshot
echo "📦  Installing grub-btrfs..."
sudo dnf copr enable -y kylegospo/grub-btrfs
sudo dnf install -y grub-btrfs

# Configure grub-btrfs for Fedora paths (grub2 naming)
GRUB_BTRFS_CONFIG="/etc/default/grub-btrfs/config"
set_grub_btrfs_option() {
  local key="$1" value="$2"
  if sudo grep -qE "^#?[[:space:]]*$key=" "$GRUB_BTRFS_CONFIG"; then
    sudo sed -i -E "s|^#?[[:space:]]*$key=.*|$key=$value|" "$GRUB_BTRFS_CONFIG"
  else
    echo "$key=$value" | sudo tee -a "$GRUB_BTRFS_CONFIG" >/dev/null
  fi
}

echo "🔌 Configuring grub-btrfs..."
sudo cp "$GRUB_BTRFS_CONFIG" "$GRUB_BTRFS_CONFIG.backup-$(date +%Y%m%d-%H%M%S)"
set_grub_btrfs_option GRUB_BTRFS_MKCONFIG "/usr/bin/grub2-mkconfig"
set_grub_btrfs_option GRUB_BTRFS_GRUB_DIRNAME '"/boot/grub2"'
set_grub_btrfs_option GRUB_BTRFS_SCRIPT_CHECK "grub2-script-check"

# Initialize the Snapshot Menu
echo "🔄 Regenerating GRUB menu..."
sudo grub2-mkconfig -o /boot/grub2/grub.cfg

# Keep the snapshots submenu up to date: regenerate it every time /.snapshots changes (new or deleted snapshot)
echo "🔌 Enabling automatic GRUB snapshots menu update (grub-btrfs.path)..."
sudo systemctl enable --now grub-btrfs.path

###################################################################################################################################

echo "🚀 Done!"
