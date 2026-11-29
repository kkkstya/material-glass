"""Sync shared QML into the QtQuick Controls 2 style (style/qqc2/org/kde/materialglass).

The style reads its design tokens from m3/Tokens.qml, a copy of
plasma/shared/m3/Tokens.qml. Re-run after the tokens change:

    python3 -c "from pathlib import Path; from tools.m3build.qqc2 import write_qqc2; print(write_qqc2(Path('.')))"
"""

from __future__ import annotations

import shutil
from pathlib import Path

# (source relative to repo root, destination relative to the style's m3/ dir)
SHARED_FILES = [
    ("plasma/shared/m3/Tokens.qml", "Tokens.qml"),
]

STYLE_DIR = Path("style/qqc2/org/kde/materialglass")


def write_qqc2(root: Path) -> list[Path]:
    """Copy shared QML files into the style; return the written paths."""
    root = Path(root)
    dest_dir = root / STYLE_DIR / "m3"
    dest_dir.mkdir(parents=True, exist_ok=True)
    written: list[Path] = []
    for src_rel, dest_name in SHARED_FILES:
        dest = dest_dir / dest_name
        shutil.copyfile(root / src_rel, dest)
        written.append(dest)
    return written
