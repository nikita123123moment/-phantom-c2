#!/usr/bin/env bash
set -u

GREEN='\033[1;32m'
DGREEN='\033[0;32m'
RED='\033[1;31m'
DRED='\033[0;31m'
WHITE='\033[1;37m'
GRAY='\033[1;30m'
CYAN='\033[1;36m'
YELLOW='\033[1;33m'
UBUNTU='\033[38;5;208m'
DEBIAN='\033[1;31m'
ARCH='\033[1;34m'
KALI='\033[1;36m'
NC='\033[0m'

SCRIPT_PATH="${BASH_SOURCE[0]:-$0}"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/phantom-c2"
AUTH_FILE="$CONFIG_DIR/auth.conf"
AUTOBOOT_FILE="$CONFIG_DIR/autoboot.conf"

PASS_HASH=""
AUTOBOOT_TARGET="none"
AUTOBOOT_DELAY=3
AUTOBOOT_CHOICE=""

UNLOCKED=0
MAX_ATTEMPTS=5
LOCKOUT_SEC=5

trap '' SIGINT SIGTSTP

is_pkg_cmd() {
    command -v "$1" >/dev/null 2>&1
}

hash_value() {
    if is_pkg_cmd sha256sum; then
        printf '%s' "$1" | sha256sum | awk '{print $1}'
    elif is_pkg_cmd openssl; then
        printf '%s' "$1" | openssl dgst -sha256 | awk '{print $NF}'
    else
        printf '%b[err!] missing sha256sum/openssl. abort.%b\n' "$RED" "$NC" >&2
        return 1
    fi
}

load_auth() {
    if [ -r "$AUTH_FILE" ]; then
        . "$AUTH_FILE"
    fi
}

save_auth_hash() {
    local new_hash="$1"
    mkdir -p "$CONFIG_DIR" 2>/dev/null || return 1
    umask 077
    printf 'PASS_HASH="%s"\n' "$new_hash" > "$AUTH_FILE" || return 1
    chmod 600 "$AUTH_FILE" 2>/dev/null || true
    PASS_HASH="$new_hash"
}

check_password() {
    local input="$1"
    local computed
    computed="$(hash_value "$input")" || return 1
    [ -n "$PASS_HASH" ] && [ "$computed" = "$PASS_HASH" ]
}

hook_termux_boot() {
    local rc_file="$HOME/.bashrc"
    [ -f "$HOME/.zshrc" ] && rc_file="$HOME/.zshrc"
    if grep -qF "$SCRIPT_PATH" "$rc_file" 2>/dev/null; then
        return 0
    fi
    read -r -p "put phantom-c2 into termux autoboot ($rc_file)? [y/N]: " hook_ans
    if [[ "$hook_ans" =~ ^[Yy]$ ]]; then
        mkdir -p "$(dirname "$rc_file")" 2>/dev/null || true
        printf '\n[ -f "%s" ] && bash "%s"\n' "$SCRIPT_PATH" "$SCRIPT_PATH" >> "$rc_file"
        printf '%b[ ok ] autoboot armed -> %s%b\n' "$GREEN" "$rc_file" "$NC"
    else
        printf '%b[i] skipped autoboot hook.%b\n' "$GRAY" "$NC"
    fi
}

first_run_setup() {
    clear
    printf "%b" "${CYAN}"
    cat << "EOF"
   ▄███████▄   ███  ███   ███  ████████   ███      ███
   ███   ███   ███  ████  ███  ███        ███      ███
   ███   ███   ███  █████ ███  ███        ███      ███
   ███   ███   ███  ███ █████  ███        ███      ███
   ███   ███   ███  ███  ████  ███        ███      ███
  ▀███████▀    ███  ███   ███  ███        ████████████
       [ ZERO-DAY VAULT // INITIALIZATION ]
EOF
    printf "%b\n" "${DGREEN}+------------------------------------------------------------------+${NC}"
    printf "%b\n" "${DGREEN}|${WHITE} :: FIRST BOOT // FORGE ACCESS CIPHER ::                         ${DGREEN}|${NC}"
    printf "%b\n" "${DGREEN}+------------------------------------------------------------------+${NC}"
    printf "%b\n" "${GRAY} [i] sha256 vault: ${AUTH_FILE}${NC}"

    while true; do
        printf "\n%b(phantom@init)-[%bkey%b] $ %b" "$CYAN" "$GREEN" "$CYAN" "$NC"
        IFS= read -r -s p1
        printf "\n"

        if [ -z "$p1" ]; then
            printf "%b[err!] empty cipher rejected.%b\n" "$RED" "$NC"
            continue
        fi

        printf "%b(phantom@init)-[%bverify%b] $ %b" "$CYAN" "$GREEN" "$CYAN" "$NC"
        IFS= read -r -s p2
        printf "\n"

        if [ "$p1" != "$p2" ]; then
            printf "%b[err!] mismatch. retry.%b\n" "$RED" "$NC"
            continue
        fi

        local h
        h="$(hash_value "$p1")" || exit 1
        if save_auth_hash "$h"; then
            printf "%b[ ok ] cipher sealed.%b\n" "$GREEN" "$NC"
            hook_termux_boot
            sleep 0.6
            return 0
        else
            printf "%b[err!] write fault: %s%b\n" "$RED" "$AUTH_FILE" "$NC"
            exit 1
        fi
    done
}

change_password() {
    clear
    printf "%b" "${CYAN}"
    cat << "EOF"
   ███  ███  ████████  ███   ███   ▄███████▄   ███  ███
   ███ ███   ███        ███ ███    ███   ███   ███ ███
   ██████    ██████      █████     ███   ███   ██████
   ███ ███   ███          ███      ███   ███   ███ ███
   ███  ███  ████████     ███      ▀███████▀   ███  ███
       [ CRYPTO KEY ROTATION // SHA-256 RE-SEAL ]
EOF
    printf "%b\n" "${DGREEN}+------------------------------------------------------------------+${NC}"
    printf "%b\n" "${DGREEN}|${WHITE} :: ACCESS KEY ROTATION ::                                       ${DGREEN}|${NC}"
    printf "%b\n" "${DGREEN}+------------------------------------------------------------------+${NC}"

    printf "\n%b(phantom@key)-[%sold%s%b] $ %b" "$RED" "$YELLOW" "" "$RED" "$NC"
    IFS= read -r -s cur_pass
    printf "\n"

    if ! check_password "$cur_pass"; then
        printf "%b[err!] bad key. abort.%b\n" "$RED" "$NC"
        sleep 0.8
        return
    fi

    printf "%b(phantom@key)-[%bnew%b] $ %b" "$RED" "$GREEN" "$RED" "$NC"
    IFS= read -r -s new_pass1
    printf "\n"

    if [ -z "$new_pass1" ]; then
        printf "%b[err!] empty key rejected.%b\n" "$RED" "$NC"
        sleep 0.8
        return
    fi

    printf "%b(phantom@key)-[%bverify%b] $ %b" "$RED" "$GREEN" "$RED" "$NC"
    IFS= read -r -s new_pass2
    printf "\n"

    if [ "$new_pass1" != "$new_pass2" ]; then
        printf "%b[err!] mismatch. abort.%b\n" "$RED" "$NC"
        sleep 0.8
        return
    fi

    local new_hash
    new_hash="$(hash_value "$new_pass1")" || { sleep 0.8; return; }
    if save_auth_hash "$new_hash"; then
        printf "%b[ ok ] cipher rotated.%b\n" "$GREEN" "$NC"
    else
        printf "%b[err!] write fault.%b\n" "$RED" "$NC"
    fi
    sleep 0.8
}

load_autoboot() {
    if [ -r "$AUTOBOOT_FILE" ]; then
        . "$AUTOBOOT_FILE"
    fi
}

save_autoboot() {
    local target="$1"
    mkdir -p "$CONFIG_DIR" 2>/dev/null || return 1
    cat > "$AUTOBOOT_FILE" <<EOF
AUTOBOOT_TARGET="$target"
AUTOBOOT_DELAY="$AUTOBOOT_DELAY"
EOF
    AUTOBOOT_TARGET="$target"
}

autoboot_menu() {
    clear
    load_autoboot
    printf "%b" "${CYAN}"
    cat << "EOF"
    ▄███████▄  ███  ███  ████████   ▄███████▄
   ███   ███   ███  ███     ███    ███   ███
   █████████   ███  ███     ███    ███   ███
   ███   ███   ███  ███     ███    ███   ███
   ███   ███   ▀██████▀     ███    ▀███████▀
       [ AUTOBOOT MATRIX // TARGET LOCK ]
EOF
    printf "%b\n" "${GRAY}target: ${WHITE}${AUTOBOOT_TARGET}${GRAY} | grace: ${AUTOBOOT_DELAY}s${NC}"
    printf "%b\n" "${DGREEN}+------------------------------------------------------------------+${NC}"
    printf "%b\n" "  [00] none        -- disable autoboot"
    printf "%b\n" "  [01] host_shell  -- termux native shell"
    printf "%b\n" "  [02] ubuntu_lts  -- proot ubuntu userland"
    printf "%b\n" "  [03] debian_sec  -- proot debian environment"
    printf "%b\n" "  [04] black_arch  -- rolling arch container"
    printf "%b\n" "  [05] kali_nh     -- nethunter red-team chroot"
    printf "%b\n" "  [06] ghost_x11   -- termux-x11 + xfce4 :0"
    printf "%b\n" "${DGREEN}+------------------------------------------------------------------+${NC}"
    read -r -p $'\033[0;32mphantom\033[1;30m@\033[1;36mautoboot\033[1;30m# \033[0m' ab_choice
    case "$ab_choice" in
        0|00) save_autoboot "none" ;;
        1|01) save_autoboot "host_shell" ;;
        2|02) save_autoboot "ubuntu_lts" ;;
        3|03) save_autoboot "debian_sec" ;;
        4|04) save_autoboot "black_arch" ;;
        5|05) save_autoboot "kali_nh" ;;
        6|06) save_autoboot "ghost_x11" ;;
        *) return ;;
    esac
    printf "%b[ ok ] armed: %s%b\n" "$GREEN" "$AUTOBOOT_TARGET" "$NC"
    sleep 0.7
}

check_toolchain() {
    local cmd
    for cmd in proot-distro curl sha256sum openssl nethunter termux-x11 startxfce4; do
        if is_pkg_cmd "$cmd"; then
            printf "%b[ ok ] %s%b\n" "$GREEN" "$cmd" "$NC"
        else
            printf "%b[--] %s%b\n" "$GRAY" "$cmd" "$NC"
        fi
    done
}

reboot_loop() {
    clear
    printf "%b\n" "${DRED}>> SIGHUP // WIPING STACK & RELOADING CORE...${NC}"
    sleep 0.25
    if [ -r "$SCRIPT_PATH" ]; then
        exec bash "$SCRIPT_PATH"
    fi
    exit 1
}

loading_animation() {
    local name="$1"
    local color="$2"
    printf "%b[init] mounting vfs -> %s%b\n" "$GRAY" "$name" "$NC"
    sleep 0.12
    printf "\r%b[load] [####........] 0x1E (30%%)%b" "$color" "$NC"
    sleep 0.12
    printf "\r%b[load] [########....] 0x41 (65%%)%b" "$color" "$NC"
    sleep 0.12
    printf "\r%b[load] [############] 0x64 (100%%)%b\n" "$color" "$NC"
    printf "%b[ ok ] tty attached :: %s%b\n" "$GREEN" "$name" "$NC"
    sleep 0.15
}

load_auth
if [ -z "$PASS_HASH" ]; then
    first_run_setup
fi

clear
printf "%b" "${RED}"
cat << "EOF"
   ▄██████▄  ▀█████████▄   ▄████████ ▀████▄     ▄███▄
  ███    ███   ███    ███ ███    ███   ████▀   ▀███▀
  ███    ███   ███    ███ ███    █▀    ███▌    ███
  ███    ███  ▄███▄▄▄██▀  ███          ███▌    ███
▀███████████ ▀▀█████▀██▄  ███          ███▌    ███
  ███    ███   ███    ███ ███    █▄    ███     ███
  ███    ███   ███    ███ ███    ███   ███     ███
  ███    █▀  ▄████████▀   ████████▀    ▀█▀     ▀█▀
       [ RING-0 GATEKEEPER // PHANTOM-C2 ]
EOF
printf "%b\n" "${NC}"
printf "%b\n" "${DGREEN}+------------------------------------------------------------------+${NC}"
printf "%b\n" "${DGREEN}|${RED} [!] NODE: PHANTOM-BBS // UNAUTHORIZED ACCESS PROHIBITED         ${DGREEN}|${NC}"
printf "%b\n" "${DGREEN}|${GRAY} [i] carrier: 28.8k-v34-ssl // stream logging: ACTIVE           ${DGREEN}|${NC}"
printf "%b\n" "${DGREEN}+------------------------------------------------------------------+${NC}"

attempts=0
while true; do
    printf "\n%b(phantom@tty0)-[%bauth%b] $ %b" "$RED" "$GREEN" "$RED" "$NC"
    if ! IFS= read -r -s password; then
        continue
    fi
    printf "\n"

    if check_password "$password"; then
        UNLOCKED=1
        attempts=0
        printf "%b[ ok ] key accepted. dropping to console...%b\n" "$GREEN" "$NC"
        sleep 0.2
        break
    else
        attempts=$((attempts + 1))
        printf "%b[err!] access denied (bad key %d/%d)%b\n" "$RED" "$attempts" "$MAX_ATTEMPTS" "$NC"
        if [ "$attempts" -ge "$MAX_ATTEMPTS" ]; then
            printf "%b[lock] flood guard engaged -> sleep %ds%b\n" "$RED" "$LOCKOUT_SEC" "$NC"
            sleep "$LOCKOUT_SEC"
            attempts=0
        else
            sleep 0.2
        fi
    fi
done

[ "$UNLOCKED" -eq 1 ] || exit 1

load_autoboot
if [ "$AUTOBOOT_TARGET" != "none" ]; then
    printf "%b[auto] exec %s in %ds [ENTER=abort]%b\n" "$CYAN" "$AUTOBOOT_TARGET" "$AUTOBOOT_DELAY" "$NC"
    if read -r -t "$AUTOBOOT_DELAY" _cancel; then
        printf "%b[auto] aborted.%b\n" "$YELLOW" "$NC"
        sleep 0.3
    else
        case "$AUTOBOOT_TARGET" in
            host_shell) AUTOBOOT_CHOICE="01" ;;
            ubuntu_lts) AUTOBOOT_CHOICE="02" ;;
            debian_sec) AUTOBOOT_CHOICE="03" ;;
            black_arch) AUTOBOOT_CHOICE="04" ;;
            kali_nh)    AUTOBOOT_CHOICE="05" ;;
            ghost_x11)  AUTOBOOT_CHOICE="06" ;;
            *)          AUTOBOOT_CHOICE="" ;;
        esac
    fi
fi

while true; do
    if [ -n "$AUTOBOOT_CHOICE" ]; then
        os_choice="$AUTOBOOT_CHOICE"
        AUTOBOOT_CHOICE=""
    else
        clear
        ARCH_INFO="$(uname -m)"
        KERN_INFO="$(uname -r | cut -d'-' -f1)"
        printf "%b" "${GREEN}"
        cat << "EOF"
  ██████╗ ██╗  ██╗ █████╗ ███╗   ██╗████████╗ ██████╗ ███╗   ███╗
  ██╔══██╗██║  ██║██╔══██╗████╗  ██║╚══██╔══╝██╔═══██╗████╗ ████║
  ██████╔╝███████║███████║██╔██╗ ██║   ██║   ██║   ██║██╔████╔██║
  ██╔═══╝ ██╔══██║██╔══██║██║╚██╗██║   ██║   ██║   ██║██║╚██╔╝██║
  ██║     ██║  ██║██║  ██║██║ ╚████║   ██║   ╚██████╔╝██║ ╚═╝ ██║
  ╚═╝     ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═══╝   ╚═╝    ╚═════╝ ╚═╝     ╚═╝
                          [ C 2 - C O R E ]
EOF
        printf "%b\n" "${DGREEN}+------------------------------------------------------------------+${NC}"
        printf "%b\n" "${DGREEN}|${GRAY} host: ${WHITE}phantom-c2${GRAY} | arch: ${WHITE}${ARCH_INFO}${GRAY} | kern: ${WHITE}${KERN_INFO}${GRAY} | auto: ${CYAN}${AUTOBOOT_TARGET}${DGREEN}|${NC}"
        printf "%b\n" "${DGREEN}+------------------------------------------------------------------+${NC}"
        printf "%b\n" "${DGREEN}|${WHITE} :: SELECT TARGET SUBSYSTEM ::                                   ${DGREEN}|${NC}"
        printf "%b\n" "${DGREEN}+------------------------------------------------------------------+${NC}"
        printf "%b\n" "${DGREEN}|${GREEN}  [01] host_shell     -- termux native shell               ${GREEN}[ON]${DGREEN} |${NC}"
        printf "%b\n" "${DGREEN}|${UBUNTU}  [02] ubuntu_lts     -- proot ubuntu userland             ${GREEN}[ON]${DGREEN} |${NC}"
        printf "%b\n" "${DGREEN}|${DEBIAN}  [03] debian_sec     -- proot debian environment          ${GREEN}[ON]${DGREEN} |${NC}"
        printf "%b\n" "${DGREEN}|${ARCH}  [04] black_arch     -- rolling arch container            ${GREEN}[ON]${DGREEN} |${NC}"
        printf "%b\n" "${DGREEN}|${KALI}  [05] kali_nh        -- nethunter red-team chroot         ${GREEN}[ON]${DGREEN} |${NC}"
        printf "%b\n" "${DGREEN}|${YELLOW}  [06] ghost_x11      -- termux-x11 + xfce4 display :0     ${GREEN}[ON]${DGREEN} |${NC}"
        printf "%b\n" "${DGREEN}|${CYAN}  [07] passwd_cfg     -- rotate access cipher (sha256)          ${DGREEN}|${NC}"
        printf "%b\n" "${DGREEN}|${CYAN}  [08] autoboot_cfg   -- arm auto-exec target                   ${DGREEN}|${NC}"
        printf "%b\n" "${DGREEN}|${CYAN}  [09] toolchain_chk  -- inspect local binaries                 ${DGREEN}|${NC}"
        printf "%b\n" "${DGREEN}|${RED}  [00] nuke_reset     -- flush session & re-exec core           ${DGREEN}|${NC}"
        printf "%b\n" "${DGREEN}+------------------------------------------------------------------+${NC}"

        if ! IFS= read -r -p $'\033[0;32mphantom\033[1;30m@\033[1;31mc2\033[1;30m:\033[1;37m~\033[1;32m# \033[0m' os_choice; then
            continue
        fi
        printf "%b" "$NC"
        [ -z "$os_choice" ] && continue
    fi

    case "$os_choice" in
        1|01)
            clear
            loading_animation "HOST_SHELL" "$GREEN"
            clear
            printf "%b" "${GREEN}"
            cat << "EOF"
  ██╗  ██╗ ██████╗ ███████╗████████╗   ███████╗██╗  ██╗
  ██║  ██║██╔═══██╗██╔════╝╚══██╔══╝   ██╔════╝██║  ██║
  ███████║██║   ██║███████╗   ██║      ███████╗███████║
  ██╔══██║██║   ██║╚════██║   ██║      ╚════██║██╔══██║
  ██║  ██║╚██████╔╝███████║   ██║      ███████║██║  ██║
  ╚═╝  ╚═╝ ╚═════╝ ╚══════╝   ╚═╝      ╚══════╝╚═╝  ╚═╝
                 [ NATIVE TERMUX SHELL ]
EOF
            printf "%b\n" "${GRAY}------------------------------------------------------------------${NC}"
            printf "%b\n" "${GREEN} [+] subsys: HOST_SHELL | kernel: $(uname -r)${NC}"
            printf "%b\n" "${GRAY} [i] type 'exit' to return to phantom-c2.${NC}"
            printf "%b\n\n" "${GRAY}------------------------------------------------------------------${NC}"
            (
                trap - SIGINT SIGTSTP
                PS1='\[\033[0;32m\]root\[\033[1;30m\]@\[\033[1;32mph-host\[\033[1;30m\]:\[\033[1;37m\]\w\[\033[1;31m\]# \[\033[0m\]' bash --noprofile --norc
            )
            ;;
        2|02)
            clear
            loading_animation "UBUNTU_LTS" "$UBUNTU"
            (
                trap - SIGINT SIGTSTP
                proot-distro login ubuntu -- bash -c '
                    clear
                    printf "\033[38;5;208m"
                    cat << "EOF"
   ██╗   ██╗██████╗ ██╗   ██╗███╗   ██╗████████╗██╗   ██╗
   ██║   ██║██╔══██╗██║   ██║████╗  ██║╚══██╔══╝██║   ██║
   ██║   ██║██████╔╝██║   ██║██╔██╗ ██║   ██║   ██║   ██║
   ██║   ██║██╔══██╗██║   ██║██║╚██╗██║   ██║   ██║   ██║
   ╚██████╔╝██████╔╝╚██████╔╝██║ ╚████║   ██║   ╚██████╔╝
    ╚═════╝ ╚═════╝  ╚═════╝ ╚═╝  ╚═══╝   ╚═╝    ╚═════╝
                  [ PROOT USERLAND NODE ]
EOF
                    printf "\033[1;30m------------------------------------------------------------------\n"
                    printf "\033[38;5;208m [+] subsys: UBUNTU_LTS | arch: %s | kernel: %s\n" "$(uname -m)" "$(uname -r)"
                    printf "\033[1;30m [i] type \033[1;32mexit\033[1;30m to return to phantom-c2.\n"
                    printf "------------------------------------------------------------------\033[0m\n\n"
                    export PS1="\[\033[38;5;208m\]root@ubuntu\[\033[1;30m\]:\[\033[1;37m\]\w\[\033[1;31m\]# \[\e[0m\]"
                    exec bash --norc
                '
            )
            ;;
        3|03)
            clear
            loading_animation "DEBIAN_SEC" "$DEBIAN"
            (
                trap - SIGINT SIGTSTP
                proot-distro login debian -- bash -c '
                    clear
                    printf "\033[1;31m"
                    cat << "EOF"
   ██████╗ ███████╗██████╗ ██╗ █████╗ ███╗   ██╗
   ██╔══██╗██╔════╝██╔══██╗██║██╔══██╗████╗  ██║
   ██║  ██║█████╗  ██████╔╝██║███████║██╔██╗ ██║
   ██║  ██║██╔══╝  ██╔══██╗██║██╔══██║██║╚██╗██║
   ██████╔╝███████╗██████╔╝██║██║  ██║██║ ╚████║
   ╚═════╝ ╚══════╝╚═════╝ ╚═╝╚═╝  ╚═╝╚═╝  ╚═══╝
                 [ HARDENED PROOT NODE ]
EOF
                    printf "\033[1;30m------------------------------------------------------------------\n"
                    printf "\033[1;31m [+] subsys: DEBIAN_SEC | arch: %s | kernel: %s\n" "$(uname -m)" "$(uname -r)"
                    printf "\033[1;30m [i] type \033[1;32mexit\033[1;30m to return to phantom-c2.\n"
                    printf "------------------------------------------------------------------\033[0m\n\n"
                    export PS1="\[\033[1;31m\]root@debian\[\033[1;30m\]:\[\033[1;37m\]\w\[\033[1;37m\]# \[\e[0m\]"
                    exec bash --norc
                '
            )
            ;;
        4|04)
            clear
            loading_animation "BLACK_ARCH" "$ARCH"
            (
                trap - SIGINT SIGTSTP
                proot-distro login archlinux -- bash -c '
                    clear
                    printf "\033[1;34m"
                    cat << "EOF"
   █████╗ ██████╗  ██████╗██╗  ██╗██╗     ██╗███╗   ██╗██╗   ██╗██╗  ██╗
  ██╔══██╗██╔══██╗██╔════╝██║  ██║██║     ██║████╗  ██║██║   ██║╚██╗██╔╝
  ███████║██████╔╝██║     ███████║██║     ██║██╔██╗ ██║██║   ██║ ╚███╔╝
  ██╔══██║██╔══██╗██║     ██╔══██║██║     ██║██║╚██╗██║██║   ██║ ██╔██╗
  ██║  ██║██║  ██║╚██████╗██║  ██║███████╗██║██║ ╚████║╚██████╔╝██╔╝ ██╗
  ╚═╝  ╚═╝╚═╝  ╚═╝ ╚═════╝╚═╝  ╚═╝╚══════╝╚═╝╚═╝  ╚═══╝ ╚═════╝ ╚═╝  ╚═╝
                        [ BLACKARCH CONTAINER ]
EOF
                    printf "\033[1;30m------------------------------------------------------------------\n"
                    printf "\033[1;34m [+] subsys: BLACK_ARCH | arch: %s | kernel: %s\n" "$(uname -m)" "$(uname -r)"
                    printf "\033[1;30m [i] type \033[1;32mexit\033[1;30m to return to phantom-c2.\n"
                    printf "------------------------------------------------------------------\033[0m\n\n"
                    export PS1="\[\033[1;34m\]root@blackarch\[\033[1;30m\]:\[\033[1;37m\]\w\[\033[1;31m\]# \[\e[0m\]"
                    exec bash --norc
                '
            )
            ;;
        5|05)
            clear
            loading_animation "KALI_NETHUNTER" "$KALI"
            if [ -n "${PREFIX:-}" ] && [ -x "$PREFIX/bin/env" ] && [ -d "$HOME/kali-arm64/rootfs/usr/bin" ]; then
                cp -f "$PREFIX/bin/env" "$HOME/kali-arm64/rootfs/usr/bin/env" 2>/dev/null || true
                chmod 755 "$HOME/kali-arm64/rootfs/usr/bin/env" 2>/dev/null || true
            fi
            (
                trap - SIGINT SIGTSTP
                nethunter -r bash -c '
                    printf "kali\n" > /etc/hostname 2>/dev/null || true
                    clear
                    printf "\033[1;36m"
                    cat << "EOF"
   ██╗  ██╗ █████╗ ██╗     ██╗    ███╗   ██╗██╗  ██╗
   ██║ ██╔╝██╔══██╗██║     ██║    ████╗  ██║██║  ██║
   █████╔╝ ███████║██║     ██║    ██╔██╗ ██║███████║
   ██╔═██╗ ██╔══██║██║     ██║    ██║╚██╗██║██╔══██║
   ██║  ██╗██║  ██║███████╗██║    ██║ ╚████║██║  ██║
   ╚═╝  ╚═╝╚═╝  ╚═╝╚══════╝╚═╝    ╚═╝  ╚═══╝╚═╝  ╚═╝
                 [ RED-TEAM CHROOT CORE ]
EOF
                    printf "\033[1;30m------------------------------------------------------------------\n"
                    printf "\033[1;36m [+] host: kali-nethunter | uid: 0 | arch: %s | kernel: %s\n" "$(uname -m)" "$(uname -r)"
                    printf "\033[1;30m [i] type \033[1;32mexit\033[1;30m to return to phantom-c2.\n"
                    printf "------------------------------------------------------------------\033[0m\n\n"
                    export PS1="\[\e[1;31m\]root\[\e[1;30m\]@\[\e[1;36mkali\[\e[1;30m\]:\[\e[1;37m\]\w\[\e[1;36m\]# \[\e[0m\]"
                    exec bash --norc
                '
            )
            ;;
        6|06)
            clear
            loading_animation "GHOST_X11" "$YELLOW"
            pkill -u "$(id -u)" -f "termux-x11 :0" 2>/dev/null || true
            pkill -u "$(id -u)" -f "xfce4-session|xfce4-panel|xfdesktop|xfwm4" 2>/dev/null || true
            rm -rf "${TMPDIR:-/tmp}/.X11-unix/X0" "${TMPDIR:-/tmp}/.X0-lock" /tmp/.X11-unix/X0 /tmp/.X0-lock 2>/dev/null || true
            export XCURSOR_SIZE=64
            export XCURSOR_THEME=Adwaita
            printf "Xcursor.size: 64\nXcursor.theme: Adwaita\n" > "$HOME/.Xresources"
            xrdb -merge "$HOME/.Xresources" 2>/dev/null || true
            export DISPLAY=:0
            export PULSE_SERVER=127.0.0.1
            unset SESSION_MANAGER DBUS_SESSION_BUS_ADDRESS
            nohup termux-x11 :0 -ac -dpi 96 > "$HOME/.termux_x11.log" 2>&1 &
            sleep 1.5
            nohup dbus-run-session -- startxfce4 > "$HOME/.xfce4_x11.log" 2>&1 &
            clear
            printf "%b" "${YELLOW}"
            cat << "EOF"
   ██████╗ ██╗  ██╗ ██████╗ ███████╗████████╗   ██╗  ██╗ ██╗ ██╗
  ██╔════╝ ██║  ██║██╔═══██╗██╔════╝╚══██╔══╝   ╚██╗██╔╝███║███║
  ██║  ███╗███████║██║   ██║███████╗   ██║       ╚███╔╝ ╚██║╚██║
  ██║   ██║██╔══██║██║   ██║╚════██║   ██║       ██╔██╗  ██║ ██║
  ╚██████╔╝██║  ██║╚██████╔╝███████║   ██║      ██╔╝ ██╗ ██║ ██║
   ╚═════╝ ╚═╝  ╚═╝ ╚═════╝ ╚══════╝   ╚═╝      ╚═╝  ╚═╝ ╚═╝ ╚═╝
                    [ TERMUX-X11 DISPLAY :0 ]
EOF
            printf "%b\n" "${GRAY}------------------------------------------------------------------${NC}"
            printf "%b\n" "${GREEN} [ ok ] DISPLAY :0 UP (XFCE4)${NC}"
            printf "%b\n" "${WHITE} [i] switch to Termux:X11 app to view desktop.${NC}"
            printf "%b\n" "${GRAY} [i] log: ~/.xfce4_x11.log${NC}"
            printf "%b\n\n" "${GRAY}------------------------------------------------------------------${NC}"
            read -r -p "[ENTER]..."
            ;;
        7|07)
            change_password
            ;;
        8|08)
            autoboot_menu
            ;;
        9|09)
            clear
            check_toolchain
            read -r -p "[ENTER]..."
            ;;
        0|00)
            reboot_loop
            ;;
        *)
            ;;
    esac
done
