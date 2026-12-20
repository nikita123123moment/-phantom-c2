#!/usr/bin/env bash
set -u

SRC_SCRIPT="${1:-./phantom-c2.sh}"
INSTALL_DIR="$HOME/.local/share/phantom-c2"
TARGET_SCRIPT="$INSTALL_DIR/phantom-c2.sh"
BIN_LINK="$PREFIX/bin/phantom-c2"
RC_FILE="$HOME/.bashrc"

[ -f "$HOME/.zshrc" ] && RC_FILE="$HOME/.zshrc"

if [ ! -f "$SRC_SCRIPT" ]; then
    printf '\033[1;31m[err!] missing %s\033[0m\n' "$SRC_SCRIPT" >&2
    exit 1
fi

mkdir -p "$INSTALL_DIR" "$(dirname "$BIN_LINK")"
cp -f "$SRC_SCRIPT" "$TARGET_SCRIPT"
chmod 755 "$TARGET_SCRIPT"

cat > "$BIN_LINK" <<EOF
#!/usr/bin/env bash
exec bash "$TARGET_SCRIPT" "\$@"
EOF
chmod 755 "$BIN_LINK"

printf '\033[1;32m[ ok ] installed -> %s\033[0m\n' "$BIN_LINK"

read -r -p "put phantom-c2 into autoboot ($RC_FILE)? [y/N]: " ans
if [[ "$ans" =~ ^[Yy]$ ]]; then
    if ! grep -qF "phantom-c2" "$RC_FILE" 2>/dev/null; then
        printf '\ncommand -v phantom-c2 >/dev/null 2>&1 && phantom-c2\n' >> "$RC_FILE"
    fi
    printf '\033[1;32m[ ok ] autoboot enabled -> %s\033[0m\n' "$RC_FILE"
else
    printf '\033[1;33m[i] skipped. binary kept at %s\033[0m\n' "$BIN_LINK"
fi
