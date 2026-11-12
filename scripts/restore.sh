#!/usr/bin/env bash
# ==============================================================================
# restore.sh - Restore configuration settings, dotfiles, and packages
# ==============================================================================
set -euo pipefail

DOTFILES_DIR="${HOME}/dotfiles"

echo "🚀 Starting system restore / configuration setup..."

# ---------------------------------------------------------
# 1. Helper function for symlinking with backup of old files
# ---------------------------------------------------------
link_config() {
    local src="$1"
    local dest="$2"

    if [ ! -e "$src" ]; then
        return 0
    fi

    mkdir -p "$(dirname "$dest")"

    if [ -e "$dest" ] || [ -L "$dest" ]; then
        if [ "$(readlink -f "$dest" 2>/dev/null)" = "$(readlink -f "$src")" ]; then
            echo "  ✔ Already linked: $dest"
            return 0
        fi
        echo "  ⚠ Backing up existing $dest to ${dest}.bak"
        mv "$dest" "${dest}.bak"
    fi

    ln -sfn "$src" "$dest"
    echo "  ✔ Linked: $dest -> $src"
}

# ---------------------------------------------------------
# 2. Package Installation (Optional Prompt)
# ---------------------------------------------------------
if command -v pacman >/dev/null 2>&1; then
    read -rp "📦 Do you want to install missing pacman packages from backup? [y/N]: " install_pkgs || install_pkgs="n"
    if [[ "$install_pkgs" =~ ^[Yy]$ ]]; then
        if [ -f "${DOTFILES_DIR}/packages/pacman_explicit.txt" ]; then
            echo "📦 Installing official packages..."
            sudo pacman -S --needed - < "${DOTFILES_DIR}/packages/pacman_explicit.txt" || true
        fi

        if [ -f "${DOTFILES_DIR}/packages/aur_explicit.txt" ]; then
            if command -v yay >/dev/null 2>&1; then
                echo "📦 Installing AUR packages with yay..."
                yay -S --needed - < "${DOTFILES_DIR}/packages/aur_explicit.txt" || true
            elif command -v paru >/dev/null 2>&1; then
                echo "📦 Installing AUR packages with paru..."
                paru -S --needed - < "${DOTFILES_DIR}/packages/aur_explicit.txt" || true
            else
                echo "  ⚠ yay/paru not found. Skipping AUR packages. You can install yay first."
            fi
        fi
    fi
fi

# Flatpak packages
if command -v flatpak >/dev/null 2>&1 && [ -f "${DOTFILES_DIR}/packages/flatpak_apps.txt" ]; then
    read -rp "📦 Do you want to install Flatpak apps? [y/N]: " install_flatpaks || install_flatpaks="n"
    if [[ "$install_flatpaks" =~ ^[Yy]$ ]]; then
        while IFS= read -r app; do
            [ -n "$app" ] && flatpak install -y flathub "$app" || true
        done < "${DOTFILES_DIR}/packages/flatpak_apps.txt"
    fi
fi

# VS Code Extensions
if command -v code >/dev/null 2>&1 && [ -f "${DOTFILES_DIR}/packages/vscode_extensions.txt" ]; then
    read -rp "📦 Do you want to install VS Code extensions? [y/N]: " install_exts || install_exts="n"
    if [[ "$install_exts" =~ ^[Yy]$ ]]; then
        while IFS= read -r ext; do
            [ -n "$ext" ] && code --install-extension "$ext" --force || true
        done < "${DOTFILES_DIR}/packages/vscode_extensions.txt"
    fi
fi

# ---------------------------------------------------------
# 3. Link Configs into Place
# ---------------------------------------------------------
echo "🔗 Linking configuration files..."

# Shell configs
[ -f "${DOTFILES_DIR}/zsh/.zshrc" ] && link_config "${DOTFILES_DIR}/zsh/.zshrc" "${HOME}/.zshrc"
[ -f "${DOTFILES_DIR}/.bashrc" ] && link_config "${DOTFILES_DIR}/.bashrc" "${HOME}/.bashrc"
[ -f "${DOTFILES_DIR}/.p10k.zsh" ] && link_config "${DOTFILES_DIR}/.p10k.zsh" "${HOME}/.p10k.zsh"
[ -f "${DOTFILES_DIR}/.gitconfig" ] && link_config "${DOTFILES_DIR}/.gitconfig" "${HOME}/.gitconfig"

# .config directories
[ -d "${DOTFILES_DIR}/nvim" ] && link_config "${DOTFILES_DIR}/nvim" "${HOME}/.config/nvim"
[ -d "${DOTFILES_DIR}/tmux" ] && link_config "${DOTFILES_DIR}/tmux" "${HOME}/.config/tmux"
[ -d "${DOTFILES_DIR}/kitty" ] && link_config "${DOTFILES_DIR}/kitty" "${HOME}/.config/kitty"
[ -d "${DOTFILES_DIR}/yazi" ] && link_config "${DOTFILES_DIR}/yazi" "${HOME}/.config/yazi"
[ -d "${DOTFILES_DIR}/lazygit" ] && link_config "${DOTFILES_DIR}/lazygit" "${HOME}/.config/lazygit"
[ -d "${DOTFILES_DIR}/fastfetch" ] && link_config "${DOTFILES_DIR}/fastfetch" "${HOME}/.config/fastfetch"
[ -d "${DOTFILES_DIR}/btop" ] && link_config "${DOTFILES_DIR}/btop" "${HOME}/.config/btop"
[ -d "${DOTFILES_DIR}/alacritty" ] && link_config "${DOTFILES_DIR}/alacritty" "${HOME}/.config/alacritty"
[ -d "${DOTFILES_DIR}/rofi" ] && link_config "${DOTFILES_DIR}/rofi" "${HOME}/.config/rofi"
[ -d "${DOTFILES_DIR}/dunst" ] && link_config "${DOTFILES_DIR}/dunst" "${HOME}/.config/dunst"
[ -d "${DOTFILES_DIR}/wireplumber" ] && link_config "${DOTFILES_DIR}/wireplumber" "${HOME}/.config/wireplumber"

# Konsole theme if present
if [ -f "${DOTFILES_DIR}/konsole/Cyberdream.colorscheme" ]; then
    mkdir -p "${HOME}/.local/share/konsole"
    link_config "${DOTFILES_DIR}/konsole/Cyberdream.colorscheme" "${HOME}/.local/share/konsole/Cyberdream.colorscheme"
fi

# VS Code User configuration
if [ -d "${DOTFILES_DIR}/vscode" ]; then
    mkdir -p "${HOME}/.config/Code/User"
    [ -f "${DOTFILES_DIR}/vscode/settings.json" ] && link_config "${DOTFILES_DIR}/vscode/settings.json" "${HOME}/.config/Code/User/settings.json"
    [ -f "${DOTFILES_DIR}/vscode/keybindings.json" ] && link_config "${DOTFILES_DIR}/vscode/keybindings.json" "${HOME}/.config/Code/User/keybindings.json"
    [ -d "${DOTFILES_DIR}/vscode/snippets" ] && link_config "${DOTFILES_DIR}/vscode/snippets" "${HOME}/.config/Code/User/snippets"
fi

# KDE Plasma Shortcuts / Settings
if [ -d "${DOTFILES_DIR}/kde" ]; then
    for rc in "${DOTFILES_DIR}/kde"/*; do
        [ -f "$rc" ] && cp -f "$rc" "${HOME}/.config/$(basename "$rc")"
    done
    echo "  ✔ Restored KDE Plasma shortcuts and configurations"
fi

# Set default shell to zsh if zsh exists and not already default
if command -v zsh >/dev/null 2>&1; then
    if [ "${SHELL:-}" != "$(which zsh)" ]; then
        read -rp "🐚 Do you want to set zsh as your default shell? [y/N]: " change_shell || change_shell="n"
        if [[ "$change_shell" =~ ^[Yy]$ ]]; then
            chsh -s "$(which zsh)"
        fi
    fi
fi

echo ""
echo "🎉 Restore and setup completed successfully!"
