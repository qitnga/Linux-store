# Linux Store

面向 Ubuntu 和 Manjaro 的 GTK 桌面应用商店。安装后从应用菜单启动真实的 GTK 界面，支持应用搜索、分类筛选和深色主题；点击“安装”会打开终端，通过系统软件源或 Flathub 执行对应安装命令。首次安装 Flathub 应用时，会在终端自动安装 Flatpak 并添加 Flathub 用户源。

## 功能

- 使用原生 GTK 桌面界面和应用菜单启动。
- 浏览、搜索和筛选应用，显示本地应用图标。
- 收录 857 款 Linux 应用，涵盖 AI 与聊天、浏览器、办公、开发、影音、游戏、系统工具和驱动；应用清单与图标取自 [Flathub](https://flathub.org/) 目录并包含各应用的真实 Flatpak ID。
- 在原有 330 款基础上新增 527 款带中文 AppStream 本地化信息、且有可用 Flathub 安装包和图标的应用；总数达到 857 款。这些应用支持中文信息，不一定由中国厂商开发。
- 收录 QQ、微信、QQ 音乐、腾讯会议、WPS、钉钉、百度网盘、网易云音乐、哔哩哔哩、Listen 1、欧路词典、Apipost、嘉立创 EDA 等中国厂商或社区应用；带中文本地化的应用默认排在列表前部但不显示置顶标记。第三方 Flathub 客户端均标注其非官方性质。
- 支持浅色/深色主题，深色模式下卡片悬停有深蓝色光效。
- 点击“安装”后在终端运行该应用对应的系统软件源或 Flatpak 命令；终端会显示结果并等待按键后关闭。
- 安装包会安装终端模拟器依赖，点击“安装”即可打开终端并自动下载、安装对应应用。
- 支持 Python 3.6 及以上、GTK 3.12 及以上版本，窗口会按屏幕分辨率调整默认尺寸；Debian 包为架构无关包，适合仍受系统支持且提供相应 Python/GTK 依赖的旧设备。
- Flathub 应用显示包 ID 和开发者验证状态；Ubuntu 驱动项会执行 Ubuntu 推荐驱动安装命令或安装对应硬件支持包。
- Ubuntu 版应用安装命令参考列在 `assets/install-commands.txt`，安装后位于 `/usr/share/linux-store/install-commands.txt`。
- 安装包包含应用清单和图标，不捆绑第三方应用本体。
- 部分应用图标来自 Papirus Icon Theme，许可证和固定版本来源见 `assets/icons/PAPIRUS-ATTRIBUTION.txt`。

## 安装包（GitHub Actions）

在 [GitHub Actions](https://github.com/qitnga/Linux-store/actions/workflows/build-packages.yml) 最近一次成功的 **Build packages** 运行中，下载并解压 `linux-store-deb` 或 `linux-store-pkg`：

Ubuntu 上双击 `.deb` 文件，或在终端运行：

```bash
sudo apt install ./linux-store_1.2.0_all.deb
```

Manjaro 上双击 `.pkg.tar.gz` 文件，或在终端运行：

```bash
sudo pacman -U ./linux-store-1.2.0-1-any.pkg.tar.gz
```

安装后可从应用菜单打开“Linux Store”。首次安装 Flathub 应用时，程序会使用系统的 APT 或 Pacman 安装 Flatpak。Ubuntu 专用驱动推荐功能仅适用于 Ubuntu；Manjaro 上暂不支持的驱动或软件包会显示提示，不会执行不匹配的安装命令。

## 重新生成安装包

在 Windows 上运行 PowerShell 脚本即可重新生成两个包，输出到 `apps` 文件夹：

```powershell
powershell -ExecutionPolicy Bypass -File .\build-deb.ps1
```

也可以通过 GitHub Actions 自动构建 `.deb` 和 `.pkg.tar.gz`：`.deb` 在 Debian 13 环境构建并验证 GTK 3 依赖；推送到 `main` 分支后会自动运行，也可在仓库的 **Actions → Build packages → Run workflow** 手动运行。完成后打开对应的工作流记录，在 **Artifacts** 分别下载 `linux-store-deb` 和 `linux-store-pkg`。GitHub 会将每个下载项包装成 ZIP，解压后就是对应的安装包。

## 大小限制

构建脚本会检查：

- `.deb` 安装包不得超过 20 MB。
- 商店本体解包后的预估占用不得超过 200 MB。
