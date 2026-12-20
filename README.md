репозиторий -phantom-c2 на GitHub!
# -phantom-c2

Underground TTY/C2 wrapper for Termux with ASCII banners, local SHA-256 lock, and launchers for native shell, Ubuntu, Debian, BlackArch, Kali NetHunter, and Termux:X11.

## Install

```bash
pkg update -y && pkg install -y git
git clone [https://github.com/nikita123123moment/-phantom-c2.git](https://github.com/nikita123123moment/-phantom-c2.git)
cd -- -phantom-c2
chmod +x phantom-c2.sh install.sh
./install.sh ./phantom-c2.sh

Installs phantom-c2 to $PREFIX/bin/phantom-c2 and hooks it into Termux autoboot (~/.bashrc or ~/.zshrc).
Launch
phantom-c2

First launch initializes the SHA-256 cipher in ~/.config/phantom-c2/auth.conf (600).
Menu & Functions
| Option | Target / Function | What It Does |
|---|---|---|
| 01 | host_shell | Opens a native Termux bash subshell (--noprofile --norc) with a custom prompt. |
| 02 | ubuntu_lts | Logs into proot-distro ubuntu with an Ubuntu banner. |
| 03 | debian_sec | Logs into proot-distro debian with a Debian banner. |
| 04 | black_arch | Logs into proot-distro archlinux with a BlackArch banner. |
| 05 | kali_nh | Syncs env into ~/kali-arm64/rootfs/usr/bin if present and runs nethunter -r with a Kali banner. |
| 06 | ghost_x11 | Resets :0 sockets/processes, starts termux-x11 :0 and dbus-run-session -- startxfce4, writes logs to ~/.termux_x11.log and ~/.xfce4_x11.log. |
| 07 | passwd_cfg | Verifies the current cipher and rotates the SHA-256 hash in auth.conf. |
| 08 | autoboot_cfg | Saves AUTOBOOT_TARGET and grace delay to ~/.config/phantom-c2/autoboot.conf (press Enter during boot to abort). |
| 09 | toolchain_chk | Checks local binaries: proot-distro, curl, sha256sum, openssl, nethunter, termux-x11, startxfce4. |
| 00 | nuke_reset | Clears the screen and re-execs phantom-c2.sh. |
Core Internals
 * first_run_setup / check_password / change_password: SHA-256 vault initialization, login attempt counter with flood lockout, and key rotation.
 * load_autoboot / save_autoboot: reads and writes the default target and timeout in autoboot.conf.
 * loading_animation: mounts/TTY status progress bar before entering a subsystem.
 * reboot_loop: wipes the current session stack and reloads the script via exec.
 * install.sh: copies phantom-c2.sh to ~/.local/share/phantom-c2/phantom-c2.sh, creates the $PREFIX/bin/phantom-c2 wrapper, and appends the autoboot hook to ~/.bashrc or ~/.zshrc if not already present.
Config & State Files
 * ~/.config/phantom-c2/auth.conf — SHA-256 password hash (600).
 * ~/.config/phantom-c2/autoboot.conf — saved autoboot target and delay.
 * ~/.local/share/phantom-c2/phantom-c2.sh — installed script payload.
 * $PREFIX/bin/phantom-c2 — CLI entrypoint.
 * ~/.termux_x11.log, ~/.xfce4_x11.log — X11 and XFCE4 logs.
Optional Targets
 * Ubuntu / Debian / Arch: pkg install -y proot-distro && proot-distro install ubuntu
 * Kali NetHunter: wget -O install-nethunter-termux https://offs.ec/2MceZWr && chmod +x install-nethunter-termux && ./install-nethunter-termux
 * X11 (ghost_x11): pkg install -y x11-repo tur-repo termux-x11-nightly xfce4 dbus + Termux:X11 APK
Uninstall
Remove the phantom-c2 line from ~/.bashrc (or ~/.zshrc), then run:
rm -rf ~/.local/share/phantom-c2 "$PREFIX/bin/phantom-c2" ~/.config/phantom-c2
