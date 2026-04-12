#!/usr/bin/env bash
# Setup script - makes mp commands available globally
set -euo pipefail

BIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/bin" && pwd)"
TARGET_DIR="${HOME}/.local/bin"

mkdir -p "$TARGET_DIR"

# Make all scripts executable
chmod +x "$BIN_DIR"/*

# Symlink each command
for script in "$BIN_DIR"/mp*; do
  name=$(basename "$script")
  target="$TARGET_DIR/$name"

  if [[ -L "$target" ]]; then
    rm "$target"
  elif [[ -e "$target" ]]; then
    echo "Warning: $target exists and is not a symlink, skipping"
    continue
  fi

  ln -s "$script" "$target"
  echo "  linked: $name -> $script"
done

# Check if ~/.local/bin is in PATH
if [[ ":$PATH:" != *":$TARGET_DIR:"* ]]; then
  echo ""
  echo "Add to your shell profile (~/.zshrc or ~/.bashrc):"
  echo "  export PATH=\"\$HOME/.local/bin:\$PATH\""
else
  echo ""
  echo "All set! Commands available: mp, mp-install, mp-test, mp-lint, mp-tsc, mp-build, mp-run"
fi
