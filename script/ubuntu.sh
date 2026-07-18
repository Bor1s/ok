#!/bin/bash

set -e

PLATFORM="ubuntu"
LOG_FILE="/tmp/ok-install.log"
export PATH="$PATH:$HOME/.local/bin:$HOME/.bun/bin:$HOME/.opencode/bin"

check_and_install() {
  local tool=$1
  local install_cmd=$2

  if command -v "$tool" &>/dev/null; then
    echo "$tool is already installed ... OK"
  else
    echo "Installing $tool..."
    eval "$install_cmd" >>"$LOG_FILE" 2>&1
    echo "$tool ... OK"
  fi
}

install_remote_script() {
  local shell=$1
  local url=$2
  local installer
  shift 2

  installer=$(mktemp)
  if ! curl --proto '=https' --tlsv1.2 -fsSL "$url" -o "$installer" >>"$LOG_FILE" 2>&1; then
    rm -f "$installer"
    return 1
  fi

  if ! "$shell" "$installer" "$@" >>"$LOG_FILE" 2>&1; then
    rm -f "$installer"
    return 1
  fi

  rm -f "$installer"
}

install_herdr() {
  local version="v0.6.2"
  local asset
  local binary

  case "$(uname -m)" in
  x86_64 | amd64) asset="herdr-linux-x86_64" ;;
  aarch64 | arm64) asset="herdr-linux-aarch64" ;;
  *)
    echo "Unsupported architecture for Herdr: $(uname -m)" >&2
    return 1
    ;;
  esac

  binary=$(mktemp)
  if ! curl --proto '=https' --tlsv1.2 -fsSL \
    "https://github.com/ogulcancelik/herdr/releases/download/$version/$asset" \
    -o "$binary" >>"$LOG_FILE" 2>&1; then
    rm -f "$binary"
    return 1
  fi

  mkdir -p "$HOME/.local/bin"
  install -m 0755 "$binary" "$HOME/.local/bin/herdr"
  rm -f "$binary"
}

install_fonts() {
  sudo apt-get install -y fonts-cascadia-code >>"$LOG_FILE" 2>&1
  echo "Cascadia Code font...OK"
}

check_and_install_lazygit() {
  if command -v lazygit &>/dev/null; then
    echo "lazygit is already installed ... OK"
  else
    echo "Installing lazygit..."
    LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | \grep -Po '"tag_name": *"v\K[^"]*') >>"$LOG_FILE" 2>&1
    curl -Lo lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/download/v${LAZYGIT_VERSION}/lazygit_${LAZYGIT_VERSION}_Linux_x86_64.tar.gz" >>"$LOG_FILE" 2>&1
    tar xf lazygit.tar.gz lazygit >>"$LOG_FILE" 2>&1
    sudo install lazygit -D -t /usr/local/bin/ >>"$LOG_FILE" 2>&1
    echo "lazygit ... OK"
  fi
}

check_and_install_ghostty() {
  if command -v ghostty &>/dev/null; then
    echo "ghostty is already installed ... OK"
  else
    echo "Installing ghostty..."
    install_remote_script bash "https://raw.githubusercontent.com/mkasberg/ghostty-ubuntu/1.3.1-0-ppa2/install.sh"
    echo "ghostty ... OK"
  fi
}

# Oh-my-zsh installation
check_and_install_oh_my_zsh() {
  if [ -d "$HOME/.oh-my-zsh" ]; then
    echo "Oh My Zsh is already installed ... OK"
  else
    echo "Oh My Zsh is not installed. Installing..."
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended >>"$LOG_FILE" 2>&1
    echo "Oh My Zsh ... OK"
  fi
}

check_and_install_rust() {
  if command -v rustup &>/dev/null; then
    echo "Rust is already installed ... OK"
  else
    echo "Installing Rust..."
    curl https://sh.rustup.rs -sSf | sh -s -- -y >>"$LOG_FILE" 2>&1
    source "$HOME/.cargo/env"
    echo "Rust ... OK"
  fi
}

copy_if_not_exists() {
  local source=$1
  local target=$2

  # Ensure the parent directory exists
  mkdir -p "$(dirname "$target")" >>"$LOG_FILE" 2>&1

  if [ -e "$target" ]; then
    echo "$target already exists ... OK"
  else
    if [ -d "$source" ]; then
      cp -r "$source" "$target" >>"$LOG_FILE" 2>&1
    else
      cp "$source" "$target" >>"$LOG_FILE" 2>&1
    fi
    echo "$target ... OK"
  fi
}

overwrite_file() {
  local source=$1
  local target=$2

  cp -f "$source" "$target" >>"$LOG_FILE" 2>&1
}

# Update package lists and install prerequisites
sudo apt-get update >>"$LOG_FILE" 2>&1
sudo apt-get upgrade -y >>"$LOG_FILE" 2>&1
sudo apt install -y build-essential unzip >>"$LOG_FILE" 2>&1

# Install tools
check_and_install_lazygit
check_and_install_ghostty
check_and_install "zsh" "sudo apt-get install -y zsh"
check_and_install "starship" "sudo apt-get install -y starship"
check_and_install "fzf" "sudo apt-get install -y fzf"
check_and_install "nvim" "sudo apt-get install -y neovim"
check_and_install "ngrok" "curl -s https://ngrok-agent.s3.amazonaws.com/ngrok.asc | sudo tee /etc/apt/trusted.gpg.d/ngrok.asc >/dev/null && echo \"deb https://ngrok-agent.s3.amazonaws.com buster main\" | sudo tee /etc/apt/sources.list.d/ngrok.list && sudo apt-get update && sudo apt-get install -y ngrok"
check_and_install "bun" "install_remote_script bash \"https://raw.githubusercontent.com/oven-sh/bun/bun-v1.3.14/src/cli/install.sh\" bun-v1.3.14"
check_and_install "herdr" "install_herdr"
check_and_install "opencode" "bun install -g opencode-ai@1.18.3"
check_and_install_oh_my_zsh
check_and_install_rust

install_fonts

# Copy configuration files
#
# Clone repository (if running directly via curl)
REPO_URL="https://github.com/Bor1s/ok.git"
TEMP_DIR=$(mktemp -d) >>"$LOG_FILE" 2>&1
git clone "$REPO_URL" "$TEMP_DIR" >>"$LOG_FILE" 2>&1

# Configuration directories
GHOSTTY_CONFIG_DIR="$HOME/.config/ghostty"
OPENCODE_CONFIG_DIR="$HOME/.config/opencode"
ZSH_CONFIG_FILE="$HOME/.zshrc"
HERDR_CONFIG_DIR="$HOME/.config/herdr"
NEOVIM_CONFIG_DIR="$HOME/.config/nvim"
STARSHIP_CONFIG_FILE="$HOME/.config/starship.toml"

overwrite_file "$TEMP_DIR/platforms/$PLATFORM/terminal/zshrc/.zshrc" "$ZSH_CONFIG_FILE"
copy_if_not_exists "$TEMP_DIR/platforms/$PLATFORM/terminal/ghostty" "$GHOSTTY_CONFIG_DIR"
copy_if_not_exists "$TEMP_DIR/platforms/$PLATFORM/terminal/herdr/config.toml" "$HERDR_CONFIG_DIR/config.toml"
copy_if_not_exists "$TEMP_DIR/platforms/$PLATFORM/terminal/opencode" "$OPENCODE_CONFIG_DIR"
copy_if_not_exists "$TEMP_DIR/platforms/$PLATFORM/terminal/nvim" "$NEOVIM_CONFIG_DIR"
copy_if_not_exists "$TEMP_DIR/platforms/$PLATFORM/terminal/starship/starship.toml" "$STARSHIP_CONFIG_FILE"

# Cleanup tmp directory
rm -rf "$TEMP_DIR" >>"$LOG_FILE" 2>&1
