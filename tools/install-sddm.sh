#!/usr/bin/env bash
# install-sddm.sh - safe installer and pre-flight verifier for the Material Glass SDDM theme.
#
# Usage:
#   ./tools/install-sddm.sh --test-only   verify Qt6 greeter & theme without root
#   sudo ./tools/install-sddm.sh          verify, install theme + fonts, and enable it
#   sudo ./tools/install-sddm.sh --uninstall
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/sddm/material-glass"
DST="/usr/share/sddm/themes/material-glass"
CONF_DIR="/etc/sddm.conf.d"
CONF_FILE="$CONF_DIR/90-material-glass.conf"
OLD_CONF_FILE="$CONF_DIR/10-material-glass.conf"
FONT_DST="/usr/local/share/fonts/material-glass"

mode="install"
case "${1:-}" in
  "") ;;
  --test-only) mode="test" ;;
  --uninstall) mode="uninstall" ;;
  -h|--help) sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *) echo "Unknown option: $1" >&2; exit 2 ;;
esac

if [[ "$mode" == "uninstall" ]]; then
  [[ $EUID -eq 0 ]] || { echo "Run with sudo: sudo $0 --uninstall" >&2; exit 1; }
  rm -rf "$DST" "$CONF_FILE" "$OLD_CONF_FILE" "$FONT_DST"
  fc-cache -f >/dev/null 2>&1 || true
  echo "Material Glass SDDM theme removed."
  exit 0
fi

# 1. Check Qt6 SDDM greeter availability (SDDM < 0.21 / Qt5-only cannot load Qt6 themes).
GREETER="$(command -v sddm-greeter-qt6 || true)"
if [[ -z "$GREETER" ]]; then
  echo "ERROR: sddm-greeter-qt6 not found." >&2
  echo "This system appears to use Qt5-only SDDM (< 0.21). Activating a Qt6 theme would cause a white screen." >&2
  echo "Install SDDM >= 0.21 with Qt6 support before enabling Material Glass SDDM." >&2
  exit 1
fi
echo "[ok] Found Qt6 greeter: $GREETER"

run_qml_check() {
  local theme_dir="$1"
  local label="$2"
  shift 2
  local log
  log="$(mktemp)"
  # Run greeter briefly offscreen; SIGTERM from timeout is expected (exit 124).
  set +e
  timeout 3 env QT_QPA_PLATFORM=offscreen "$@" "$GREETER" --test-mode --theme "$theme_dir" >"$log" 2>&1
  local rc=$?
  set -e

  if [[ $rc -ne 0 && $rc -ne 124 && $rc -ne 143 ]]; then
    echo "ERROR: sddm-greeter-qt6 crashed during $label check (exit $rc):" >&2
    cat "$log" >&2
    rm -f "$log"
    return 1
  fi

  # Ignore the expected test-mode QLocalSocket / window mask notices, fail on any QML error.
  if grep -E "(file:///.*\.qml:[0-9]+|is not installed|is not a type|Cannot assign|TypeError:|ReferenceError:|SyntaxError:|QQmlComponent: Component is not ready)" "$log" >/dev/null; then
    echo "ERROR: QML errors detected during $label check:" >&2
    cat "$log" >&2
    rm -f "$log"
    return 1
  fi

  rm -f "$log"
  echo "[ok] Pre-flight QML check passed ($label)"
}

# 2. Pre-flight test on source tree in both default and software-rendering modes.
run_qml_check "$SRC" "default offscreen"
run_qml_check "$SRC" "software renderer (QT_QUICK_BACKEND=software)" QT_QUICK_BACKEND=software

if [[ "$mode" == "test" ]]; then
  echo "All SDDM pre-flight checks passed. To install system-wide, run:"
  echo "  sudo \"$ROOT/tools/install-sddm.sh\""
  exit 0
fi

# 3. Root install with clean replacement and world-readable permissions for user 'sddm'.
[[ $EUID -eq 0 ]] || { echo "Run with sudo: sudo $0" >&2; exit 1; }

echo "Installing SDDM theme to $DST"
rm -rf "$DST"
mkdir -p "$(dirname "$DST")"
cp -a "$SRC" "$DST"
chown -R root:root "$DST"
chmod -R a+rX "$DST"

# Verify user 'sddm' (if present) can actually read Main.qml.
if id -u sddm >/dev/null 2>&1; then
  if ! su -s /bin/sh sddm -c "test -r '$DST/Main.qml' && test -r '$DST/components/m3/Tokens.qml'"; then
    echo "ERROR: user 'sddm' cannot read $DST/Main.qml (check parent directory permissions)." >&2
    rm -rf "$DST"
    exit 1
  fi
  echo "[ok] Verified user 'sddm' can read theme files"
fi

# 4. Post-install verification on the installed path before touching /etc/sddm.conf.d.
if ! run_qml_check "$DST" "installed path" || ! run_qml_check "$DST" "installed software mode" QT_QUICK_BACKEND=software; then
  echo "Aborting before activating theme in $CONF_DIR so your login screen stays safe." >&2
  exit 1
fi

# 5. Copy Google Sans fonts system-wide if the invoking user installed them.
INVOKING_HOME="$HOME"
if [[ -n "${SUDO_USER:-}" ]]; then
  INVOKING_HOME="$(getent passwd "$SUDO_USER" | cut -d: -f6 || echo "$HOME")"
fi
USER_FONTS="$INVOKING_HOME/.local/share/fonts/material-glass"
if compgen -G "$USER_FONTS/*.ttf" >/dev/null 2>&1; then
  echo "Installing Google Sans fonts system-wide to $FONT_DST"
  mkdir -p "$FONT_DST"
  cp -f "$USER_FONTS"/*.ttf "$FONT_DST/"
  chown -R root:root "$FONT_DST"
  chmod -R a+rX "$FONT_DST"
  fc-cache -f >/dev/null 2>&1 || true
else
  echo "[warn] User fonts not found in $USER_FONTS (run ./install.sh --fonts first for Google Sans on login screen)."
fi

# 6. Activate theme and warn about conflicting Current= overrides (e.g. 10-nvidia.conf).
mkdir -p "$CONF_DIR"
rm -f "$OLD_CONF_FILE"
cat > "$CONF_FILE" <<'EOF'
# Managed by material-glass/tools/install-sddm.sh
[Theme]
Current=material-glass
EOF
chmod 644 "$CONF_FILE"

conflicts="$(grep -rnE '^[[:space:]]*Current[[:space:]]*=' "$CONF_DIR" 2>/dev/null | grep -v "^$CONF_FILE:" || true)"
if [[ -n "$conflicts" ]]; then
  echo ""
  echo "[warn] Other SDDM config files also set Current=:"
  echo "$conflicts"
  echo "       SDDM loads files in lexical order; anything sorting AFTER 90-material-glass.conf"
  echo "       (or a hardcoded empty Current= in 10-nvidia.conf if sorted later) can override this theme."
fi

echo ""
echo "Material Glass SDDM theme installed and verified."
echo "Preview interactively anytime with:"
echo "  sddm-greeter-qt6 --test-mode --theme $DST"
