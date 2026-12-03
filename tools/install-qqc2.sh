#!/usr/bin/env bash
# Install (or --uninstall) the Material Glass QtQuick Controls 2 style for the current user.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/style/qqc2/org/kde/materialglass"
QML_DIR="${M3_QML_DIR:-$HOME/.local/lib/qt6/qml}"
DEST="$QML_DIR/org/kde/materialglass"
ENV_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/plasma-workspace/env"
ENV_FILE="$ENV_DIR/material-glass.sh"

if [[ "${1:-}" == "--uninstall" ]]; then
    rm -rf "$DEST"
    rm -f "$ENV_FILE"
    rmdir --ignore-fail-on-non-empty -p "$(dirname "$DEST")" 2>/dev/null || true
    echo "Removed $DEST and $ENV_FILE. Log out and back in to drop the style."
    exit 0
fi

[[ -d "$SRC" ]] || { echo "Missing $SRC" >&2; exit 1; }

mkdir -p "$DEST" "$ENV_DIR"
rm -rf "${DEST:?}/"*
# Before the rename the style was org.kde.plasmam3; its env script ran after ours and won.
rm -rf "$QML_DIR/org/kde/plasmam3"
rm -f "$ENV_DIR/plasma-m3.sh"
cp -r "$SRC/." "$DEST/"

cat > "$ENV_FILE" <<EOF
# Written by material-glass tools/install-qqc2.sh
export QT_QUICK_CONTROLS_STYLE=org.kde.materialglass
export QML_IMPORT_PATH="$QML_DIR\${QML_IMPORT_PATH:+:\$QML_IMPORT_PATH}"
export QML2_IMPORT_PATH="$QML_DIR\${QML2_IMPORT_PATH:+:\$QML2_IMPORT_PATH}"
EOF

echo "Installed style to $DEST"
echo "Wrote $ENV_FILE"
echo "Log out and back in (Plasma sources the env script at login)."
echo "To try without relogin: QT_QUICK_CONTROLS_STYLE=org.kde.materialglass QML_IMPORT_PATH=$QML_DIR systemsettings"
