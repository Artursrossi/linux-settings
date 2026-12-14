#!/bin/bash

###################################################################################################################################

# Install Apps via package manager
# Binaries list:
# - htop
# - gzip
# - net-tools
# - vim
# - blueman
# - nmap
# - telnet
# - gh (GitHub CLI)
# Apps list:
# - Google Chrome
# - Visual Studio Code
# - Docker
# - Node Version Manager
# - Veracrypt
# - KDiskMark
# - Claude Code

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

# Define Packages to install
PACKAGES=(
    htop
    gzip
    net-tools
    vim
    blueman
    nmap
    telnet
    gh
)

###################################################################################################################################

# Install DNF Packages
echo "📦 Installing standard repository packages..."
sudo dnf install -y "${PACKAGES[@]}"

###################################################################################################################################

# Google Chrome
echo "📦  Installing google-chrome-stable..."
# The google-chrome repo is disabled unless Third-Party Repositories were enabled on first boot: enable it explicitly
sudo dnf install -y fedora-workstation-repositories
sudo dnf config-manager setopt google-chrome.enabled=1
sudo dnf install -y google-chrome-stable

###################################################################################################################################

# Visual Studio Code
echo "📦  Installing visual studio code..."
sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
sudo sh -c 'echo -e "[code]\nname=Visual Studio Code\nbaseurl=https://packages.microsoft.com/yumrepos/vscode\nenabled=1\ngpgcheck=1\ngpgkey=https://packages.microsoft.com/keys/microsoft.asc" > /etc/yum.repos.d/vscode.repo'
sudo dnf check-update || true
sudo dnf install -y code

###################################################################################################################################

# Docker
echo "📦  Installing docker..."
sudo dnf config-manager addrepo --overwrite --from-repofile https://download.docker.com/linux/fedora/docker-ce.repo  # --overwrite: re-runs don't fail
sudo dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Start and enable docker service
echo "🔌 Starting up docker..."
sudo systemctl start docker
sudo systemctl enable docker

# Add user to docker group to run docker without sudo
echo "🔌 Adding current user to docker group..."
sudo usermod -aG docker "$USER"
echo "🚪 You may need to log out and log back in for Docker group changes to take effect."

###################################################################################################################################

# Node Version Manager (NVM)
echo "📦  Installing Node Version Manager (NVM)..."
export NVM_DIR="$HOME/.nvm"
if [ -d "$NVM_DIR" ]; then
    echo "✔️  NVM is already installed. Skipping."
else
    # PROFILE=/dev/null: the installer must not edit shell files itself (from this bash script it would pick ~/.bashrc)
    curl -fsSL https://raw.githubusercontent.com/Artursrossi/fork-nvm/master/install.sh | PROFILE=/dev/null bash
    echo "✅ NVM installed."
fi

# Add NVM to ~/.zshrc (only once)
ZSHRC="$HOME/.zshrc"
if grep -qs 'NVM_DIR=' "$ZSHRC"; then
    echo "✔️  NVM is already configured on ~/.zshrc. Skipping."
else
    echo "🔌 Adding NVM to ~/.zshrc..."
    cat >> "$ZSHRC" <<'EOF'

# Node Version Manager (NVM)
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion
EOF
fi

# Load NVM into this script (sourcing ~/.zshrc from bash doesn't work: it's zsh syntax)
# nvm.sh is not written for 'set -e', so disable it while nvm runs
set +e
\. "$NVM_DIR/nvm.sh"

# Install NodeJS and make it the default for new terminals
NODE_VERSION=26
echo "🔌 Installing NodeJS $NODE_VERSION..."
nvm install "$NODE_VERSION" && nvm alias default "$NODE_VERSION"
NVM_STATUS=$?
set -e
if [ "$NVM_STATUS" -ne 0 ]; then
    echo "❌ Failed to install NodeJS $NODE_VERSION with nvm."
    exit 1
fi

###################################################################################################################################

# Veracrypt
# Download RPM package on: https://veracrypt.io/en/Downloads.html
# sudo dnf install fuse fuse-libs
# sudo dnf install veracrypt-*.rpm

###################################################################################################################################

# KDiskMark
echo "⬇️  Installing KDiskMark..."
sudo dnf install -y kdiskmark

###################################################################################################################################

# Claude Code
echo "⬇️  Installing Claude Code..."
curl -fsSL https://claude.ai/install.sh | bash

# Add ~/.local/bin to PATH on ~/.zshrc (only once)
if grep -qs '\.local/bin' "$HOME/.zshrc"; then
    echo "✔️  ~/.local/bin is already on PATH in ~/.zshrc. Skipping."
else
    echo "🔌 Adding ~/.local/bin to PATH in ~/.zshrc..."
    cat >> "$HOME/.zshrc" <<'EOF'

# Local binaries (Claude Code, etc.)
export PATH="$HOME/.local/bin:$PATH"
EOF
fi

###################################################################################################################################

echo "🚀 Done!"