import gzip
import io
import os
import struct
import tarfile
from pathlib import Path


SOURCE_DIR = Path(__file__).resolve().parent
OUTPUT_DIR = SOURCE_DIR / "dist"
OUTPUT_FILE = OUTPUT_DIR / "linux-store_1.2.0_all.deb"


def ar_header(name: str, size: int, mode: str) -> bytes:
    name_field = name.ljust(16)
    header = name_field
    header += "0".ljust(12)
    header += "0".ljust(6)
    header += "0".ljust(6)
    header += mode.ljust(8)
    header += str(size).ljust(10) + "`\n"
    return header.encode("ascii")


def ar_append(output: bytearray, name: str, data: bytes, mode: str = "100644") -> None:
    output.extend(ar_header(name, len(data), mode))
    output.extend(data)
    if len(data) % 2:
        output.extend(b"\n")


def tar_gz(entries: dict[str, tuple[int, bytes]]) -> bytes:
    buffer = io.BytesIO()
    with tarfile.open(fileobj=buffer, mode="w", format=tarfile.GNU_FORMAT) as archive:
        for name, (mode, data) in entries.items():
            info = tarfile.TarInfo(name)
            info.mode = mode
            info.uid = 0
            info.gid = 0
            info.uname = "root"
            info.gname = "root"
            info.size = len(data)
            archive.addfile(info, io.BytesIO(data))
    return gzip.compress(buffer.getvalue(), compresslevel=9, mtime=0)


control = (
    "Package: linux-store\n"
    "Version: 1.2.0\n"
    "Section: utils\n"
    "Priority: optional\n"
    "Architecture: all\n"
    "Depends: bash, apt, curl, x-terminal-emulator, python3 (>= 3.6), python3-gi, gir1.2-gtk-3.0 (>= 3.12), librsvg2-common\n"
    "Maintainer: Linux Store\n"
    "Description: Linux desktop app store\n"
    " Native GTK interface for installing applications from system repositories, Flathub, and Ollama.\n"
).encode("utf-8")

postinst = (
    "#!/bin/sh\n"
    "set -e\n"
    "if command -v gtk-update-icon-cache >/dev/null 2>&1; then\n"
    "  gtk-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true\n"
    "fi\n"
    "if command -v update-desktop-database >/dev/null 2>&1; then\n"
    "  update-desktop-database /usr/share/applications >/dev/null 2>&1 || true\n"
    "fi\n"
    "exit 0\n"
).encode("utf-8")

data_entries = {
    "usr/bin/linux-store": (
        0o755,
        (SOURCE_DIR / "linux-store").read_bytes(),
    ),
    "usr/share/applications/linux-store.desktop": (
        0o644,
        (SOURCE_DIR / "linux-store.desktop").read_bytes(),
    ),
    "usr/share/icons/hicolor/scalable/apps/linux-store.svg": (
        0o644,
        (SOURCE_DIR / "linux-store.svg").read_bytes(),
    ),
    "usr/share/linux-store/apps.json": (
        0o644,
        (SOURCE_DIR / "assets" / "apps.json").read_bytes(),
    ),
    "usr/share/linux-store/install-commands.txt": (
        0o644,
        (SOURCE_DIR / "assets" / "install-commands.txt").read_bytes(),
    ),
}
for icon_path in sorted((SOURCE_DIR / "assets" / "icons").iterdir()):
    if icon_path.is_file():
        data_entries[f"usr/share/linux-store/icons/{icon_path.name}"] = (
            0o644,
            icon_path.read_bytes(),
        )

control_entries = {
    "control": (0o755, control),
    "postinst": (0o755, postinst),
}

control_tar = tar_gz(control_entries)
data_tar = tar_gz(data_entries)

deb = bytearray(b"!<arch>\n")
ar_append(deb, "debian-binary", b"2.0\n")
ar_append(deb, "control.tar.gz", control_tar)
ar_append(deb, "data.tar.gz", data_tar)

OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
OUTPUT_FILE.write_bytes(deb)

package_bytes = OUTPUT_FILE.stat().st_size
installed_bytes = sum(len(data) for _, data in data_entries.values())

if package_bytes > 20 * 1024 * 1024:
    raise RuntimeError("安装包超过 20 MB")
if installed_bytes > 200 * 1024 * 1024:
    raise RuntimeError("本地占用超过 200 MB")

print(f"Package: {OUTPUT_FILE}")
print(f"Package size: {package_bytes / 1024:.1f} KB")
print(f"Installed size: {installed_bytes / 1024:.1f} KB")
