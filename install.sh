#!/bin/bash

set -e

echo "🚀 Setting up your environment..."

# -------------------------
# 1. Install basic packages
# -------------------------
echo "📦 Installing packages..."


sudo pacman -Sy \
  zsh \
  git \
  curl \
  neovim \
  ripgrep \
  fd-find \
  build-essential \
  unzip \
  gcc \
  make \
  python3-pip \
  xclip \
  tmux \
  lazygit \
  zoxide



echo "🔗 Linking dotfiles..."

DOTFILES="$HOME/dotfiles"

ln -sf $DOTFILES/zsh/.zshrc $HOME/.zshrc
ln -sf $DOTFILES/git/.gitconfig $HOME/.gitconfig

mkdir -p $HOME/.local/share/konsole
ln -sf $DOTFILES/konsole/Cyberdream.colorscheme \
  $HOME/.local/share/konsole/Cyberdream.colorscheme

mkdir -p $HOME/.config
ln -sfn $DOTFILES/nvim $HOME/.config/nvim
ln -sfn $DOTFILES/alacritty $HOME/.config/alacritty
ln -sfn $DOTFILES/kitty $HOME/.config/kitty

mkdir -p "$HOME/.config/xdg-desktop-portal" "$HOME/.local/share/noctalia" "$HOME/.local/state/noctalia"
mkdir -p -m 700 "$DOTFILES/noctalia/private"
settings="$DOTFILES/noctalia/private/settings.toml"
if [[ ! -e "$settings" ]]; then
  install -m 600 "$DOTFILES/noctalia/settings.example.toml" "$settings"
fi

link_desktop_config() {
  if [[ -e "$2" && ! -L "$2" ]]; then
    echo "Keeping existing $2"
  else
    ln -sfnT "$1" "$2"
  fi
}
link_desktop_config "$DOTFILES/niri" "$HOME/.config/niri"
link_desktop_config "$DOTFILES/niri/niri-portals.conf" "$HOME/.config/xdg-desktop-portal/niri-portals.conf"
link_desktop_config "$DOTFILES/noctalia/config" "$HOME/.config/noctalia"
link_desktop_config "$DOTFILES/noctalia/plugins" "$HOME/.local/share/noctalia/plugins"
link_desktop_config "$settings" "$HOME/.local/state/noctalia/settings.toml"

# -------------------------
# 6. Set zsh as default
# -------------------------
echo "🐚 Setting zsh as default shell..."
chsh -s $(which zsh)

echo "✅ Setup complete! Restart your terminal."
echo "DO install yazi from yazi if you not know"
