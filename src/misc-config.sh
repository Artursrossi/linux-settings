#!/bin/bash

###################################################################################################################################

# Miscellaneous Configuration Script
# Swap memory: 16 GB (swap file on its own btrfs subvolume, mounted on /swap)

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

# Create Swap file (disk partitioning alternative)
# Fedora uses /dev/zram0 by default for swap (compressed RAM). This adds a disk swap file with lower priority (-2),
# so it is only used after zram is full.
# The swap file must live on its own subvolume (not inside the 'root' subvolume): btrfs refuses to snapshot a subvolume
# that contains an active swap file, which would break snapper snapshots of / (backups-config.sh).
SWAP_SIZE="16G"
SWAP_SUBVOL="swap"
SWAP_DIR="/swap"
SWAP_FILE="$SWAP_DIR/swapfile"

if [ "$(findmnt -no FSTYPE /)" != "btrfs" ]; then
  echo "❌ Root filesystem is not btrfs. This script only supports Fedora's default btrfs layout."
  exit 1
fi
BTRFS_UUID="$(findmnt -no UUID /)"

# 1. Create the 'swap' subvolume at the top level of the btrfs filesystem
TOPLEVEL_MNT="$(mktemp -d)"
sudo mount -o subvolid=5 "UUID=$BTRFS_UUID" "$TOPLEVEL_MNT"
if sudo btrfs subvolume show "$TOPLEVEL_MNT/$SWAP_SUBVOL" &>/dev/null; then
  echo "✔️  Subvolume '$SWAP_SUBVOL' already exists. Skipping."
else
  echo "📂 Creating subvolume '$SWAP_SUBVOL'..."
  sudo btrfs subvolume create "$TOPLEVEL_MNT/$SWAP_SUBVOL"
fi
sudo umount "$TOPLEVEL_MNT"
rmdir "$TOPLEVEL_MNT"

# 2. Mount it on /swap (nodatacow is required for swap files on btrfs)
if ! grep -qE "^[^#]*[[:space:]]$SWAP_DIR[[:space:]]" /etc/fstab; then
  echo "🔌 Adding $SWAP_DIR mount to /etc/fstab..."
  sudo cp /etc/fstab "/etc/fstab.backup-$(date +%Y%m%d-%H%M%S)"
  echo "UUID=$BTRFS_UUID $SWAP_DIR btrfs subvol=$SWAP_SUBVOL,nodatacow,noatime 0 0" | sudo tee -a /etc/fstab >/dev/null
  sudo systemctl daemon-reload
fi
sudo mkdir -p "$SWAP_DIR"
if ! findmnt "$SWAP_DIR" &>/dev/null; then
  sudo mount "$SWAP_DIR"
fi

# 3. Create and enable the swap file
if [ -f "$SWAP_FILE" ]; then
  echo "✔️  Swap file $SWAP_FILE already exists. Skipping creation."
else
  echo "📦 Creating $SWAP_SIZE swap file..."
  sudo btrfs filesystem mkswapfile --size "$SWAP_SIZE" "$SWAP_FILE"
  sudo chmod 600 "$SWAP_FILE"
fi

if ! grep -qE "^[^#]*$SWAP_FILE[[:space:]]" /etc/fstab; then
  echo "🔌 Adding swap file to /etc/fstab..."
  sudo cp /etc/fstab "/etc/fstab.backup-$(date +%Y%m%d-%H%M%S)"
  echo "$SWAP_FILE none swap sw,pri=-2 0 0" | sudo tee -a /etc/fstab >/dev/null
  sudo systemctl daemon-reload
fi

if swapon --show=NAME --noheadings | grep -qx "$SWAP_FILE"; then
  echo "✔️  Swap file is already active."
else
  echo "🔌 Activating swap file..."
  sudo swapon --priority -2 "$SWAP_FILE"
fi

# Validate /etc/fstab (a broken fstab can prevent the system from booting)
sudo findmnt --verify --tab-file /etc/fstab

echo ""
swapon --show

###################################################################################################################################

echo "🚀 Done!"
