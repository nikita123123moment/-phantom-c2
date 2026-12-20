# phantom-c2

Underground TTY/C2 wrapper for Termux with ASCII banners, local SHA-256 lock, and quick launchers for native shell, Ubuntu, Debian, BlackArch, Kali NetHunter, and Termux:X11.

## Install

```bash
pkg install -y git
git clone [https://github.com/nikita123123moment/phantom-c2.git](https://github.com/nikita123123moment/phantom-c2.git)
cd phantom-c2
chmod +x phantom-c2.sh install.sh
./install.sh ./phantom-c2.sh

Installs phantom-c2 to $PREFIX/bin/phantom-c2 and automatically hooks it into Termux autoboot (~/.bashrc or ~/.zshrc).
Launch
phantom-c2

First launch creates a local SHA-256 access cipher in ~/.config/phantom-c2/auth.conf (600 permissions).
Optional Environments
No heavy images are auto-installed. Set up only what you need:
pkg install -y proot-distro
proot-distro install ubuntu
proot-distro install debian
proot-distro install archlinux

 * Kali NetHunter: install via the official Termux NetHunter installer (nethunter command in $PREFIX/bin).
 * X11 (ghost_x11): install the Termux:X11 app and packages termux-x11-nightly, xfce4, dbus.
Uninstall
Remove the phantom-c2 line from ~/.bashrc (or ~/.zshrc), then run:
rm -rf ~/.local/share/phantom-c2 "$PREFIX/bin/phantom-c2" ~/.config/phantom-c2


