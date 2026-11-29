#!/bin/bash

set -euo pipefail

function print_header() {
  echo "============================================="
  echo "$1"
  echo "============================================="
}

# Install or update standalone CLion and GoLand (Linux x86_64).
# Each version goes into its own clean directory under /opt, so nothing is ever
# extracted over an existing install. Re-running when you're current is a no-op.
# Usage: sudo ./install-jetbrains.sh
function install_jetbrains_ide() {
  local code=$1 name=$2 url file dir

  # The JetBrains "latest" link redirects to the versioned tarball;
  # follow it to find out which version that currently is.
  url=$(curl -fsIL -o /dev/null -w '%{url_effective}' \
    "https://download.jetbrains.com/product?code=$code&latest&distribution=linux")
  [ -n "$url" ] || { echo "Could not resolve download URL for $name" >&2; return 1; }

  file=${url##*/}             # CLion-2026.2.2.tar.gz
  dir=/opt/${file%%.tar.gz*}  # /opt/CLion-2026.2.2

  if [ -d "$dir" ]; then
    echo "$name is already up to date ($dir)"
  else
    echo "Installing $name to $dir"
    rm -rf "$dir.partial"
    mkdir -p "$dir.partial"
    if ! curl -fL "$url" | tar -xz -C "$dir.partial" --strip-components=1; then
      rm -rf "$dir.partial"
      echo "Failed to install $name" >&2
      return 1
    fi
    mv "$dir.partial" "$dir"
  fi

  sudo rm -f "/usr/local/bin/$name"
  sudo ln -s "$dir/bin/$name.sh" "/usr/local/bin/$name"
}

print_header "Install packages"
sudo apt update
sudo apt upgrade -y
sudo apt install -y git vim terminator curl gcc build-essential fish btop gnupg \
  software-properties-common libcunit1-dev ripgrep fd-find tree-sitter-cli xclip
echo ""

print_header "Install neovim"
tgz=/tmp/nvim-linux-x86_64.tar.gz
wget -O "$tgz" https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz
sudo rm -rf /opt/nvim-linux-x86_64
sudo tar -C /opt -xzf "$tgz"
sudo ln -sf /opt/nvim-linux-x86_64/bin/nvim /usr/local/bin/nvim
rm -f "$tgz"
echo ""

print_header "Install Terraform"
if [ ! -f /usr/share/keyrings/hashicorp-archive-keyring.gpg ]; then
  wget -O - https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
fi
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(grep -oP '(?<=UBUNTU_CODENAME=).*' /etc/os-release || lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install -y terraform
echo ""

print_header "Install AWS CLI"
if ! command -v aws >/dev/null 2>&1; then
  curl -fsSL https://awscli.amazonaws.com/v2/install.sh | sudo bash -s -- --system
fi
echo ""

print_header "Install chrome"
if dpkg -s google-chrome-stable >/dev/null 2>&1; then
  echo "Chrome is already installed"
else
  deb=/tmp/google-chrome-stable_current_amd64.deb
  wget -O "$deb" https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
  sudo apt install -y "$deb"
  rm -f "$deb"
fi
echo ""

print_header "Install jetbrains"
install_jetbrains_ide CL clion
install_jetbrains_ide GO goland
echo ""

GO_VERSION=1.26.7
GO_DIR=/usr/local/go
print_header "Install go$GO_VERSION"
if [ "$("$GO_DIR/bin/go" version 2>/dev/null | awk '{print $3}')" = "go$GO_VERSION" ]; then
  echo "go$GO_VERSION is already installed"
else
  tgz=/tmp/go$GO_VERSION.linux-amd64.tar.gz
  wget -O "$tgz" "https://go.dev/dl/go$GO_VERSION.linux-amd64.tar.gz"
  sudo rm -rf "$GO_DIR"
  sudo tar -C "$(dirname "$GO_DIR")" -xzf "$tgz"
  rm -f "$tgz"
fi
echo ""

print_header "Set peripherals settings"
gsettings set org.gnome.desktop.peripherals.keyboard repeat-interval 25
gsettings get org.gnome.desktop.peripherals.keyboard repeat-interval
gsettings set org.gnome.desktop.peripherals.keyboard delay 200
gsettings get org.gnome.desktop.peripherals.keyboard delay
gsettings set org.gnome.shell.extensions.dash-to-dock dock-position 'BOTTOM'
gsettings get org.gnome.shell.extensions.dash-to-dock dock-position
gsettings set org.gnome.shell.extensions.dash-to-dock extend-height false
gsettings get org.gnome.shell.extensions.dash-to-dock extend-height
gsettings set org.gnome.shell.extensions.dash-to-dock dock-fixed false
gsettings get org.gnome.shell.extensions.dash-to-dock dock-fixed
echo ""

print_header "Generate ssh key for GitHub authentication"
KEY_PATH="$HOME/.ssh/github_id_ed25519"
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
if [ ! -f "$KEY_PATH" ]; then
  echo "Key not found. Generating ED25519 SSH key..."
  ssh-keygen -t ed25519 -C "gebauer.austin@gmail.com" -f "$KEY_PATH" -N "" -q
  chmod 600 "$KEY_PATH"
  chmod 644 "${KEY_PATH}.pub"

  echo "SSH key successfully generated."
else
  echo "SSH key already exists at $KEY_PATH. Skipping generation."
fi
echo "ACTION: add public key to GitHub \"$(cat ${KEY_PATH}.pub)\""
echo ""
