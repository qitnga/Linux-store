# Linux Store

Ubuntu 原生 GTK 桌面应用商店。安装后从应用菜单启动真实的 GTK 界面，支持应用搜索、分类筛选和深色主题；点击“安装”会打开终端，通过 APT 或 Flathub 执行对应安装命令。首次安装 Flathub 应用时，会在终端自动安装 Flatpak 并添加 Flathub 用户源。

## 界面预览

在浏览器中打开 [linux-store-preview.html](./linux-store-preview.html) 查看界面稿。支持浅色/深色主题切换，暗色下卡片会显示深蓝色鼠标光效。该文件仅用于预览，不执行应用安装。

## 功能

- 使用原生 GTK 桌面界面和应用菜单启动。
- 浏览、搜索和筛选应用，显示本地应用图标。
- 收录 300 款新增 Ubuntu 应用，涵盖 AI 与聊天、浏览器、办公、开发、影音、游戏、系统工具和驱动；应用清单与图标取自 [Flathub](https://flathub.org/) 目录并包含各应用的真实 Flatpak ID。
- 支持浅色/深色主题，深色模式下卡片悬停有深蓝色光效。
- 点击“安装”后在终端运行该应用对应的 APT 或 Flatpak 命令；终端会显示结果并等待按键后关闭。
- Flathub 应用显示包 ID 和开发者验证状态；Ubuntu 驱动项会执行 Ubuntu 推荐驱动安装命令或安装对应硬件支持包。
- 每个应用的完整安装命令都列在 `assets/install-commands.txt`，安装后位于 `/usr/share/linux-store/install-commands.txt`。
- 安装包包含应用清单和图标，不捆绑第三方应用本体。
- 部分应用图标来自 Papirus Icon Theme，许可证和固定版本来源见 `assets/icons/PAPIRUS-ATTRIBUTION.txt`。

## 在 Ubuntu 上直接安装

1. 将整个文件夹复制到 Linux。
2. 打开终端并进入该文件夹。
3. 运行：

```bash
chmod +x install-direct.sh linux-store build-deb.sh
./install-direct.sh
```

4. 在应用菜单中打开“Linux Store”。

## 生成 .deb 安装包

在 Ubuntu 上运行：

```bash
chmod +x build-deb.sh linux-store
./build-deb.sh
```

生成的安装包位于 `dist/linux-store_1.1.0_all.deb`。

安装生成的包：

```bash
sudo apt install ./dist/linux-store_1.1.0_all.deb
```

## 大小限制

构建脚本会检查：

- `.deb` 安装包不得超过 20 MB。
- 商店本体解包后的预估占用不得超过 200 MB。
