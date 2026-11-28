"""Build M3 color schemes (light and dark) from tokens/color.json.

Every seed becomes an HCT tonal palette (Material Color Utilities). Roles are
taken from fixed tones of those palettes, following the M3 tone mapping for a
static scheme. The result is a flat dict: role name -> "#RRGGBB".
"""

from __future__ import annotations

from materialyoucolor.hct import Hct
from materialyoucolor.palettes.tonal_palette import TonalPalette

# Role -> (palette, tone in light theme, tone in dark theme).
# Tones follow the M3 static scheme mapping (tokens.md / color-schemes.md).
ACCENT_ROLES = {
    "{g}": (40, 80),
    "on{G}": (100, 20),
    "{g}Container": (90, 30),
    "on{G}Container": (10, 90),
    "{g}Fixed": (90, 90),
    "{g}FixedDim": (80, 80),
    "on{G}Fixed": (10, 10),
    "on{G}FixedVariant": (30, 30),
}

NEUTRAL_ROLES = {
    "surface": (98, 6),
    "surfaceDim": (87, 6),
    "surfaceBright": (98, 24),
    "surfaceContainerLowest": (100, 4),
    "surfaceContainerLow": (96, 10),
    "surfaceContainer": (94, 12),
    "surfaceContainerHigh": (92, 17),
    "surfaceContainerHighest": (90, 22),
    "onSurface": (10, 90),
    "inverseSurface": (20, 90),
    "inverseOnSurface": (95, 20),
    "scrim": (0, 0),
    "shadow": (0, 0),
}

NEUTRAL_VARIANT_ROLES = {
    "surfaceVariant": (90, 30),
    "onSurfaceVariant": (30, 80),
    "outline": (50, 60),
    "outlineVariant": (80, 30),
}

CUSTOM_ROLES = {
    "{g}": (40, 80),
    "on{G}": (100, 20),
    "{g}Container": (90, 30),
    "on{G}Container": (10, 90),
}


def hex_to_argb(value: str) -> int:
    value = value.lstrip("#")
    return 0xFF000000 | int(value, 16)


def argb_to_hex(argb: int) -> str:
    return "#{:06X}".format(argb & 0xFFFFFF)


def _palette(tokens: dict, spec: dict) -> TonalPalette:
    """Palette from {"seed": name, "chroma"?: n} or {"hue": h, "chroma": c}."""
    if "seed" in spec:
        hct = Hct.from_int(hex_to_argb(tokens["seeds"][spec["seed"]]))
        hue = hct.hue
        chroma = spec.get("chroma", max(hct.chroma, 48.0))
    else:
        hue, chroma = spec["hue"], spec["chroma"]
    return TonalPalette.from_hue_and_chroma(hue, chroma)


def _fill(out: dict, palette: TonalPalette, roles: dict, dark: bool, group: str = "") -> None:
    for pattern, (light_tone, dark_tone) in roles.items():
        name = pattern.format(g=group, G=group[:1].upper() + group[1:])
        out[name] = argb_to_hex(palette.tone(dark_tone if dark else light_tone))


def build_scheme(tokens: dict, dark: bool) -> dict:
    roles: dict[str, str] = {}

    for group, spec in tokens["accents"].items():
        _fill(roles, _palette(tokens, spec), ACCENT_ROLES, dark, group)

    _fill(roles, _palette(tokens, tokens["neutral"]), NEUTRAL_ROLES, dark)
    _fill(roles, _palette(tokens, tokens["neutralVariant"]), NEUTRAL_VARIANT_ROLES, dark)
    _fill(roles, _palette(tokens, tokens["error"]), CUSTOM_ROLES, dark, "error")

    for group, spec in tokens["custom"].items():
        _fill(roles, _palette(tokens, spec), CUSTOM_ROLES, dark, group)

    primary = _palette(tokens, tokens["accents"]["primary"])
    roles["inversePrimary"] = argb_to_hex(primary.tone(40 if dark else 80))

    # Gemini gradient stops: each seed at one tone, so the rim is equally vivid.
    tone = tokens["gradient"]["toneDark" if dark else "toneLight"]
    roles["gradient"] = [
        argb_to_hex(_palette(tokens, {"seed": s}).tone(tone)) for s in tokens["gradient"]["stops"]
    ]
    return roles


def build_all(tokens: dict) -> dict:
    return {"light": build_scheme(tokens, dark=False), "dark": build_scheme(tokens, dark=True)}
