#!/bin/bash
set -e

echo "Linking configuration files..."

# Ensure target directories exist
mkdir -p ~/.config
mkdir -p ~/.proto

# 1. Link root dotfiles (individual files)
# Add any root-level dotfiles here
root_files=("tmux.conf")
for file in "${root_files[@]}"; do
  if [ -e "$file" ]; then
    echo "Linking ~/.$file"
    ln -sf ~/dotfiles/"$file" ~/."$file"
  fi
done

# 2. Link EVERYTHING inside config/ to ~/.config/ (Dynamic)
# This will handle nvim, wezterm, git, sheldon, etc.
for path in config/*; do
  name=$(basename "$path")
  echo "Linking ~/.config/$name"

  if [ -e ~/.config/"$name" ]; then
    echo "Skip ~/.config/$name already exists"
  else
    ln -s ~/dotfiles/config/"$name" ~/.config/
  fi
done

# 3. link proto config
echo "Linking ~/.proto/.prototools"
ln -sf ~/dotfiles/prototools ~/.proto/.prototools

# 4. Link commands in bin/ to ~/.local/bin (must precede Homebrew in PATH)
echo "Linking commands in bin/ to ~/.local/bin"
mkdir -p ~/.local/bin
for path in bin/*; do
  ln -sf ~/dotfiles/"$path" ~/.local/bin/
done

# 5. Zsh integration for Sheldon
if [ -f ~/.zshrc ]; then
  if ! grep -q "eval \"\$(sheldon source)\"" ~/.zshrc; then
    echo "Adding sheldon to .zshrc"
    echo "" >> ~/.zshrc
    echo 'eval "$(sheldon source)"' >> ~/.zshrc
  fi
fi

echo "Configuration linking completed!"
