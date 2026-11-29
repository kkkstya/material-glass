#!/usr/bin/env python3
"""Material Glass build: regenerate every generated file from tokens/*.json.

Outputs (committed to the repository, so installing needs no Python):
  tokens/generated/scheme.json          resolved M3 color roles, light and dark
  color-schemes/MaterialGlass{Dark,Light}.colors
  plasma/shared/m3/Tokens.qml           tokens for QML plasmoids
  plasma/shared/m3/symbols/             Material Symbols used by QML, as SVG
  plasma/desktoptheme/material-glass-*/      Plasma styles (light, dark)
  plasma/look-and-feel/materialglass.*       Global Theme packages (dark, light)
  sddm/material-glass/components/m3/         SDDM copy of the shared QML components
  style/qqc2/org/kde/materialglass/m3/       QQC2 style copy of Tokens.qml
  gtk/{dark,light}/gtk-{3,4}.0/gtk.css  GTK overrides
  icons/material-glass/                      icon theme (Material Symbols)

Requires the `materialyoucolor` and `fonttools` packages (see tools/requirements.txt):
  python3 -m venv .venv && .venv/bin/pip install -r tools/requirements.txt
  .venv/bin/python tools/build.py
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

from m3build.colors import build_all  # noqa: E402
from m3build.desktoptheme import write_desktoptheme  # noqa: E402
from m3build.gtk import write_gtk  # noqa: E402
from m3build.icons import write_icons  # noqa: E402
from m3build.kdecolors import write_color_schemes  # noqa: E402
from m3build.lookandfeel import write_lookandfeel  # noqa: E402
from m3build.qmltokens import write_qml_tokens  # noqa: E402
from m3build.qqc2 import write_qqc2  # noqa: E402
from m3build.sddm import write_sddm  # noqa: E402
from m3build.symbols import write_symbols  # noqa: E402


def main() -> int:
    tokens_dir = ROOT / "tokens"
    color_tokens = json.loads((tokens_dir / "color.json").read_text())
    shape_tokens = json.loads((tokens_dir / "shape.json").read_text())

    schemes = build_all(color_tokens)
    generated = tokens_dir / "generated"
    generated.mkdir(exist_ok=True)
    (generated / "scheme.json").write_text(json.dumps(schemes, indent=2) + "\n")

    outputs = [generated / "scheme.json"]
    outputs += write_color_schemes(schemes, ROOT / "color-schemes")
    outputs += write_symbols(ROOT / "plasma" / "shared" / "m3" / "symbols")
    outputs.append(write_qml_tokens(schemes, tokens_dir, ROOT / "plasma" / "shared" / "m3" / "Tokens.qml"))
    outputs += write_desktoptheme(schemes, color_tokens, shape_tokens,
                                  ROOT / "plasma" / "desktoptheme")
    outputs += write_lookandfeel(ROOT / "plasma" / "look-and-feel")
    outputs += write_sddm(ROOT)
    outputs += write_qqc2(ROOT)
    outputs += write_gtk(schemes, shape_tokens, ROOT / "gtk")
    icons = write_icons(schemes, ROOT / "icons" / "material-glass")

    for path in outputs:
        print("wrote", path.relative_to(ROOT))
    print(f"wrote {len(icons)} files under icons/material-glass")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
