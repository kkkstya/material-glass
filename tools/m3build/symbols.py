"""Render the Material Symbols used by the QML components into plain SVG files.

QML used to draw symbols from the Material Symbols font by ligature name. That
fails silently when the font is not loaded in the running process (plasmashell
caches fonts, the SDDM greeter runs as another user): the ligature name is then
shown as text. Shipping the handful of symbols we use as SVG removes the font
dependency. plasma/shared/m3/Symbol.qml shows them with Kirigami.Icon (isMask),
so they take any color.

Output: plasma/shared/m3/symbols/<name>.svg (outlined, FILL 0) and
<name>-fill.svg (filled, FILL 1), weight 400, optical size 24, 24x24 viewBox.
"""

from __future__ import annotations

import io
from pathlib import Path

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

FONT = Path.home() / ".local/share/fonts/material-glass/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf"

# Every symbol referenced by QML in plasma/, sddm/ and style/qqc2 (keep sorted).
NAMES = sorted({
    "ac_unit", "account_circle", "add", "apps", "arrow_back", "arrow_forward", "auto_awesome",
    "balance", "battery_0_bar", "battery_1_bar", "battery_2_bar", "battery_3_bar", "battery_4_bar",
    "battery_5_bar", "battery_6_bar", "battery_charging_full", "battery_full", "bedtime",
    "bluetooth", "bluetooth_connected", "bluetooth_disabled", "bolt", "brightness_medium",
    "calendar_month", "check", "check_circle", "chevron_left", "chevron_right", "close", "cloud",
    "cloud_off", "dark_mode", "desktop_windows", "developer_board", "devices", "do_not_disturb_on",
    "energy_savings_leaf", "error", "event", "expand_less", "expand_more", "foggy", "graphic_eq",
    "grid_view", "headphones", "history", "keyboard", "keyboard_capslock", "light_mode",
    "location_on", "lock", "logout", "mail", "memory", "memory_alt", "mode_off_on", "music_note",
    "network_wifi", "nightlight", "open_in_new", "partly_cloudy_day", "pause", "person",
    "play_arrow", "power_settings_new", "push_pin", "radio_button_unchecked", "rainy", "refresh",
    "restart_alt", "schedule", "search", "settings", "skip_next", "skip_previous", "speaker",
    "star", "switch_account", "system_update", "task_alt", "thunderstorm", "today", "visibility",
    "visibility_off", "volume_down", "volume_mute", "volume_off", "volume_up", "wb_sunny", "wifi",
    "wifi_1_bar", "wifi_2_bar", "wifi_lock", "wifi_off",
})


def _ligatures(font: TTFont) -> dict[str, str]:
    """Map symbol names to glyph names through the font's GSUB ligature lookups."""
    reverse_cmap = {glyph: chr(code) for code, glyph in font.getBestCmap().items()}
    result: dict[str, str] = {}
    for lookup in font["GSUB"].table.LookupList.Lookup:
        for subtable in lookup.SubTable:
            if lookup.LookupType == 7:  # extension lookup wrapping the real one
                subtable = subtable.ExtSubTable
            ligatures = getattr(subtable, "ligatures", None)
            if not ligatures:
                continue
            for first, entries in ligatures.items():
                for lig in entries:
                    chars = [reverse_cmap.get(g) for g in [first, *lig.Component]]
                    if None not in chars:
                        result.setdefault("".join(chars), lig.LigGlyph)
    return result


def _instance(fill: int) -> TTFont:
    font = TTFont(FONT)
    return instancer.instantiateVariableFont(font, {"FILL": fill, "wght": 400, "GRAD": 0, "opsz": 24})


def _svg(font: TTFont, glyph: str) -> str:
    units = font["head"].unitsPerEm
    ascent = font["hhea"].ascent
    glyph_set = font.getGlyphSet()
    pen = SVGPathPen(glyph_set)
    scale = 24 / units
    # Font units are y-up with the baseline at 0; SVG is y-down.
    glyph_set[glyph].draw(TransformPen(pen, (scale, 0, 0, -scale, 0, ascent * scale)))
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">'
            f'<path fill="#000" d="{pen.getCommands()}"/></svg>\n')


def write_symbols(out_dir: Path) -> list[Path]:
    out_dir.mkdir(parents=True, exist_ok=True)
    written: list[Path] = []
    for fill, suffix in ((0, ""), (1, "-fill")):
        font = _instance(fill)
        # Round-trip so glyph sets reflect the instanced outlines.
        buffer = io.BytesIO()
        font.save(buffer)
        buffer.seek(0)
        font = TTFont(buffer)
        ligatures = _ligatures(font)
        for name in NAMES:
            if name not in ligatures:
                raise KeyError(f"Material Symbols has no symbol named {name!r}")
            path = out_dir / f"{name}{suffix}.svg"
            path.write_text(_svg(font, ligatures[name]))
            written.append(path)
    return written
