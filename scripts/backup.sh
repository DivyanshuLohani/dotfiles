#!/usr/bin/env bash
# ==============================================================================
# backup.sh - Backup system configs, dotfiles, and package lists
# ==============================================================================
set -euo pipefail

DOTFILES_DIR="${HOME}/dotfiles"
ARCHIVE_MODE=false
DATE_STR="$(date +%Y%m%d_%H%M%S)"

for arg in "$@"; do
    case "$arg" in
        --archive|-a)
            ARCHIVE_MODE=true
            ;;
        --help|-h)
            echo "Usage: $0 [OPTIONS]"
            echo "Options:"
            echo "  -a, --archive    Create a standalone compressed tarball of all configs"
            echo "  -h, --help       Show this help message"
            exit 0
            ;;
    esac
done

echo "🔄 Starting system configuration backup..."

mkdir -p "${DOTFILES_DIR}/packages"
mkdir -p "${DOTFILES_DIR}/system"

# ---------------------------------------------------------
# 1. Export Package Lists
# ---------------------------------------------------------
echo "📦 Backing up package lists..."

# Official pacman packages (explicitly installed, native)
if command -v pacman >/dev/null 2>&1; then
    pacman -Qenq > "${DOTFILES_DIR}/packages/pacman_explicit.txt" 2>/dev/null || true
    echo "  ✔ Saved native pacman packages ($(wc -l < "${DOTFILES_DIR}/packages/pacman_explicit.txt") packages)"
fi

# AUR packages
if command -v yay >/dev/null 2>&1; then
    yay -Qemq > "${DOTFILES_DIR}/packages/aur_explicit.txt" 2>/dev/null || true
elif command -v paru >/dev/null 2>&1; then
    paru -Qemq > "${DOTFILES_DIR}/packages/aur_explicit.txt" 2>/dev/null || true
elif command -v pacman >/dev/null 2>&1; then
    pacman -Qemq > "${DOTFILES_DIR}/packages/aur_explicit.txt" 2>/dev/null || true
fi
if [ -f "${DOTFILES_DIR}/packages/aur_explicit.txt" ]; then
    echo "  ✔ Saved AUR packages ($(wc -l < "${DOTFILES_DIR}/packages/aur_explicit.txt") packages)"
fi

# Flatpak packages
if command -v flatpak >/dev/null 2>&1; then
    flatpak list --app --columns=application > "${DOTFILES_DIR}/packages/flatpak_apps.txt" 2>/dev/null || true
    echo "  ✔ Saved Flatpak application list"
fi

# VS Code / Cursor extensions
if command -v code >/dev/null 2>&1; then
    code --list-extensions > "${DOTFILES_DIR}/packages/vscode_extensions.txt" 2>/dev/null || true
    echo "  ✔ Saved VS Code extensions"
fi

# ---------------------------------------------------------
# 2. Backup User Configs into dotfiles repo
# ---------------------------------------------------------
echo "📂 Synchronizing user configs into dotfiles repository..."

# Helper function to sync files/folders safely
sync_item() {
    local src="$1"
    local dest="$2"
    if [ -e "$src" ]; then
        mkdir -p "$(dirname "$dest")"
        rsync -a --delete --copy-unsafe-links \
            --exclude='Cache*' \
            --exclude='cache*' \
            --exclude='*.log' \
            --exclude='*.tmp' \
            --exclude='logs' \
            --exclude='session*' \
            "$src" "$dest" 2>/dev/null || true
        echo "  ✔ Backed up: $src"
    fi
}

# Shell & Prompt configs
[ -f "${HOME}/.zshrc" ] && sync_item "${HOME}/.zshrc" "${DOTFILES_DIR}/zsh/.zshrc"
[ -f "${HOME}/.bashrc" ] && sync_item "${HOME}/.bashrc" "${DOTFILES_DIR}/.bashrc"
[ -f "${HOME}/.p10k.zsh" ] && sync_item "${HOME}/.p10k.zsh" "${DOTFILES_DIR}/.p10k.zsh"
[ -f "${HOME}/.gitconfig" ] && sync_item "${HOME}/.gitconfig" "${DOTFILES_DIR}/.gitconfig"

# CLI & Editor tools in .config
[ -d "${HOME}/.config/nvim" ] && sync_item "${HOME}/.config/nvim/" "${DOTFILES_DIR}/nvim/"
[ -d "${HOME}/.config/tmux" ] && sync_item "${HOME}/.config/tmux/" "${DOTFILES_DIR}/tmux/"
[ -d "${HOME}/.config/kitty" ] && sync_item "${HOME}/.config/kitty/" "${DOTFILES_DIR}/kitty/"
[ -d "${HOME}/.config/yazi" ] && sync_item "${HOME}/.config/yazi/" "${DOTFILES_DIR}/yazi/"
[ -d "${HOME}/.config/lazygit" ] && sync_item "${HOME}/.config/lazygit/" "${DOTFILES_DIR}/lazygit/"
[ -d "${HOME}/.config/fastfetch" ] && sync_item "${HOME}/.config/fastfetch/" "${DOTFILES_DIR}/fastfetch/"
[ -d "${HOME}/.config/btop" ] && sync_item "${HOME}/.config/btop/" "${DOTFILES_DIR}/btop/"
[ -d "${HOME}/.config/alacritty" ] && sync_item "${HOME}/.config/alacritty/" "${DOTFILES_DIR}/alacritty/"
[ -d "${HOME}/.config/rofi" ] && sync_item "${HOME}/.config/rofi/" "${DOTFILES_DIR}/rofi/"
[ -d "${HOME}/.config/dunst" ] && sync_item "${HOME}/.config/dunst/" "${DOTFILES_DIR}/dunst/"
[ -d "${HOME}/.config/wireplumber" ] && sync_item "${HOME}/.config/wireplumber/" "${DOTFILES_DIR}/wireplumber/"

# VS Code User configuration
if [ -d "${HOME}/.config/Code/User" ]; then
    mkdir -p "${DOTFILES_DIR}/vscode"
    [ -f "${HOME}/.config/Code/User/settings.json" ] && cp -f "${HOME}/.config/Code/User/settings.json" "${DOTFILES_DIR}/vscode/settings.json"
    [ -f "${HOME}/.config/Code/User/keybindings.json" ] && cp -f "${HOME}/.config/Code/User/keybindings.json" "${DOTFILES_DIR}/vscode/keybindings.json"
    [ -d "${HOME}/.config/Code/User/snippets" ] && sync_item "${HOME}/.config/Code/User/snippets/" "${DOTFILES_DIR}/vscode/snippets/"
    echo "  ✔ Backed up VS Code user configurations"
fi

# KDE Plasma / Shortcut configuration (if applicable)
mkdir -p "${DOTFILES_DIR}/kde"
for rc in kglobalshortcutsrc khotkeysrc kwinrc plasma-org.kde.plasma.desktop-appletsrc; do
    if [ -f "${HOME}/.config/$rc" ]; then
        cp -f "${HOME}/.config/$rc" "${DOTFILES_DIR}/kde/$rc"
        echo "  ✔ Backed up KDE config: $rc"
    fi
done

# ---------------------------------------------------------
# 3. Create Standalone Archive (Tarball) if requested
# ---------------------------------------------------------
if [ "$ARCHIVE_MODE" = true ]; then
    ARCHIVE_DIR="${HOME}/config_backups"
    mkdir -p "${ARCHIVE_DIR}"
    ARCHIVE_FILE="${ARCHIVE_DIR}/dotfiles_backup_${DATE_STR}.tar.gz"
    echo "📦 Creating compressed backup archive at ${ARCHIVE_FILE}..."
    tar -czf "${ARCHIVE_FILE}" -C "${HOME}" \
        --exclude="dotfiles/.git" \
        dotfiles
    echo "  ✔ Archive created: ${ARCHIVE_FILE}"
fi

echo ""
echo "✅ Backup completed successfully!"
echo "💡 You can commit and push changes with: cd ${DOTFILES_DIR} && git status"
