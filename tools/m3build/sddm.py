"""Generate the SDDM theme's copy of the shared QML component library.

plasma/shared/m3/*.qml stays the single source. The greeter always runs the
dark scheme and must not depend on the Plasma color-scheme machinery, so the
copied Tokens.qml and GeminiRim.qml are patched: the Kirigami import is dropped,
`dark` is fixed to true and the animation switch is fixed to on.
"""

from __future__ import annotations

from pathlib import Path

SHARED = Path(__file__).resolve().parents[2] / "plasma" / "shared" / "m3"

HEADER = "// Copied from plasma/shared/m3 by tools/m3build/sddm.py. Do not edit by hand.\n"

# (file, old, new) text patches for the greeter. Each must match exactly once.
PATCHES = [
    ("Tokens.qml", "sysPalette.window.hslLightness < 0.5", "true"),
    ("GeminiRim.qml", "import org.kde.kirigami as Kirigami\n", ""),
    ("GeminiRim.qml", "Kirigami.Units.longDuration > 0", "true"),
]


def write_sddm(root: Path) -> list[Path]:
    """Copy and patch the shared components into `root`/sddm/material-glass/components/m3."""
    target = root / "sddm" / "material-glass" / "components" / "m3"
    target.mkdir(parents=True, exist_ok=True)
    written = []
    for source in sorted(SHARED.glob("*.qml")):
        text = source.read_text()
        for name, old, new in PATCHES:
            if name == source.name:
                if text.count(old) != 1:
                    raise ValueError(f"{name}: expected exactly one match for {old!r}")
                text = text.replace(old, new)
        out = target / source.name
        out.write_text(HEADER + text)
        written.append(out)
    # Symbol.qml draws the generated Material Symbols SVGs from ./symbols.
    symbols = target / "symbols"
    symbols.mkdir(exist_ok=True)
    for source in sorted((SHARED / "symbols").glob("*.svg")):
        out = symbols / source.name
        out.write_bytes(source.read_bytes())
        written.append(out)
    return written
