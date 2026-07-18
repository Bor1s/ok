#!/bin/bash

set -e

PLATFORM="darwin"
LOG_FILE="/tmp/ok-install.log"
export PATH="$HOME/.local/bin:$HOME/.bun/bin:$HOME/.opencode/bin:$PATH"

# Source functions
source "$(dirname "${BASH_SOURCE[0]}")/functions/check_and_install.sh"

install_remote_script() {
  local shell=$1
  local url=$2
  local installer

  installer=$(mktemp)
  if ! curl --proto '=https' --tlsv1.2 -fsSL "$url" -o "$installer" >>"$LOG_FILE" 2>&1; then
    rm -f "$installer"
    return 1
  fi

  if ! "$shell" "$installer" >>"$LOG_FILE" 2>&1; then
    rm -f "$installer"
    return 1
  fi

  rm -f "$installer"
}

install_fonts() {
  brew install --cask font-cascadia-code >>"$LOG_FILE" 2>&1
  echo "Cascadia Code font...OK"

  brew install --cask font-jetbrains-mono-nerd-font >>"$LOG_FILE" 2>&1
  echo "JetBrain Mono Nerd font...OK"
}

# Oh-my-zsh is an exception because "omz" commands is a function
# in zsh, it is not a standalone command.
check_and_install_oh_my_zsh() {
  if [ -d "$HOME/.oh-my-zsh" ]; then
    echo "Oh My Zsh is already installed ... OK"
  else
    echo "Installing Oh My Zsh..."
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended >>"$LOG_FILE" 2>&1
    echo "Oh My Zsh ... OK"
  fi
}

check_and_install_rust() {
  if command -v rustup &>/dev/null; then
    echo "Rust is already installed ... OK"
  else
    echo "Installing Rust..."
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y >>"$LOG_FILE" 2>&1
    source "$HOME/.cargo/env" >>"$LOG_FILE" 2>&1
    echo "Rust ... OK"
  fi
}

copy_if_not_exist() {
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

# Check tools for presence and install them if they are missing
check_and_install "brew" '/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
check_and_install "git" "brew install git"
check_and_install "lazygit" "brew install lazygit"
check_and_install "ghostty" "brew install --cask ghostty"
check_and_install "zsh" "brew install zsh"
check_and_install "starship" "brew install starship"
check_and_install "fzf" "brew install fzf"
check_and_install "nvim" "brew install neovim"
check_and_install "ngrok" "brew install ngrok/ngrok/ngrok"
check_and_install "mise" "brew install mise"
check_and_install "bun" "brew install bun"
check_and_install "herdr" "brew install herdr"
check_and_install "opencode" "install_remote_script bash https://opencode.ai/install"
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
ZSH_CONFIG_FILE="$HOME/.zshrc"
HERDR_CONFIG_DIR="$HOME/.config/herdr"
GHOSTTY_CONFIG_DIR="$HOME/.config/ghostty"
OPENCODE_CONFIG_DIR="$HOME/.config/opencode"
NEOVIM_CONFIG_DIR="$HOME/.config/nvim"
STARSHIP_CONFIG_FILE="$HOME/.config/starship.toml"

overwrite_file "$TEMP_DIR/platforms/$PLATFORM/terminal/zshrc/.zshrc" "$ZSH_CONFIG_FILE"
copy_if_not_exist "$TEMP_DIR/platforms/$PLATFORM/terminal/ghostty" "$GHOSTTY_CONFIG_DIR"
copy_if_not_exist "$TEMP_DIR/platforms/$PLATFORM/terminal/herdr/config.toml" "$HERDR_CONFIG_DIR/config.toml"
copy_if_not_exist "$TEMP_DIR/platforms/$PLATFORM/terminal/opencode" "$OPENCODE_CONFIG_DIR"
copy_if_not_exist "$TEMP_DIR/platforms/$PLATFORM/terminal/nvim" "$NEOVIM_CONFIG_DIR"
copy_if_not_exist "$TEMP_DIR/platforms/$PLATFORM/terminal/starship/starship.toml" "$STARSHIP_CONFIG_FILE"

# Cleanup tmp directory
rm -rf "$TEMP_DIR" >>"$LOG_FILE" 2>&1
