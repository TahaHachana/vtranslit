#!/usr/bin/env bash
set -euo pipefail

git clone --depth 1 https://github.com/vlang/v "$HOME/.local/v"
cd "$HOME/.local/v"
make

sudo ./v symlink

