#!/usr/bin/env bash
# install-fonts.sh - per-user font installer for the material-glass theme.
#
# Installs into ~/.local/share/fonts/material-glass/ :
#   * Google Sans Flex  (variable, SIL OFL 1.1)  - google/fonts, ofl/googlesansflex
#   * Google Sans       (variable, SIL OFL 1.1)  - google/fonts, ofl/googlesans
#   * Google Sans Code  (monospace, SIL OFL 1.1) - google/fonts, ofl/googlesanscode
#   * Material Symbols Rounded (variable, Apache 2.0) - google/material-design-icons
# License files are saved next to the fonts. Sources are pinned to commit SHAs
# so the result is reproducible. Nothing is downloaded into the repository.
#
# Usage: install-fonts.sh [--force] [--uninstall] [-h|--help]
set -euo pipefail

DEST="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/material-glass"
FONTS_SHA="5026800714d07231937d92eb4cceabf06e05d74e"
ICONS_SHA="10ecc14790612ca8fd164e3f4ffe9c16fc50d5b7"
FONTS_BASE="https://raw.githubusercontent.com/google/fonts/$FONTS_SHA/ofl"
ICONS_BASE="https://raw.githubusercontent.com/google/material-design-icons/$ICONS_SHA/variablefont"

# "<url>|<local file name>"  (brackets/commas are percent-encoded in URLs)
FILES=(
  "$FONTS_BASE/googlesansflex/GoogleSansFlex%5BROND%2Copsz%2Cslnt%2Cwdth%2Cwght%5D.ttf|GoogleSansFlex[ROND,opsz,slnt,wdth,wght].ttf"
  "$FONTS_BASE/googlesansflex/OFL.txt|GoogleSansFlex-OFL.txt"
  "$FONTS_BASE/googlesans/GoogleSans%5BGRAD%2Copsz%2Cwght%5D.ttf|GoogleSans[GRAD,opsz,wght].ttf"
  "$FONTS_BASE/googlesans/GoogleSans-Italic%5BGRAD%2Copsz%2Cwght%5D.ttf|GoogleSans-Italic[GRAD,opsz,wght].ttf"
  "$FONTS_BASE/googlesans/OFL.txt|GoogleSans-OFL.txt"
  "$FONTS_BASE/googlesanscode/GoogleSansCode%5Bwght%5D.ttf|GoogleSansCode[wght].ttf"
  "$FONTS_BASE/googlesanscode/GoogleSansCode-Italic%5Bwght%5D.ttf|GoogleSansCode-Italic[wght].ttf"
  "$FONTS_BASE/googlesanscode/OFL.txt|GoogleSansCode-OFL.txt"
  "$ICONS_BASE/MaterialSymbolsRounded%5BFILL%2CGRAD%2Copsz%2Cwght%5D.ttf|MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf"
  "https://raw.githubusercontent.com/google/material-design-icons/$ICONS_SHA/LICENSE|MaterialSymbols-LICENSE-Apache-2.0.txt"
)

force=0
for arg in "$@"; do
  case "$arg" in
    --force) force=1 ;;
    --uninstall)
      echo "Removing $DEST"
      rm -rf "$DEST"
      fc-cache -f
      echo "Done."
      exit 0 ;;
    -h|--help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

command -v curl >/dev/null || { echo "curl is required" >&2; exit 1; }
mkdir -p "$DEST"

for entry in "${FILES[@]}"; do
  url="${entry%%|*}"
  name="${entry##*|}"
  target="$DEST/$name"
  if [[ -s "$target" && $force -eq 0 ]]; then
    echo "skip     $name (already present)"
    continue
  fi
  echo "download $name"
  tmp="$(mktemp "$DEST/.part.XXXXXX")"
  if curl -fsSL --retry 3 -o "$tmp" "$url"; then
    mv "$tmp" "$target"
    chmod 644 "$target"
  else
    rm -f "$tmp"
    echo "FAILED: $url" >&2
    exit 1
  fi
done

echo "Refreshing font cache..."
fc-cache -f "$DEST"
echo "Installed to $DEST"
