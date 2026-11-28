#!/bin/bash

# Define an array of packages to install (one per line, excluding Neovim and fzf which we'll get from GitHub)
packages=(
    ripgrep
    stow
    nnn
    ncdu
    tree
    htop
    btop
    rsync
    git  # Ensure git is installed to clone repositories
    curl # Ensure curl is installed to download scripts
    unzip  # Required for fzf installation
)

# Function to install necessary packages (excluding Neovim and fzf)
install_packages() {
    echo "Installing required packages..."

    # Use sudo to install packages based on the OS
    if [ -f /etc/debian_version ]; then
        sudo apt-get update
        for package in "${packages[@]}" build-essential; do
            sudo apt-get install -y "$package"
        done
    elif [ -f /etc/arch-release ]; then
        sudo pacman -Syu --noconfirm --needed "${packages[@]}" base-devel
    else
        echo "Unsupported OS. Please install packages manually."
    fi
}

# Install the latest stable Neovim from GitHub pre-built binaries
install_neovim() {
    if command -v nvim >/dev/null 2>&1; then
        echo "Neovim already installed ($(command -v nvim)); skipping."
        return
    fi

    echo "Installing Neovim from GitHub pre-built binaries..."

    # Release assets are named per architecture: nvim-linux-x86_64 / nvim-linux-arm64
    local arch
    case "$(uname -m)" in
        x86_64) arch=x86_64 ;;
        aarch64|arm64) arch=arm64 ;;
        *) echo "No pre-built Neovim for $(uname -m); install it manually."; return 1 ;;
    esac
    local name="nvim-linux-${arch}"

    curl -fLO "https://github.com/neovim/neovim/releases/download/stable/${name}.tar.gz" || return 1

    # Extract the tarball
    tar xzf "${name}.tar.gz" || return 1

    # Move the extracted files to /opt/nvim
    sudo mv "$name" /opt/nvim

    # Symlink the nvim binary to /usr/local/bin to make it globally accessible
    sudo ln -sf /opt/nvim/bin/nvim /usr/local/bin/nvim

    # Clean up the downloaded tarball
    rm "${name}.tar.gz"

    echo "Neovim installation complete."
}

# Install fzf from GitHub
install_fzf() {
    if [ -d ~/.fzf ]; then
        echo "fzf already installed (~/.fzf); skipping."
        return
    fi

    echo "Installing fzf from GitHub..."

    # Clone the fzf repository
    git clone --depth 1 https://github.com/junegunn/fzf.git ~/.fzf

    # Generate ~/.fzf.zsh only. --no-update-rc keeps the installer from
    # appending to ~/.zshrc, which is a symlink into this repo.
    ~/.fzf/install --key-bindings --completion --no-update-rc
}

# Stow the dotfiles from ~/zdot
stow_dotfiles() {
    echo "Stowing dotfiles from ~/zdot..."

    # Ensure that the dotfiles directory exists and stow them
    if [ -d ~/zdot ]; then
        cd ~/zdot || exit
        # --no-folding links files, never whole directories: a folded
        # ~/.config would put every app's state (and credentials) inside
        # this public repo's working tree.
        stow --no-folding --target="$HOME" \
            --ignore='^install\.sh$' --ignore='^pi-copy-code' .
        echo "Dotfiles stowed successfully."
    else
        echo "Dotfiles directory ~/zdot not found!"
        exit 1
    fi
}

# Main script execution
install_packages
stow_dotfiles
install_neovim
install_fzf

# zinit, Powerlevel10k and the zsh plugins install themselves the first time
# the stowed ~/.zshrc is loaded; nothing here writes to ~/.zshrc.

echo "Installation complete. Start zsh to finish plugin setup."
