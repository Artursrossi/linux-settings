<h1 align="center">Linux Settings</h1>

## Installation on a new machine

Steps to configure a fresh **Fedora 45 Workstation** installation.

### 1. Install Fedora

- Use the disk layout from [Disk Partitions](#disk-partitions) (btrfs is required).
  > INFO: The `swap` and `snapshots` subvolumes are optional during installation: `src/misc-config.sh` and `src/backups-config.sh` create them if missing.
- On the first boot setup, **enable Third-Party Repositories** (required for Google Chrome and Flathub).

### 2. Update the system and reboot

```sh
sudo dnf upgrade --refresh -y
sudo reboot
```

### 3. Download this repository

```sh
sudo dnf install -y git
git clone https://github.com/Artursrossi/linux-settings.git ~/linux-settings
cd ~/linux-settings
```

### 4. Run the installation script

> ⚠️ Run it from a terminal **inside the GNOME desktop** (not from a TTY or SSH) and **without sudo**. It asks for the sudo password once.

```sh
./install.sh
```

It runs, in order:

1. `src/terminal-config.sh` - Zsh, Oh My Zsh, plugins and theme
2. `src/gnome-config.sh` - Yaru themes, Ubuntu fonts, dark mode and Dash To Dock
3. `src/install-package-manager-apps.sh` - DNF apps, Docker, NVM + NodeJS and Claude Code
4. `src/install-flatpack-apps.sh` - Flatpak apps

When it finishes, **log out and log back in** to apply Zsh as the default shell, the docker group, Dash To Dock and the fonts.

### 5. (Optional) Critical system settings

These change `/etc/fstab`, btrfs subvolumes and GRUB, so they are **not** run by `install.sh`. Review them before running:

```sh
bash src/misc-config.sh      # 16GB swap file on the 'swap' subvolume
bash src/backups-config.sh   # Snapper snapshots + grub-btrfs boot menu
```

> INFO: Both scripts back up `/etc/fstab` (and the grub-btrfs config) before editing them, e.g. `/etc/fstab.backup-20261209-153000`.

### 6. Manual steps

- **Veracrypt**: download the Fedora RPM from [veracrypt.io](https://veracrypt.io/en/Downloads.html) and install it with `sudo dnf install ./veracrypt-*.rpm`.

---

## Operational System Information

### Linux distribution:

<code>❯ Fedora 45 Workstation</code>

### Package manager:

<code>❯ DNF</code>

> INFO: Dandified Yum

### Package format:

<code>❯ RPM (.rpm)</code>

> INFO: Red Hat Package Manager

### Disk Partitions:

```sh
├── EFI /boot/efi (EFI system partition) [1GB]
├── boot /boot (EXT4) [2GB]
└── Artur / (btrfs w/ LUKS2 ENC) [All Free Space]
    ├── top-level no assigned mount point (btrfs subvolume)
    ├── root / (btrfs subvolume)
    ├── home /home (btrfs subvolume)
    ├── log /var/log (btrfs subvolume)
    ├── swap /swap (btrfs subvolume)
    └── snapshots /.snapshots (btrfs subvolume)
```

### Swap Memory

- <code>❯ /dev/zram0 [8GB] (priority 100)</code>
- <code>❯ /swap/swapfile [16GB] (priority -2)</code>

---

## Terminal settings

### Shell:

<code>❯ Zsh</code>

### Framework

<code>❯ Oh my zsh</code>

### Plugins:

- <code>❯ zsh-autosuggestions</code>
- <code>❯ zsh-syntax-highlighting</code>

### Theme:

<code>❯ Dracula</code>

---

## Apps to install via package manager

- <code>❯ htop</code>
- <code>❯ gzip</code>
- <code>❯ net-tools</code>
- <code>❯ vim</code>
- <code>❯ blueman</code>
- <code>❯ nmap</code>
- <code>❯ telnet</code>
- <code>❯ gh (GitHub CLI)</code>
- <code>❯ Google Chrome</code>
- <code>❯ Visual Studio Code</code>
- <code>❯ Docker</code>
- <code>❯ Node Version Manager</code>
- <code>❯ Veracrypt</code>
- <code>❯ KDiskMark</code>
- <code>❯ Claude Code</code>

---

## Apps to install via Flatpak

- <code>❯ pgAdmin4</code>
- <code>❯ NotepadQQ</code>
- <code>❯ Discord</code>
- <code>❯ Brave browser</code>
- <code>❯ Postman</code>
- <code>❯ Bruno (API Client)</code>
- <code>❯ Spotify</code>
- <code>❯ RedisInsight</code>
- <code>❯ MongoDB Compass</code>
- <code>❯ DBeaver Community Edition</code>
- <code>❯ OBS Studio</code>
- <code>❯ Flatseal</code>
- <code>❯ Gradia</code>
- <code>❯ FileZilla</code>
- <code>❯ Any Desk</code>
- <code>❯ Switcheroo</code>
- <code>❯ Obsidian</code>
- <code>❯ Resources</code>
- <code>❯ gThumb</code>
- <code>❯ Draw.io</code>

---

## Gnome settings

### Icons Theme:

<code>❯ Yaru</code>

### Cursor Theme:

<code>❯ Yaru</code>

### Legacy Applications Theme:

<code>❯ Yaru</code>

### System Sound Theme:

<code>❯ Yaru</code>

### Interface Text Font:

<code>❯ Ubuntu Regular (12 px)</code>

### Document Text Font:

<code>❯ Ubuntu Regular (12 px)</code>

### Monospace Text Font:

<code>❯ Ubuntu Mono Regular (14 px)</code>

### Gnome Extensions:

- <code>❯ Dash To Dock</code>

---

## Backups settings (Snapper)

<code>❯ Snapper Cleanup: Enabled</code>

<code>❯ Snapper Timeline: Enabled</code>

### Timeline Snapshots Retention:

- <code>❯ Hourly: 0</code>
- <code>❯ Daily: 5</code>
- <code>❯ Weekly: 3</code>
- <code>❯ Monthly: 2</code>
- <code>❯ Yearly: 0</code>
- <code>❯ Number: 10</code>

---
