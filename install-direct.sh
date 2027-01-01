#!/usr/bin/env bash

set -e

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! command -v sudo >/dev/null 2>&1; then
    echo "此脚本需要 sudo。"
    exit 1
fi

sudo apt update
sudo apt install -y bash curl python3 python3-gi gir1.2-gtk-3.0 xterm librsvg2-common
sudo install -m 0755 "$script_dir/linux-store" /usr/bin/linux-store
sudo install -m 0644 "$script_dir/linux-store.desktop" /usr/share/applications/linux-store.desktop
sudo install -m 0644 "$script_dir/linux-store.svg" /usr/share/icons/hicolor/scalable/apps/linux-store.svg
sudo install -d -m 0755 /usr/share/linux-store/icons
sudo install -m 0644 "$script_dir/assets/apps.json" /usr/share/linux-store/apps.json
sudo install -m 0644 "$script_dir/assets/install-commands.txt" /usr/share/linux-store/install-commands.txt
sudo install -m 0644 "$script_dir"/assets/icons/* /usr/share/linux-store/icons/

if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    sudo gtk-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
    sudo update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
fi

echo "Linux Store 安装完成，请在应用菜单中打开。"
