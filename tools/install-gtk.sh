#!/usr/bin/env bash
# Install Material Glass GTK CSS overrides for the current user.
#
# Usage: tools/install-gtk.sh dark|light
#        tools/install-gtk.sh --uninstall
#
# The user's own ~/.config/gtk-{3,4}.0/gtk.css is never replaced: our CSS is
# copied to material-glass.css next to it and a single @import line is added at the
# top of gtk.css. KDE's GTK settings module may manage settings.ini in these
# directories, but it does not touch gtk.css.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
IMPORT='@import url("material-glass.css");'
VERSIONS=(gtk-4.0 gtk-3.0)

usage() { echo "usage: $0 dark|light|--uninstall" >&2; exit 1; }
[ $# -eq 1 ] || usage

uninstall() {
  local v dir
  for v in "${VERSIONS[@]}"; do
    dir="$CONF/$v"
    if [ -f "$dir/gtk.css" ] && grep -qxF "$IMPORT" "$dir/gtk.css"; then
      local tmp
      tmp="$(mktemp "$dir/.gtk.css.XXXXXX")"
      grep -vxF "$IMPORT" "$dir/gtk.css" > "$tmp" || true
      cat "$tmp" > "$dir/gtk.css"
      rm -f "$tmp"
    fi
    rm -f "$dir/material-glass.css" "$dir/material-glass-light.css" "$dir/material-glass-dark.css"
  done
  echo "Material Glass GTK CSS removed."
}

install_variant() {
  local variant="$1" v src dir tmp cache_var cache_src
  for v in "${VERSIONS[@]}"; do
    src="$ROOT/gtk/$variant/$v/gtk.css"
    [ -f "$src" ] || { echo "missing $src (run tools/build.py first)" >&2; exit 1; }
    dir="$CONF/$v"
    mkdir -p "$dir"
    cp "$src" "$dir/material-glass.css"
    for cache_var in light dark; do
      cache_src="$ROOT/gtk/$cache_var/$v/gtk.css"
      [ -f "$cache_src" ] && cp "$cache_src" "$dir/material-glass-$cache_var.css"
    done
    if [ ! -f "$dir/gtk.css" ]; then
      printf '%s\n' "$IMPORT" > "$dir/gtk.css"
    else
      tmp="$(mktemp "$dir/.gtk.css.XXXXXX")"
      awk -v imp="$IMPORT" '
        $0 == imp { next }
        {
          lines[++n] = $0
          if ($0 ~ /^[[:space:]]*@import[[:space:]]/) {
            last_import = n
          }
        }
        END {
          if (n == 0) {
            print imp
          } else if (last_import == 0) {
            print imp
            for (i = 1; i <= n; i++) print lines[i]
          } else {
            for (i = 1; i <= n; i++) {
              print lines[i]
              if (i == last_import) print imp
            }
          }
        }
      ' "$dir/gtk.css" > "$tmp"
      cat "$tmp" > "$dir/gtk.css"
      rm -f "$tmp"
    fi
  done
  echo "Material Glass GTK CSS ($variant) installed in $CONF/gtk-{3,4}.0/."
}

case "$1" in
  --uninstall) uninstall ;;
  dark|light) install_variant "$1" ;;
  *) usage ;;
esac
