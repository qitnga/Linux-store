const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

const sourceDir = __dirname;
const outputDir = path.join(sourceDir, "dist");
const outputFile = path.join(outputDir, "linux-store_1.2.0_all.deb");

function pad(value, length) {
  return value.toString().padEnd(length, " ");
}

function tarEntry(name, mode, data) {
  const block = Buffer.alloc(512);
  block.write(pad(name, 100), 0, "ascii");
  block.write(pad(mode.toString(8).padStart(7, "0"), 8), 100, "ascii");
  block.write(pad("0", 8), 108, "ascii");
  block.write(pad("0", 8), 116, "ascii");
  block.write(pad(data.length.toString(8).padStart(11, "0"), 12), 124, "ascii");
  block.write(pad("0", 12), 136, "ascii");
  block.fill(32, 148, 156);
  block.write("0", 156, "ascii");
  block.write("ustar\0", 257, "ascii");
  block.write(pad("00", 32), 263, "ascii");
  block.write(pad("root", 32), 265, "ascii");
  block.write(pad("root", 32), 297, "ascii");

  let checksum = 0;
  for (const byte of block) checksum += byte;
  block.write(checksum.toString(8).padStart(6, "0") + "\0 ", 148, "ascii");

  const padding = (512 - (data.length % 512)) % 512;
  return Buffer.concat([block, data, Buffer.alloc(padding)]);
}

function createTarGz(entries) {
  const chunks = [];
  for (const [name, mode, data] of entries) {
    chunks.push(tarEntry(name, mode, data));
  }
  chunks.push(Buffer.alloc(1024));
  return zlib.gzipSync(Buffer.concat(chunks), { level: 9, mtime: 0 });
}

function arMember(name, data, mode = "100644") {
  const nameField = pad(name, 16);
  const header = Buffer.from(
    nameField +
    pad("0", 12) +
    pad("0", 6) +
    pad("0", 6) +
    pad(mode, 8) +
    pad(data.length.toString(), 10) +
    "`\n",
    "ascii"
  );
  const padding = data.length % 2 === 1 ? Buffer.from("\n") : Buffer.alloc(0);
  return Buffer.concat([header, data, padding]);
}

const control = Buffer.from(
  "Package: linux-store\n" +
  "Version: 1.2.0\n" +
  "Section: utils\n" +
  "Priority: optional\n" +
  "Architecture: all\n" +
  "Depends: bash, apt, curl, x-terminal-emulator, python3 (>= 3.6), python3-gi, gir1.2-gtk-3.0 (>= 3.12), librsvg2-common\n" +
  "Maintainer: Linux Store\n" +
  "Description: Linux desktop app store\n" +
  " Native GTK interface for installing applications from system repositories, Flathub, and Ollama.\n",
  "utf8"
);

const postinst = Buffer.from(
  "#!/bin/sh\n" +
  "set -e\n" +
  "if command -v gtk-update-icon-cache >/dev/null 2>&1; then\n" +
  "  gtk-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true\n" +
  "fi\n" +
  "if command -v update-desktop-database >/dev/null 2>&1; then\n" +
  "  update-desktop-database /usr/share/applications >/dev/null 2>&1 || true\n" +
  "fi\n" +
  "exit 0\n",
  "utf8"
);

const linuxStore = fs.readFileSync(path.join(sourceDir, "linux-store"));
const desktop = fs.readFileSync(path.join(sourceDir, "linux-store.desktop"));
const icon = fs.readFileSync(path.join(sourceDir, "linux-store.svg"));
const apps = fs.readFileSync(path.join(sourceDir, "assets", "apps.json"));
const installCommands = fs.readFileSync(path.join(sourceDir, "assets", "install-commands.txt"));
const appIcons = fs.readdirSync(path.join(sourceDir, "assets", "icons"))
  .sort()
  .map(name => ({
    name,
    data: fs.readFileSync(path.join(sourceDir, "assets", "icons", name))
  }));

const controlTar = createTarGz([
  ["control", 0o755, control],
  ["postinst", 0o755, postinst]
]);

const dataTar = createTarGz([
  ["usr/bin/linux-store", 0o755, linuxStore],
  ["usr/share/applications/linux-store.desktop", 0o644, desktop],
  ["usr/share/icons/hicolor/scalable/apps/linux-store.svg", 0o644, icon],
  ["usr/share/linux-store/apps.json", 0o644, apps],
  ["usr/share/linux-store/install-commands.txt", 0o644, installCommands],
  ...appIcons.map(({ name, data }) => [`usr/share/linux-store/icons/${name}`, 0o644, data])
]);

const deb = Buffer.concat([
  Buffer.from("!<arch>\n", "ascii"),
  arMember("debian-binary", Buffer.from("2.0\n")),
  arMember("control.tar.gz", controlTar),
  arMember("data.tar.gz", dataTar)
]);

fs.mkdirSync(outputDir, { recursive: true });
fs.writeFileSync(outputFile, deb);

const installedBytes = linuxStore.length + desktop.length + icon.length + apps.length + installCommands.length +
  appIcons.reduce((total, appIcon) => total + appIcon.data.length, 0);
if (deb.length > 20 * 1024 * 1024) {
  throw new Error("安装包超过 20 MB");
}
if (installedBytes > 200 * 1024 * 1024) {
  throw new Error("本地占用超过 200 MB");
}

console.log(`Package: ${outputFile}`);
console.log(`Package size: ${(deb.length / 1024).toFixed(1)} KB`);
console.log(`Installed size: ${(installedBytes / 1024).toFixed(1)} KB`);
