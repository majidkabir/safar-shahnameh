#!/usr/bin/env bash
# One-time setup on the server (Ubuntu/Debian). Run from inside the shahname-pipeline folder.
set -euo pipefail

sudo apt-get update
sudo apt-get install -y ffmpeg python3-venv tmux curl unzip
command -v rclone >/dev/null || curl -fsSL https://rclone.org/install.sh | sudo bash

python3 -m venv .venv
. .venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt

echo
echo "Setup done. Next: README step 2 (connect Google Drive)."
