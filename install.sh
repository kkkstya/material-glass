#!/usr/bin/env bash
# install.sh - per-user installer for Material Glass.
#
# Installs into ~/.local (nothing system-wide, no sudo):
#   color schemes, the Plasma style, the plasmoids, and the Global Themes.
# Everything else is opt-in:
#
#   ./install.sh                     install / update files
#   ./install.sh --fonts             also install Google Sans, Google Sans Code,
#                                    Material Symbols and set them as KDE fonts
#   ./install.sh --gtk dark|light    GTK 3/4 overrides (keeps your own gtk.css)
#   ./install.sh --qqc2              M3 QtQuick Controls style for Kirigami apps
#   ./install.sh --native            build and install the C++ parts (window
#                                    decoration, widget style, Liquid Glass effect)
#   ./install.sh --glass             switch KWin from its Blur effect to Liquid Glass
#                                    (needs --native and a new login first)
#   ./install.sh --blur              switch back to KWin's standard Blur (default)
#   ./install.sh --apply light|dark  apply the Global Theme (keeps your panels); also
#                                    sets Google Sans as KDE font when it is installed
#   ./install.sh --apply light --layout
#                                    apply it AND replace your panels with the
#                                    two Material Glass islands (your current panel
#                                    layout is lost)
#   ./install.sh --switch-layout islands|shelf
#                                    switch panel layout live without resetting
#                                    your desktop widgets
#   ./install.sh --sddm              run SDDM pre-flight checks and print the sudo install command
#   ./install.sh --check             verify Qt, Plasma, QML modules, and build tools on this machine
#   ./install.sh --uninstall         remove everything this script installed
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
STAGE="$ROOT/build/stage"
ENV_DIR="$HOME/.config/plasma-workspace/env"
PLASMOIDS=(
  materialglass.launcher
  materialglass.quicksettings
  materialglass.divider
  materialglass.clock
  materialglass.media
  materialglass.ataglance
  materialglass.sysmonitor
  materialglass.calendar
  materialglass.tasks
  materialglass.gmail
  materialglass.gemini
)
STYLES=(material-glass-light material-glass-dark)
LNF=(materialglass.dark.desktop materialglass.light.desktop)

fonts=0 apply="" layout=0 switch_layout="" uninstall=0 gtk="" qqc2=0 native=0 glass=0 blur=0 sddm=0 check=0
need_value() {
  if [[ $# -lt 2 || ( "$2" != dark && "$2" != light ) ]]; then
    echo "$1 expects 'dark' or 'light'" >&2
    exit 2
  fi
}
while [[ $# -gt 0 ]]; do
  case "$1" in
    --fonts) fonts=1 ;;
    --apply) need_value "$@"; apply="$2"; shift ;;
    --gtk) need_value "$@"; gtk="$2"; shift ;;
    --layout) layout=1 ;;
    --switch-layout)
      if [[ $# -lt 2 ]]; then echo "--switch-layout expects islands|shelf" >&2; exit 2; fi
      switch_layout="$2"; shift ;;
    --qqc2) qqc2=1 ;;
    --native) native=1 ;;
    --glass) glass=1 ;;
    --blur) blur=1 ;;
    --sddm) sddm=1 ;;
    --check) check=1 ;;
    --uninstall) uninstall=1 ;;
    -h|--help) sed -n '2,29p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

if [[ $check -eq 1 ]]; then
  echo "Material Glass environment check"
  echo "  Session: ${XDG_SESSION_TYPE:-unknown} (${XDG_CURRENT_DESKTOP:-unknown})"
  for cmd in plasmashell kpackagetool6 plasma-apply-lookandfeel qdbus6 kwriteconfig6 sddm-greeter-qt6 cmake ninja; do
    if command -v "$cmd" >/dev/null 2>&1; then
      printf "  [ok]   %s (%s)\n" "$cmd" "$(command -v "$cmd")"
    else
      printf "  [miss] %s\n" "$cmd"
    fi
  done
  if command -v plasmashell >/dev/null 2>&1; then
    echo "  Plasma: $(plasmashell --version 2>/dev/null || echo unknown)"
  fi
  if command -v qtdiag6 >/dev/null 2>&1; then
    echo "  Qt:     $(qtdiag6 2>/dev/null | head -n 1 || echo unknown)"
  fi
  if grep -qxF "Google Sans" <<<"$(fc-list : family 2>/dev/null)"; then
    echo "  [ok]   Google Sans font installed"
  else
    echo "  [warn] Google Sans not installed (run ./install.sh --fonts)"
  fi
  if command -v sddm-greeter-qt6 >/dev/null 2>&1; then
    "$ROOT/tools/install-sddm.sh" --test-only || true
  fi
  exit 0
fi

if [[ $uninstall -eq 1 ]]; then
  # Google widgets: revoke the sign-in, forget the OAuth client and the cached answers.
  python3 "$ROOT/plasma/shared/m3/google.py" reset >/dev/null 2>&1 || true
  for id in "${PLASMOIDS[@]}"; do
    kpackagetool6 --type Plasma/Applet --remove "$id" >/dev/null 2>&1 || true
  done
  for id in "${STYLES[@]}" material-glass; do rm -rf "$DATA/plasma/desktoptheme/$id"; done
  rm -rf "$DATA/icons/material-glass"
  # Web widgets (Gemini): cookies, page cache and snapshots.
  rm -rf "$DATA/material-glass/web" "${XDG_CACHE_HOME:-$HOME/.cache}/material-glass"
  for id in "${LNF[@]}"; do rm -rf "$DATA/plasma/look-and-feel/$id"; done
  rm -f "$DATA/color-schemes/MaterialGlassDark.colors" "$DATA/color-schemes/MaterialGlassLight.colors"
  "$ROOT/tools/install-gtk.sh" --uninstall >/dev/null 2>&1 || true
  "$ROOT/tools/install-qqc2.sh" --uninstall >/dev/null 2>&1 || true
  if [[ -f "$ROOT/build/native/install_manifest.txt" ]]; then
    xargs -d '\n' rm -f < "$ROOT/build/native/install_manifest.txt"
  fi
  rm -f "$ENV_DIR/material-glass-native.sh"
  kwriteconfig6 --file kwinrc --group Plugins --key materialglass_glassEnabled false
  kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled true
  qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
  echo "Material Glass removed (KWin Blur is enabled again). Fonts stay; remove them with tools/install-fonts.sh --uninstall."
  exit 0
fi

echo "Color schemes"
mkdir -p "$DATA/color-schemes"
cp "$ROOT"/color-schemes/*.colors "$DATA/color-schemes/"

echo "Plasma styles"
mkdir -p "$DATA/plasma/desktoptheme"
rm -rf "$DATA/plasma/desktoptheme/material-glass"   # single theme of earlier versions
for id in "${STYLES[@]}"; do
  rm -rf "$DATA/plasma/desktoptheme/$id"
  cp -r "$ROOT/plasma/desktoptheme/$id" "$DATA/plasma/desktoptheme/"
done
rm -f "${XDG_CACHE_HOME:-$HOME/.cache}"/plasma_theme_material-glass*.kcache

# Remove any custom icon theme left over from earlier versions (use stock Plasma Breeze icons).
if [[ -d "$DATA/icons/material-glass" ]]; then
  rm -rf "$DATA/icons/material-glass"
  rm -f "${XDG_CACHE_HOME:-$HOME/.cache}/icon-cache.kcache"
fi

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

mkdir -p "$DATA/material-glass"
install -m 755 "$ROOT/tools/switch-layout.sh" "$DATA/material-glass/switch-layout.sh"

set_kde_fonts() {
  kwriteconfig6 --file kdeglobals --group General --key font "Google Sans,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group General --key menuFont "Google Sans,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group General --key toolBarFont "Google Sans,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group General --key smallestReadableFont "Google Sans,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group General --key fixed "Google Sans Code,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file kdeglobals --group WM --key activeFont "Google Sans,10,-1,5,500,0,0,0,0,0,0,0,0,0,0,1"
}

if [[ $fonts -eq 1 ]]; then
  echo "Fonts"
  "$ROOT/tools/install-fonts.sh"
  set_kde_fonts
fi

if [[ -n "$gtk" ]]; then
  echo "GTK ($gtk)"
  "$ROOT/tools/install-gtk.sh" "$gtk"
fi

if [[ $qqc2 -eq 1 ]]; then
  echo "QtQuick Controls style"
  "$ROOT/tools/install-qqc2.sh"
fi

if [[ $native -eq 1 ]]; then
  echo "Native components (decoration, widget style, Liquid Glass)"
  cmake -S "$ROOT" -B "$ROOT/build/native" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$HOME/.local"
  cmake --build "$ROOT/build/native"
  cmake --install "$ROOT/build/native"
  # Make Plasma, KWin and Qt find plugins installed under ~/.local at the next login.
  plugindirs="$(grep '/plugins/' "$ROOT/build/native/install_manifest.txt" | awk -F'/plugins/' '{print $1 "/plugins"}' | sort -u | paste -sd: -)"
  mkdir -p "$ENV_DIR"
  rm -f "$ENV_DIR/plasma-m3-native.sh"   # written before the project was renamed
  cat > "$ENV_DIR/material-glass-native.sh" <<EOF
# Written by material-glass/install.sh --native
export QT_PLUGIN_PATH="$plugindirs\${QT_PLUGIN_PATH:+:\$QT_PLUGIN_PATH}"
EOF
  echo "  Plugins in $plugindirs; log out and back in to load them."
fi

# Liquid Glass and KWin Blur both provide the blur protocol: exactly one must be on.
# Switch only when KWin can load our plugin, otherwise the desktop loses all blur.
if [[ $glass -eq 1 ]]; then
  glass_plugin="$(grep -s -m1 'kwin/effects/plugins/materialglass_glass.so' "$ROOT/build/native/install_manifest.txt" || true)"
  if [[ -z "$glass_plugin" || ! -f "$glass_plugin" ]]; then
    echo "Liquid Glass is not installed: run ./install.sh --native, log out and back in, then --glass." >&2
    exit 1
  fi
  if ! qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.listOfEffects 2>/dev/null | grep -qx materialglass_glass; then
    echo "KWin does not see materialglass_glass yet (QT_PLUGIN_PATH is read at login). Log out and back in, then run --glass again." >&2
    exit 1
  fi
  echo "Liquid Glass: disabling KWin Blur, enabling materialglass_glass"
  kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled false
  kwriteconfig6 --file kwinrc --group Plugins --key materialglass_glassEnabled true
  qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
fi

if [[ $blur -eq 1 ]]; then
  echo "KWin Blur: enabling Blur, disabling materialglass_glass"
  kwriteconfig6 --file kwinrc --group Plugins --key materialglass_glassEnabled false
  kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled true
  qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
fi

if [[ -n "$apply" ]]; then
  id="materialglass.$apply.desktop"
  # Ensure user-installed Qt/Plasma/KWin plugins are on QT_PLUGIN_PATH in-process
  # before plasma-apply-lookandfeel validates widgetStyle=MaterialGlass.
  plugin_candidates=(
    "$HOME/.local/lib/x86_64-linux-gnu/plugins"
    "$HOME/.local/lib64/plugins"
    "$HOME/.local/lib/plugins"
  )
  if [[ -f "$ROOT/build/native/install_manifest.txt" ]]; then
    while IFS= read -r mdir; do
      [[ -n "$mdir" ]] && plugin_candidates+=("$mdir")
    done < <(grep '/plugins/' "$ROOT/build/native/install_manifest.txt" | awk -F'/plugins/' '{print $1 "/plugins"}' | sort -u)
  fi
  has_materialglass_style=0
  for pdir in "${plugin_candidates[@]}"; do
    if [[ -d "$pdir" ]]; then
      case ":${QT_PLUGIN_PATH:-}:" in
        *":$pdir:"*) ;;
        *) QT_PLUGIN_PATH="$pdir${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}" ;;
      esac
      if [[ -f "$pdir/styles/materialglass.so" ]]; then
        has_materialglass_style=1
      fi
    fi
  done
  if [[ -n "${QT_PLUGIN_PATH:-}" ]]; then
    export QT_PLUGIN_PATH
  fi

  if grep -qxF "Google Sans" <<<"$(fc-list : family)"; then
    echo "KDE fonts: Google Sans / Google Sans Code"
    set_kde_fonts
  else
    echo "Google Sans is not installed; run with --fonts to install and use it."
  fi
  if [[ $layout -eq 1 ]]; then
    echo "Applying $id with the island layout (replaces your panels)"
    plasma-apply-lookandfeel --apply "$id" --resetLayout
  else
    echo "Applying $id (panels unchanged)"
    plasma-apply-lookandfeel --apply "$id"
  fi
  if [[ $has_materialglass_style -eq 1 ]]; then
    current_style="$(kreadconfig6 --file kdeglobals --group KDE --key widgetStyle || true)"
    if [[ "$current_style" != "MaterialGlass" ]]; then
      kwriteconfig6 --file "${XDG_CONFIG_HOME:-$HOME/.config}/kdedefaults/kdeglobals" --group KDE --key widgetStyle MaterialGlass
      current_style="$(kreadconfig6 --file kdeglobals --group KDE --key widgetStyle || true)"
      if [[ "$current_style" != "MaterialGlass" ]]; then
        kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle MaterialGlass
        current_style="$(kreadconfig6 --file kdeglobals --group KDE --key widgetStyle || true)"
      fi
    fi
    if [[ "$current_style" != "MaterialGlass" ]]; then
      echo "Warning: widgetStyle is '$current_style' instead of 'MaterialGlass'" >&2
    else
      echo "Widget style: MaterialGlass"
    fi
  fi
fi

if [[ $sddm -eq 1 ]]; then
  echo ""
  echo "Running SDDM pre-flight checks..."
  "$ROOT/tools/install-sddm.sh" --test-only
fi

if [[ -n "$switch_layout" ]]; then
  echo "Panel layout ($switch_layout)"
  "$ROOT/tools/switch-layout.sh" "$switch_layout"
fi

echo "Done. If a plasmoid does not update, restart Plasma: systemctl --user restart plasma-plasmashell"
