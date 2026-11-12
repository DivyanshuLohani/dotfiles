# 🛠️ Dotfiles & System Configuration Backup

Personal configurations, system shortcuts, application settings, and package lists for fast switching between machines.

---

## ⚡ Quick Start on a New System

### 1. Clone the repository
```bash
git clone git@github.com:DivyanshuLohani/dotfiles.git ~/dotfiles
# OR via HTTPS:
# git clone https://github.com/DivyanshuLohani/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

### 2. Run the Restore Script
```bash
./scripts/restore.sh
```
The restore script will:
- Safely link all configuration files (`~/.config`, shell files, VS Code, KDE shortcuts).
- Back up any existing files to `.bak` before linking.
- Prompt you whether to install pacman / AUR packages, Flatpaks, and VS Code extensions.
- Prompt you to set Zsh as your default shell.

---

## 💾 Backing Up Current Settings

Whenever you make changes to configs or install new packages on your current machine, run:

```bash
./scripts/backup.sh
```

### Options:
- `./scripts/backup.sh`: Syncs current configs and packages into this repository.
- `./scripts/backup.sh --archive`: Also creates a standalone compressed archive `~/config_backups/dotfiles_backup_YYYYMMDD_HHMMSS.tar.gz` that you can directly copy over USB / drive / scp.

### Push to GitHub:
```bash
cd ~/dotfiles
git add .
git commit -m "Update configs and packages"
git push
```

---

## 📦 What’s Included & Tracked

* **Shell**: Zsh (`.zshrc`, plugins, aliases), Bash (`.bashrc`), Powerlevel10k (`.p10k.zsh`)
* **Editors & Tools**:
  * Neovim (`nvim/`)
  * Kitty (`kitty/`), Alacritty (`alacritty/`), Konsole (`konsole/`)
  * Tmux (`tmux/`)
  * Yazi (`yazi/`)
  * Lazygit (`lazygit/`)
  * Dunst (`dunst/`), Rofi (`rofi/`), Btop (`btop/`), Fastfetch (`fastfetch/`)
* **VS Code**: `settings.json`, `keybindings.json`, snippets, and extension list
* **Desktop & Shortcuts**: KDE Plasma shortcut configs (`kglobalshortcutsrc`, `kwinrc`, applets)
* **Packages**: Lists of explicitly installed native Arch packages (`pacman_explicit.txt`), AUR packages (`aur_explicit.txt`), Flatpaks, and VS Code extensions

---

## 📄 License
MIT
