# Maintainer: eahmed234 <eahmed345@gmail.com>
pkgname=applesmc-cachyos-dkms
pkgver=7.3.3
pkgrel=1
pkgdesc="applesmc (fans, keyboard backlight, sensors) for pre-T2 Intel Macs on CachyOS kernels built without it"
arch=('x86_64')
url="https://github.com/CachyOS/linux-cachyos/issues/1110"
license=('GPL-2.0-only')
depends=('dkms' 'glibc')
provides=('smckbd-keys')
conflicts=('smckbd-dkms-git' 'smcbatt-dkms-git' 'smcfan-dkms-git')
replaces=('smckbd-dkms-git' 'smcbatt-dkms-git' 'smcfan-dkms-git')
source=('applesmc.c' 'Makefile' 'dkms.conf' 'smckbd-keys.c' '80-smckbd-led.rules' 'LICENSE')
sha256sums=('SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP')

build() {
	cc $CFLAGS $LDFLAGS -O2 -Wall -o smckbd-keys smckbd-keys.c
}

package() {
	local dst="$pkgdir/usr/src/applesmc-cachyos-$pkgver"
	install -Dm644 applesmc.c Makefile -t "$dst"
	sed "s/@PKGVER@/$pkgver/" dkms.conf > "$dst/dkms.conf"
	install -Dm755 smckbd-keys -t "$pkgdir/usr/bin"
	install -Dm644 80-smckbd-led.rules -t "$pkgdir/usr/lib/udev/rules.d"
	install -Dm644 LICENSE -t "$pkgdir/usr/share/licenses/$pkgname"
}
