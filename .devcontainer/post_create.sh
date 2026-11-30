#!/usr/bin/env bash
# Runs when the dev container is created (postCreateCommand).
# Builds V from master outside the workspace and links is into /usr/local/bin.
set -euo pipefail

V_DIR="$HOME/.local/v"

if [ ! -d "$V_DIR/.git" ]; then
  git clone --depth 1 https://github.com/vlang/v "$V_DIR"
fi
make -C "$V_DIR"
sudo "$V_DIR/v" symlink

v version
