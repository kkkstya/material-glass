#!/usr/bin/env bash
# install.sh - per-user installer for Plasma M3.
#
# Installs into ~/.local/share (nothing system-wide, no sudo):
#   color schemes, the Plasma style, the plasmoids and the Global Themes.
# By default it only installs files. Applying is opt-in:
#
#   ./install.sh                     install / update files
#   ./install.sh --fonts             also install Google Sans, Google Sans Code,
#                                    Material Symbols and set them as KDE fonts
#   ./install.sh --apply dark|light  apply the Global Theme (keeps your panels)
#   ./install.sh --apply dark --layout
#                                    apply it AND replace your panels with the
#                                    two Plasma M3 islands (your current panel
#                                    layout is lost)
#   ./install.sh --uninstall         remove everything this script installed
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
STAGE="$ROOT/build/stage"
PLASMOIDS=(plasmam3.launcher plasmam3.quicksettings)
LNF=(plasmam3.dark.desktop plasmam3.light.desktop)

fonts=0 apply="" layout=0 uninstall=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --fonts) fonts=1 ;;
    --apply)
      if [[ $# -lt 2 ]]; then
        echo "--apply expects 'dark' or 'light'" >&2
        exit 2
      fi
      apply="$2"
      shift ;;
    --layout) layout=1 ;;
    --uninstall) uninstall=1 ;;
    -h|--help) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

if [[ -n "$apply" && "$apply" != dark && "$apply" != light ]]; then
  echo "--apply expects 'dark' or 'light'" >&2
  exit 2
fi

if [[ $uninstall -eq 1 ]]; then
  for id in "${PLASMOIDS[@]}"; do
    kpackagetool6 --type Plasma/Applet --remove "$id" >/dev/null 2>&1 || true
  done
  rm -rf "$DATA/plasma/desktoptheme/plasma-m3"
  for id in "${LNF[@]}"; do rm -rf "$DATA/plasma/look-and-feel/$id"; done
  rm -f "$DATA/color-schemes/PlasmaM3Dark.colors" "$DATA/color-schemes/PlasmaM3Light.colors"
  echo "Plasma M3 removed. Fonts stay; remove them with tools/install-fonts.sh --uninstall."
  exit 0
fi

echo "Color schemes"
mkdir -p "$DATA/color-schemes"
cp "$ROOT"/color-schemes/*.colors "$DATA/color-schemes/"

echo "Plasma style"
rm -rf "$DATA/plasma/desktoptheme/plasma-m3"
mkdir -p "$DATA/plasma/desktoptheme"
cp -r "$ROOT/plasma/desktoptheme/plasma-m3" "$DATA/plasma/desktoptheme/"

echo "Plasmoids"
rm -rf "$STAGE"
mkdir -p "$STAGE"
for id in "${PLASMOIDS[@]}"; do
  # Each package gets its own copy of the shared M3 components (contents/ui/m3).
  cp -r "$ROOT/plasma/plasmoids/$id" "$STAGE/"
  cp -r "$ROOT/plasma/shared/m3" "$STAGE/$id/contents/ui/m3"
  if kpackagetool6 --type Plasma/Applet --show "$id" >/dev/null 2>&1; then
    kpackagetool6 --type Plasma/Applet --upgrade "$STAGE/$id" >/dev/null
  else
    kpackagetool6 --type Plasma/Applet --install "$STAGE/$id" >/dev/null
  fi
  echo "  $id"
done

echo "Global Themes"
mkdir -p "$DATA/plasma/look-and-feel"
for id in "${LNF[@]}"; do
  rm -rf "$DATA/plasma/look-and-feel/$id"
  cp -r "$ROOT/plasma/look-and-feel/$id" "$DATA/plasma/look-and-feel/"
done

if [[ $fonts -eq 1 ]]; then
  echo "Fonts"
  "$ROOT/tools/install-fonts.sh"
  kwriteconfig6 --file kdeglobals --group General --key font "Google Sans,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group General --key menuFont "Google Sans,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group General --key toolBarFont "Google Sans,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group General --key smallestReadableFont "Google Sans,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group General --key fixed "Google Sans Code,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group WM --key activeFont "Google Sans,10,-1,5,500,0,0,0,0,0,0,0,0,0,0,1"
fi

if [[ -n "$apply" ]]; then
  id="plasmam3.$apply.desktop"
  if [[ $layout -eq 1 ]]; then
    echo "Applying $id with the island layout (replaces your panels)"
    plasma-apply-lookandfeel --apply "$id" --resetLayout
  else
    echo "Applying $id (panels unchanged)"
    plasma-apply-lookandfeel --apply "$id"
  fi
fi

echo "Done. If a plasmoid does not update, restart Plasma: systemctl --user restart plasma-plasmashell"
