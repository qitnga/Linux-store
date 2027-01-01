#!/usr/bin/env bash

set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
package_dir="$script_dir/package"
root="$package_dir/root"

rm -rf "$package_dir"
mkdir -p "$root/DEBIAN" \
         "$root/usr/bin" \
         "$root/usr/share/linux-store/icons" \
         "$root/usr/share/applications" \
         "$root/usr/share/icons/hicolor/scalable/apps"

install -m 0755 "$script_dir/linux-store" "$root/usr/bin/linux-store"
install -m 0644 "$script_dir/linux-store.desktop" "$root/usr/share/applications/linux-store.desktop"
install -m 0644 "$script_dir/linux-store.svg" "$root/usr/share/icons/hicolor/scalable/apps/linux-store.svg"
install -m 0644 "$script_dir/assets/apps.json" "$root/usr/share/linux-store/apps.json"
install -m 0644 "$script_dir/assets/install-commands.txt" "$root/usr/share/linux-store/install-commands.txt"
install -m 0644 "$script_dir"/assets/icons/* "$root/usr/share/linux-store/icons/"

cat > "$root/DEBIAN/control" <<'EOF'
Package: linux-store
Version: 1.2.0
Section: utils
Priority: optional
Architecture: all
Depends: bash, apt, curl, x-terminal-emulator, python3 (>= 3.6), python3-gi, gir1.2-gtk-3.0 (>= 3.12), librsvg2-common
Maintainer: Linux Store
Description: Linux desktop app store
 Native GTK interface for installing applications from system repositories, Flathub, and Ollama.
EOF

cat > "$root/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
fi
exit 0
EOF
chmod 0755 "$root/DEBIAN/postinst"

mkdir -p "$script_dir/dist"
output="$script_dir/dist/linux-store_1.2.0_all.deb"
dpkg-deb --build --root-owner-group "$root" "$output"

package_bytes=$(stat -c%s "$output")
installed_kb=$(du -sk "$root" | awk '{print $1}')
package_mb=$((package_bytes / 1024 / 1024))

echo "包文件：$output"
echo "安装包大小：${package_mb} MB"
echo "预估本地占用：$((installed_kb / 1024)) MB"

if [ "$package_bytes" -gt $((20 * 1024 * 1024)) ]; then
    echo "错误：安装包超过 20 MB。" >&2
    exit 1
fi

if [ "$installed_kb" -gt $((200 * 1024)) ]; then
    echo "错误：预估本地占用超过 200 MB。" >&2
    exit 1
fi
