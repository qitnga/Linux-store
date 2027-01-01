pkgname=linux-store
pkgver=1.2.0
pkgrel=1
pkgdesc="Linux desktop app store"
arch=('any')
url="https://github.com/qitnga/Linux-store"
license=('custom')
depends=('bash' 'curl' 'python' 'python-gobject' 'gtk3>=3.12' 'librsvg' 'xterm')

package() {
  cd "$startdir"

  install -Dm755 linux-store "$pkgdir/usr/bin/linux-store"
  install -Dm644 linux-store.desktop "$pkgdir/usr/share/applications/linux-store.desktop"
  install -Dm644 linux-store.svg "$pkgdir/usr/share/icons/hicolor/scalable/apps/linux-store.svg"
  install -Dm644 assets/apps.json "$pkgdir/usr/share/linux-store/apps.json"
  install -Dm644 assets/install-commands.txt "$pkgdir/usr/share/linux-store/install-commands.txt"
  install -d "$pkgdir/usr/share/linux-store/icons"
  install -m644 assets/icons/* "$pkgdir/usr/share/linux-store/icons/"
}
