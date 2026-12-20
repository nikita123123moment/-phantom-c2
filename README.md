# -phantom-c2

Underground TTY/C2 wrapper for Termux with ASCII banners, local SHA-256 lock, and launchers for native shell, Ubuntu, Debian, BlackArch, Kali NetHunter, and Termux:X11.

## 1. What to Install

* **Core Termux packages:** `git`, `curl`, `wget`, `openssl-tool`, `proot`, `proot-distro`, `tar`
* **X11 / XFCE4 (`06`):** `x11-repo`, `tur-repo`, `termux-x11-nightly`, `xfce4`, `dbus`, plus the **Termux:X11** APK from official `termux/termux-x11` releases
* **Optional Linux images (`02`–`04`):** `ubuntu`, `debian`, `archlinux` via `proot-distro`
* **Kali NetHunter (`05`):** official Termux NetHunter installer so `nethunter` exists in `$PREFIX/bin` and `~/kali-arm64/rootfs/usr/bin` exists

```bash
pkg update -y && pkg upgrade -y
pkg install -y git curl wget openssl-tool proot proot-distro tar x11-repo tur-repo
pkg install -y termux-x11-nightly xfce4 dbus

2. How to Install
cd ~
rm -rf -- -phantom-c2 phantom-c2
git clone [https://github.com/nikita123123moment/-phantom-c2.git](https://github.com/nikita123123moment/-phantom-c2.git)
cd -- -phantom-c2
chmod +x phantom-c2.sh install.sh
./install.sh ./phantom-c2.sh

Installs phantom-c2 to $PREFIX/bin/phantom-c2 and hooks it into Termux autoboot (~/.bashrc or ~/.zshrc).
3. Launch & Optional Environments
phantom-c2

First launch initializes the SHA-256 cipher in ~/.config/phantom-c2/auth.conf (600). To add proot targets manually:
proot-distro install ubuntu
proot-distro install debian
proot-distro install archlinux

Kali NetHunter (05)
Download and run the official Kali NetHunter installer for Termux (from kali.org / GitLab kalilinux):
cd ~
wget -O install-nethunter-termux [https://offs.ec/2MceZWr](https://offs.ec/2MceZWr)
chmod +x install-nethunter-termux
./install-nethunter-termux

Uninstall
Remove the phantom-c2 line from ~/.bashrc (or ~/.zshrc), then run:
rm -rf ~/.local/share/phantom-c2 "$PREFIX/bin/phantom-c2" ~/.config/phantom-c2


