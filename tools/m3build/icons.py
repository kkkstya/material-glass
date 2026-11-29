"""Icon theme generator for Material Glass.

Builds a freedesktop icon theme from the Material Symbols Rounded variable
font:

* symbolic / system icons (actions, status, devices, places, mimetypes, ...)
  that KDE can recolor through the ``ColorScheme-Text`` stylesheet class;
* "Material You circle" application icons (a filled accent-container circle
  with the on-container colored symbol centered inside).

Glyph outlines are read from the font with fontTools (symbol names are
resolved through the font's GSUB ligatures), instanced at FILL=0, wght=400,
GRAD=0, opsz=24 and converted into SVG paths on a 24x24 grid.

Public entry point: :func:`write_icons`.
"""
from __future__ import annotations

import os
import shutil
from functools import lru_cache
from pathlib import Path

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

FONT_PATH = (
    Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
    / "fonts/material-glass/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf"
)

# Default text color baked into the recolorable stylesheet (Breeze text).
DEFAULT_TEXT = "#232629"

# --------------------------------------------------------------------------
# Font access
# --------------------------------------------------------------------------


class SymbolFont:
    """Looks up Material Symbols glyphs by name and renders them to SVG paths."""

    def __init__(self, path: Path = FONT_PATH, opsz: int = 24, fill: int = 0, wght: int = 400):
        if not path.is_file():
            raise FileNotFoundError(
                f"Material Symbols font not found at {path}. Run tools/install-fonts.sh first."
            )
        font = TTFont(str(path))
        font = instancer.instantiateVariableFont(
            font, {"FILL": fill, "GRAD": 0, "opsz": opsz, "wght": wght}
        )
        self.upem = font["head"].unitsPerEm
        self.glyphs = font.getGlyphSet()
        self.names = self._ligature_names(font)

    @staticmethod
    def _ligature_names(font: TTFont) -> dict[str, str]:
        """Map symbol name ("home") -> glyph name via GSUB ligatures."""
        cmap = font.getBestCmap()
        glyph_char: dict[str, str] = {}
        for code, gname in cmap.items():
            glyph_char[gname] = chr(code)
        glyph_char["underscore"] = "_"
        result: dict[str, str] = {}
        for lookup in font["GSUB"].table.LookupList.Lookup:
            for sub in lookup.SubTable:
                if sub.LookupType == 7:  # extension wrapper
                    sub = sub.ExtSubTable
                for first, ligs in getattr(sub, "ligatures", {}).items():
                    for lig in ligs:
                        seq = (first, *lig.Component)
                        try:
                            text = "".join(glyph_char[g] for g in seq)
                        except KeyError:
                            continue
                        result[text] = lig.LigGlyph
        return result

    def has(self, symbol: str) -> bool:
        return symbol in self.names

    def path(self, symbol: str, scale: float = 1.0, cx: float = 12, cy: float = 12) -> str:
        """SVG path data of ``symbol`` on a 24-unit grid.

        ``scale`` shrinks the glyph around the grid center and ``(cx, cy)``
        moves that center (used to center a symbol inside an app circle).
        """
        return self.glyph_path(symbol, 24.0 * scale, cx, cy)

    def glyph_path(self, symbol: str, size: float, cx: float, cy: float) -> str:
        """Path data of ``symbol`` whose em box is ``size`` units, centered at (cx, cy)."""
        k = size / self.upem
        # Font y is up with the baseline at the bottom of the em box: flip it.
        ox = cx - size / 2
        oy = cy - size / 2 + size
        pen = SVGPathPen(self.glyphs, ntos=lambda v: f"{v:.2f}".rstrip("0").rstrip("."))
        self.glyphs[self.names[symbol]].draw(TransformPen(pen, (k, 0, 0, -k, ox, oy)))
        return pen.getCommands()


@lru_cache(maxsize=1)
def _font() -> SymbolFont:
    return SymbolFont()


@lru_cache(maxsize=1)
def _font_filled() -> SymbolFont:
    """FILL=1, wght=500 instance for the colored app / folder / mimetype icons."""
    return SymbolFont(fill=1, wght=500)


# --------------------------------------------------------------------------
# Symbolic icon mapping: freedesktop / KDE name -> (category, Material symbol)
# Every entry is written as <name>.svg and <name>-symbolic.svg.
# --------------------------------------------------------------------------

ACTIONS: dict[str, str] = {
    "go-previous": "arrow_back", "go-next": "arrow_forward",
    "go-up": "arrow_upward", "go-down": "arrow_downward",
    "go-home": "home", "go-top": "vertical_align_top",
    "go-bottom": "vertical_align_bottom", "go-jump": "subdirectory_arrow_right",
    "go-first": "first_page", "go-last": "last_page",
    "go-previous-view": "chevron_left", "go-next-view": "chevron_right",
    "pan-up": "keyboard_arrow_up", "pan-down": "keyboard_arrow_down",
    "pan-start": "keyboard_arrow_left", "pan-end": "keyboard_arrow_right",
    "arrow-left": "arrow_back", "arrow-right": "arrow_forward",
    "arrow-up": "expand_circle_up", "arrow-down": "expand_circle_down",
    "edit-copy": "content_copy", "edit-cut": "content_cut",
    "edit-paste": "content_paste", "edit-delete": "delete",
    "edit-clear": "backspace", "edit-clear-all": "clear_all",
    "edit-undo": "undo", "edit-redo": "redo",
    "edit-find": "search", "edit-find-replace": "find_replace",
    "edit-select-all": "select_all", "edit-rename": "drive_file_rename_outline",
    "edit-entry": "edit", "document-edit": "edit",
    "list-add": "add", "list-remove": "remove",
    "document-new": "note_add", "document-open": "folder_open",
    "document-open-recent": "history", "document-save": "save",
    "document-save-as": "save_as", "document-print": "print",
    "document-print-preview": "print", "document-export": "ios_share",
    "document-import": "download", "document-properties": "description",
    "document-send": "send", "document-share": "share",
    "folder-new": "create_new_folder", "tab-new": "tab_new_right",
    "window-new": "open_in_new", "window-close": "close",
    "window-minimize": "minimize", "window-maximize": "crop_square",
    "window-restore": "filter_none", "window-pin": "keep",
    "window-unpin": "keep_off",
    "dialog-close": "close", "dialog-ok": "check", "dialog-cancel": "close",
    "dialog-ok-apply": "done_all", "dialog-apply": "done_all",
    "application-exit": "logout", "application-menu": "menu",
    "open-menu": "menu", "view-more": "more_vert",
    "view-more-horizontal": "more_horiz", "view-more-vertical": "more_vert",
    "overflow-menu": "more_vert",
    "view-refresh": "refresh", "view-restore": "fullscreen_exit",
    "view-fullscreen": "fullscreen", "view-sort-ascending": "arrow_upward",
    "view-sort-descending": "arrow_downward", "view-sort": "sort",
    "view-list-text": "list", "view-list-details": "view_list",
    "view-list-icons": "grid_view", "view-grid": "grid_view",
    "view-list": "view_list", "view-preview": "preview",
    "view-visible": "visibility", "view-hidden": "visibility_off",
    "view-filter": "filter_list", "view-calendar": "calendar_month",
    "view-pim-calendar": "calendar_month", "view-pim-tasks": "task_alt",
    "view-pim-notes": "sticky_note_2", "view-pim-contacts": "contacts",
    "view-pim-mail": "mail", "view-statistics": "bar_chart",
    "view-media-playlist": "queue_music", "view-media-visualization": "graphic_eq",
    "view-media-equalizer": "equalizer", "view-media-lyrics": "lyrics",
    "view-media-artist": "artist", "view-media-album-cover": "album",
    "view-media-track": "music_note",
    "zoom-in": "zoom_in", "zoom-out": "zoom_out",
    "zoom-fit-best": "fit_screen", "zoom-original": "zoom_in_map",
    "zoom-fit-width": "fit_width", "zoom-fit-height": "fit_page_height",
    "object-rotate-left": "rotate_left", "object-rotate-right": "rotate_right",
    "object-flip-horizontal": "flip", "object-locked": "lock",
    "object-unlocked": "lock_open", "object-select": "select_check_box",
    "format-text-bold": "format_bold", "format-text-italic": "format_italic",
    "format-text-underline": "format_underlined",
    "format-text-strikethrough": "format_strikethrough",
    "format-justify-left": "format_align_left",
    "format-justify-center": "format_align_center",
    "format-justify-right": "format_align_right",
    "format-justify-fill": "format_align_justify",
    "format-list-ordered": "format_list_numbered",
    "format-list-unordered": "format_list_bulleted",
    "format-indent-more": "format_indent_increase",
    "format-indent-less": "format_indent_decrease",
    "insert-image": "add_photo_alternate", "insert-link": "add_link",
    "insert-text": "text_fields", "insert-object": "add_box",
    "media-playback-start": "play_arrow", "media-playback-pause": "pause",
    "media-playback-stop": "stop", "media-record": "fiber_manual_record",
    "media-skip-forward": "skip_next", "media-skip-backward": "skip_previous",
    "media-seek-forward": "fast_forward", "media-seek-backward": "fast_rewind",
    "media-eject": "eject", "media-playlist-repeat": "repeat",
    "media-playlist-repeat-song": "repeat_one",
    "media-playlist-shuffle": "shuffle",
    "media-playlist-normal": "arrow_right_alt",
    "media-repeat-all": "repeat", "media-repeat-single": "repeat_one",
    "media-repeat-none": "repeat", "media-optical": "album",
    "mail-send": "send", "mail-reply-sender": "reply",
    "mail-reply-all": "reply_all", "mail-forward": "forward",
    "mail-mark-read": "drafts", "mail-mark-unread": "mark_email_unread",
    "mail-mark-important": "label_important", "mail-mark-junk": "report",
    "mail-attachment": "attach_file", "mail-message-new": "edit_square",
    "mail-send-receive": "sync", "mail-replied": "reply",
    "mail-unread": "mark_email_unread", "mail-read": "drafts",
    "mail-folder-inbox": "inbox", "mail-folder-outbox": "outbox",
    "mail-folder-sent": "send", "mail-mark-notjunk": "report_off",
    "archive-insert": "archive", "archive-extract": "unarchive",
    "bookmark-new": "bookmark_add", "bookmark-remove": "bookmark_remove",
    "bookmarks": "bookmarks", "bookmark": "bookmark",
    "configure": "settings", "configure-shortcuts": "keyboard",
    "configure-toolbars": "tune", "help-about": "info",
    "help-contents": "help", "help-contextual": "contact_support",
    "help-faq": "quiz", "help-hint": "lightbulb",
    "system-search": "search", "system-run": "play_circle",
    "system-lock-screen": "lock", "system-log-out": "logout",
    "system-reboot": "restart_alt", "system-restart": "restart_alt",
    "system-shutdown": "power_settings_new", "system-suspend": "bedtime",
    "system-suspend-hibernate": "mode_standby",
    "system-switch-user": "switch_account", "system-user-list": "group",
    "system-save-session": "save",
    "download": "download", "upload": "upload",
    "cloud-download": "cloud_download", "cloud-upload": "cloud_upload",
    "send-to": "send", "share": "share", "favorite": "favorite",
    "starred": "star", "non-starred": "star", "star-new": "star",
    "emblem-favorite": "favorite", "pin": "keep", "unpin": "keep_off",
    "love": "favorite", "like": "thumb_up", "dislike": "thumb_down",
    "flag": "flag", "mark-location": "location_on",
    "find-location": "my_location", "go-parent-folder": "drive_folder_upload",
    "gtk-add": "add", "gtk-remove": "remove", "gtk-close": "close", "gtk-edit": "edit", "gtk-apply": "check", "gtk-refresh": "refresh",
    "gtk-search": "search", "gtk-preferences": "settings",
    "gtk-about": "info", "gtk-help": "help", "gtk-save": "save",
    "gtk-open": "folder_open", "gtk-print": "print", "gtk-copy": "content_copy",
    "gtk-cut": "content_cut", "gtk-paste": "content_paste",
    "gtk-undo": "undo", "gtk-redo": "redo", "gtk-new": "note_add",
    "gtk-go-back": "arrow_back", "gtk-go-forward": "arrow_forward",
    "gtk-home": "home", "gtk-quit": "logout",
    "gtk-media-play": "play_arrow", "gtk-media-pause": "pause",
    "gtk-media-stop": "stop", "gtk-media-next": "skip_next",
    "gtk-media-previous": "skip_previous", "gtk-dialog-info": "info",
    "gtk-dialog-warning": "warning", "gtk-dialog-error": "error",
    "gtk-dialog-question": "help",
}

STATUS: dict[str, str] = {
    "dialog-information": "info", "dialog-warning": "warning",
    "dialog-error": "error", "dialog-question": "help",
    "dialog-password": "key", "dialog-positive": "check_circle",
    "dialog-negative": "cancel",
    "emblem-important": "priority_high", "emblem-default": "check_circle",
    "emblem-ok": "check_circle", "emblem-success": "check_circle",
    "emblem-warning": "warning", "emblem-error": "error",
    "emblem-information": "info", "emblem-question": "help",
    "emblem-unreadable": "block", "emblem-readonly": "lock",
    "emblem-locked": "lock", "emblem-unlocked": "lock_open",
    "emblem-shared": "share", "emblem-synchronizing": "sync",
    "emblem-synchronized": "cloud_done", "emblem-symbolic-link": "link",
    "emblem-mounted": "check_circle", "emblem-unmounted": "eject",
    "emblem-new": "fiber_new", "emblem-photos": "photo_library",
    "emblem-music": "music_note", "emblem-videos": "movie",
    "emblem-documents": "description", "emblem-system": "settings",
    "emblem-downloads": "download", "emblem-added": "add_circle",
    "emblem-remove": "remove_circle", "emblem-mail": "mail",
    "emblem-urgent": "priority_high", "emblem-checked": "check",
    "dialog-ok-status": "check",
    "task-complete": "task_alt", "task-due": "event_busy",
    "task-past-due": "event_busy", "task-recurring": "event_repeat",
    "task-reject": "cancel", "task-accepted": "check_circle",
    "task-attention": "notification_important", "task-ongoing": "pending",
    "task-process-0": "pending",
    "process-working": "progress_activity", "process-stop": "stop_circle",
    "process-completed": "check_circle", "process-error": "error",
    "network-wired": "settings_ethernet", "network-wired-activated": "settings_ethernet",
    "network-wired-disconnected": "signal_disconnected",
    "network-wired-unavailable": "signal_disconnected",
    "network-offline": "signal_disconnected", "network-idle": "wifi",
    "network-transmit": "arrow_upward", "network-receive": "arrow_downward",
    "network-transmit-receive": "swap_vert", "network-error": "wifi_off",
    "network-wireless": "wifi", "network-wireless-connected": "wifi",
    "network-wireless-acquiring": "wifi_find",
    "network-wireless-disconnected": "wifi_off",
    "network-wireless-offline": "wifi_off", "network-wireless-hotspot": "wifi_tethering",
    "network-wireless-signal-excellent": "wifi", "network-wireless-signal-good": "wifi_2_bar",
    "network-wireless-signal-ok": "wifi_2_bar", "network-wireless-signal-weak": "wifi_1_bar",
    "network-wireless-signal-none": "wifi_off",
    "network-wireless-encrypted": "wifi_lock", "network-vpn": "vpn_lock",
    "network-vpn-acquiring": "vpn_lock", "network-vpn-disconnected": "vpn_key_off",
    "network-connect": "link", "network-disconnect": "link_off",
    "network-server": "dns", "network-workgroup": "lan",
    "network-mobile": "signal_cellular_alt", "network-mobile-100": "signal_cellular_4_bar",
    "network-mobile-80": "signal_cellular_4_bar", "network-mobile-60": "signal_cellular_alt",
    "network-mobile-40": "signal_cellular_alt_2_bar",
    "network-mobile-20": "signal_cellular_alt_1_bar",
    "network-mobile-0": "signal_cellular_0_bar",
    "network-mobile-off": "signal_cellular_off",
    "bluetooth": "bluetooth", "bluetooth-active": "bluetooth_connected",
    "bluetooth-connected": "bluetooth_connected",
    "bluetooth-disabled": "bluetooth_disabled", "bluetooth-inactive": "bluetooth",
    "bluetooth-paired": "bluetooth_connected",
    "bluetooth-acquiring": "bluetooth_searching",
    "audio-volume-high": "volume_up", "audio-volume-medium": "volume_down",
    "audio-volume-low": "volume_mute", "audio-volume-muted": "volume_off",
    "audio-volume-overamplified": "volume_up",
    "microphone-sensitivity-high": "mic", "microphone-sensitivity-medium": "mic",
    "microphone-sensitivity-low": "mic", "microphone-sensitivity-muted": "mic_off",
    "audio-input-microphone-high": "mic", "audio-input-microphone-medium": "mic",
    "audio-input-microphone-low": "mic", "audio-input-microphone-muted": "mic_off",
    "mic-on": "mic", "mic-off": "mic_off", "mic-ready": "mic",
    "camera-on": "videocam", "camera-off": "videocam_off",
    "battery": "battery_full", "battery-full": "battery_full",
    "battery-good": "battery_5_bar", "battery-low": "battery_2_bar",
    "battery-caution": "battery_alert", "battery-empty": "battery_0_bar",
    "battery-missing": "battery_unknown", "battery-full-charging": "battery_charging_full",
    "battery-good-charging": "battery_charging_80",
    "battery-low-charging": "battery_charging_30",
    "battery-caution-charging": "battery_charging_20",
    "battery-empty-charging": "battery_charging_20",
    "battery-full-charged": "battery_full", "battery-charging": "battery_charging_full",
    "battery-level-100": "battery_full",
    "battery-level-80": "battery_5_bar",
    "battery-level-60": "battery_4_bar",
    "battery-level-40": "battery_3_bar",
    "battery-level-20": "battery_1_bar",
    "battery-level-0": "battery_0_bar",
    "battery-level-100-charging": "battery_charging_full",
    "battery-level-80-charging": "battery_charging_80",
    "battery-level-60-charging": "battery_charging_60",
    "battery-level-40-charging": "battery_charging_30",
    "battery-level-20-charging": "battery_charging_20",
    "battery-level-0-charging": "battery_charging_20",
    "battery-ups": "battery_full", "battery-profile-performance": "speed",
    "battery-profile-balanced": "balance", "battery-profile-power-saver": "eco",
    "power-profile-performance": "speed", "power-profile-balanced": "balance",
    "power-profile-power-saver": "eco", "ac-adapter": "power",
    "preferences-system-power": "bolt", "system-suspend-status": "bedtime",
    "brightness-high": "brightness_high", "brightness-medium": "brightness_medium",
    "brightness-low": "brightness_low", "display-brightness": "brightness_6",
    "display-brightness-high": "brightness_high",
    "display-brightness-medium": "brightness_medium",
    "display-brightness-low": "brightness_low",
    "display-brightness-off": "brightness_empty",
    "keyboard-brightness": "keyboard", "keyboard-brightness-high": "keyboard",
    "keyboard-brightness-medium": "keyboard", "keyboard-brightness-low": "keyboard",
    "keyboard-brightness-off": "keyboard_hide",
    "night-light": "nightlight", "night-light-symbolic-off": "light_mode",
    "weather-clear": "sunny", "weather-clear-night": "bedtime",
    "weather-few-clouds": "partly_cloudy_day",
    "weather-few-clouds-night": "partly_cloudy_night",
    "weather-clouds": "cloud",
    "weather-overcast": "cloud", "weather-showers": "rainy",
    "weather-showers-scattered": "rainy_light", "weather-storm": "thunderstorm",
    "weather-snow": "weather_snowy", "weather-fog": "foggy",
    "weather-freezing-rain": "weather_mix", "weather-severe-alert": "emergency_heat",
    "weather-none-available": "cloud_off",
    "dialog-scripts": "terminal", "user-available": "check_circle",
    "user-away": "schedule", "user-busy": "do_not_disturb_on",
    "user-offline": "circle", "user-invisible": "visibility_off",
    "user-status-pending": "pending",
    "notification": "notifications", "notification-active": "notifications_active",
    "notification-disabled": "notifications_off", "notification-inactive": "notifications",
    "notification-empty": "notifications", "notification-new": "notifications_unread",
    "notifications": "notifications", "notifications-disabled": "notifications_off",
    "preferences-desktop-notification": "notifications",
    "dialog-do-not-disturb": "do_not_disturb_on",
    "do-not-disturb": "do_not_disturb_on", "focus-mode": "do_not_disturb_on",
    "security-high": "shield", "security-medium": "shield", "security-low": "gpp_maybe",
    "security-lock": "lock", "security-unlock": "lock_open",
    "channel-secure": "lock", "channel-insecure": "lock_open",
    "dialog-warning-lock": "gpp_maybe", "lock": "lock", "unlock": "lock_open",
    "media-playlist-status": "queue_music", "media-record-status": "fiber_manual_record",
    "printer-printing": "print", "printer-error": "print_disabled",
    "printer-warning": "print_disabled", "printer-paused": "print_disabled",
    "image-missing": "broken_image",
    "document-save-status": "save", "appointment-missed": "event_busy",
    "appointment-soon": "event", "appointment-new": "event",
    "software-update-available": "system_update_alt",
    "software-update-urgent": "system_update", "update-none": "check_circle",
    "update-low": "update", "update-medium": "update", "update-high": "update",
    "system-reboot-required": "restart_alt", "view-pim-journal": "book",
    "dialog-xml-editor": "code", "show-menu": "menu", "hide-menu": "menu_open",
    "sidebar-show": "left_panel_open", "sidebar-hide": "left_panel_close",
    "sidebar-show-right": "right_panel_open", "sidebar-hide-right": "right_panel_close",
    "view-left-new": "left_panel_open", "view-right-new": "right_panel_open",
    "airplane-mode": "flight", "airplane-mode-disabled": "airplanemode_inactive",
    "network-flightmode-on": "flight", "network-flightmode-off": "airplanemode_inactive",
    "location-services-active": "my_location", "location-services-disabled": "location_disabled",
    "screen-shared": "screen_share", "screen-recording": "screen_record",
    "screen-sharing": "screen_share", "recording": "fiber_manual_record",
}

DEVICES: dict[str, str] = {
    "computer": "computer", "computer-laptop": "laptop",
    "computer-desktop": "desktop_windows", "computer-server": "dns",
    "preferences-desktop-display": "monitor", "video-display": "monitor",
    "display": "monitor",
    "monitor": "monitor", "tv": "tv",
    "phone": "smartphone", "smartphone": "smartphone",
    "phone-apple-iphone": "smartphone", "phone-android": "smartphone",
    "tablet": "tablet_mac", "multimedia-player": "play_circle",
    "multimedia-player-apple-ipod-touch": "music_note",
    "media-flash": "sd_card", "media-flash-sd-mmc": "sd_card",
    "media-flash-memory-stick": "sd_card", "media-flash-compact-flash": "sd_card",
    "media-flash-smart-media": "sd_card", "media-floppy": "save",
    "media-optical-cd-audio": "album", "media-optical-dvd": "album",
    "media-optical-blu-ray": "album", "media-optical-recordable": "album",
    "media-optical-video": "album", "media-optical-data": "album",
    "media-cdrom": "album", "media-zip": "folder_zip", "media-tape": "album",
    "drive-harddisk": "hard_drive", "drive-harddisk-usb": "hard_drive",
    "drive-harddisk-root": "hard_drive",
    "drive-harddisk-encrypted": "hard_drive", "drive-multidisk": "storage",
    "drive-optical": "album", "drive-removable-media": "usb",
    "drive-removable-media-usb": "usb", "drive-network": "lan",
    "usb-drive": "usb", "usb": "usb", "usb-c": "usb",
    "input-keyboard": "keyboard", "input-mouse": "mouse",
    "input-touchpad": "touchpad_mouse", "input-tablet": "draw",
    "input-gaming": "sports_esports", "input-dialpad": "dialpad",
    "input-keyboard-virtual": "keyboard", "input-keyboard-virtual-off": "keyboard_hide",
    "input-mouse-click": "mouse", "input-touchscreen": "touch_app",
    "audio-card": "speaker", "audio-speakers": "speaker",
    "audio-headphones": "headphones", "audio-headset": "headset_mic",
    "audio-input-microphone": "mic", "audio-input-line": "mic", "audio-speaker-center": "speaker",
    "audio-speaker-left": "speaker", "audio-speaker-right": "speaker",
    "audio-speaker-left-back": "speaker", "audio-speaker-right-back": "speaker",
    "audio-speaker-left-side": "speaker", "audio-speaker-right-side": "speaker",
    "audio-speaker-center-back": "speaker",
    "camera": "photo_camera", "camera-photo": "photo_camera",
    "camera-video": "videocam", "camera-web": "videocam", "camera-web-off": "videocam_off",
    "webcam": "videocam", "camera-photo-off": "no_photography", "scanner": "scanner", "printer": "print",
    "printer-network": "print_connect", "printer-laser": "print",
    "printer-inkjet": "print", "printer-remote": "print_connect",
    "network-card": "settings_ethernet", "network-wired-device": "settings_ethernet",
    "network-wireless-device": "wifi", "network-modem": "router",
    "network-router": "router", "network-switch": "lan", "network-hub": "lan",
    "modem": "router", "router": "router", "network-gateway": "router",
    "pda": "smartphone", "gamepad": "sports_esports", "joystick": "joystick",
    "input-joystick": "joystick", "cpu": "memory",
    "memory": "memory_alt", "ram": "memory_alt", "chip": "memory",
    "processor": "memory", "motherboard": "developer_board",
    "battery-device": "battery_full", "thermometer": "thermostat",
    "temperature": "thermostat", "fan": "mode_fan", "sensors": "sensors",
    "smart-card": "badge", "card-reader": "badge", "fingerprint": "fingerprint",
    "device-notifier": "devices", "devices": "devices",
    "preferences-system-bluetooth": "bluetooth", "touchscreen": "touch_app",
    "media-removable": "usb", "kdeconnect": "devices", "kdeconnect-tray": "devices",
    "speaker": "speaker", "headphones": "headphones", "headset": "headset_mic",
    "microphone": "mic", "keyboard": "keyboard", "mouse": "mouse",
    "laptop": "laptop",
    "watch": "watch", "smartwatch": "watch", "tablet-android": "tablet",
}

PLACES: dict[str, str] = {
    "folder": "folder", "folder-open": "folder_open",
    "folder-documents": "folder_open", "folder-download": "folder_open",
    "folder-downloads": "folder_open", "folder-music": "library_music",
    "folder-pictures": "photo_library", "folder-videos": "video_library", "folder-templates": "folder_copy",
    "folder-publicshare": "folder_shared", "folder-remote": "folder_shared",
    "folder-recent": "history", "folder-favorites": "folder_special", "folder-cloud": "cloud",
    "folder-network": "lan", "folder-code": "folder_code", "folder-locked": "folder_off", "folder-zip": "folder_zip",
    "user-home": "home", "user-desktop": "desktop_windows", "user-trash": "delete",
    "user-trash-full": "delete", "user-bookmarks": "bookmarks",
    "inode-directory": "folder", "start-here": "apps", "start-here-kde": "apps",
    "start-here-kde-plasma": "apps", "plasma-symbolic": "apps", "smb": "lan", "ftp": "lan",
    "sftp": "lan", "ssh": "terminal", "network-folder": "folder_shared",
    "network-shares": "folder_shared", "network-share": "folder_shared",
    "remote": "folder_shared", "remote-folder": "folder_shared",
    "workspace": "dashboard", "workspaces": "dashboard", "activities": "dashboard",
    "preferences-activities": "dashboard", "virtual-desktops": "grid_view", "view-desktop": "desktop_windows",
    "cloud": "cloud", "cloud-storage": "cloud", "cloud-sync": "cloud_sync",
    "network-cloud": "cloud", "document-library": "library_books",
    "library": "local_library",
    "applications-all": "apps", "applications": "apps", "apps": "apps",
    "all-apps": "apps",
    "root": "folder_managed", "trash": "delete", "trash-empty": "delete",
    "user-trash-empty": "delete", "recents": "history", "recent": "history",
    "recent-documents": "history", "recent-files": "history", "tags": "sell", "tag": "sell", "label": "label",
    "collection": "collections_bookmark", "collections": "collections_bookmark",
    "album": "album", "albums": "photo_album", "playlist": "playlist_play",
    "playlists": "queue_music", "map": "map", "world": "public", "earth": "public",
    "internet": "public", "globe": "public", "web": "public",
    "location": "location_on", "places": "folder",
}

MIMETYPES: dict[str, str] = {
    "text-x-generic": "draft", "text-plain": "article", "text-html": "html",
    "text-css": "css", "text-x-script": "terminal", "text-x-source": "code",
    "text-markdown": "markdown", "text-x-markdown": "markdown",
    "text-xml": "code",
    "text-richtext": "article", "text-rtf": "article", "text-calendar": "event",
    "application-x-shellscript": "terminal", "application-x-executable": "terminal",
    "application-x-sharedlib": "extension",
    "application-x-desktop": "apps",
    "application-json": "data_object",
    "application-xml": "code", "application-javascript": "javascript", "application-sql": "database",
    "application-pdf": "picture_as_pdf", "application-postscript": "picture_as_pdf",
    "application-epub+zip": "menu_book",
    "application-rtf": "article", "application-msword": "description",
    "application-vnd.oasis.opendocument.text": "description",
    "application-vnd.ms-excel": "table", "application-vnd.oasis.opendocument.spreadsheet": "table",
    "application-vnd.ms-powerpoint": "slideshow",
    "application-vnd.oasis.opendocument.presentation": "slideshow",
    "application-zip": "folder_zip", "application-x-tar": "folder_zip",
    "application-gzip": "folder_zip", "application-x-compressed-tar": "folder_zip",
    "application-x-7z-compressed": "folder_zip", "application-x-rar": "folder_zip",
    "application-x-xz": "folder_zip", "application-x-bzip": "folder_zip", "application-x-archive": "folder_zip", "application-x-iso9660-image": "album",
    "application-x-deb": "deployed_code", "application-x-rpm": "deployed_code",
    "application-vnd.debian.binary-package": "deployed_code",
    "application-x-appimage": "deployed_code", "application-vnd.flatpak": "deployed_code",
    "application-vnd.flatpak.ref": "deployed_code",
    "application-x-theme": "palette", "font-x-generic": "font_download",
    "application-x-bittorrent": "cloud_download",
    "application-pgp-keys": "key", "application-pgp-signature": "verified",
    "application-pkcs12": "key",
    "application-pem-certificate": "verified_user", "application-certificate": "verified_user",
    "application-octet-stream": "draft", "application-x-generic": "draft",
    "image-x-generic": "image", "image-png": "image", "image-jpeg": "image",
    "image-gif": "gif", "image-svg+xml": "image",
    "image-webp": "image",
    "image-x-icon": "image", "image-x-xcf": "brush",
    "video-x-generic": "movie", "video-mp4": "movie", "video-webm": "movie",
    "video-x-matroska": "movie",
    "audio-x-generic": "audio_file", "audio-mpeg": "audio_file",
    "audio-x-wav": "audio_file", "audio-x-flac": "audio_file",
    "audio-ogg": "audio_file", "audio-x-vorbis+ogg": "audio_file",
    "audio-x-opus+ogg": "audio_file", "audio-x-midi": "piano", "audio-x-mp3-playlist": "queue_music",
    "audio-x-mpegurl": "queue_music", "audio-vnd.rn-realaudio": "audio_file",
    "x-office-document": "description", "x-office-spreadsheet": "table",
    "x-office-presentation": "slideshow", "x-office-drawing": "draw",
    "x-office-address-book": "contacts", "x-office-calendar": "calendar_month",
    "x-office-document-template": "description", "x-office-spreadsheet-template": "table",
    "x-office-presentation-template": "slideshow",
    "package-x-generic": "deployed_code",
    "unknown": "draft", "inode-x-generic": "draft", "inode-blockdevice": "hard_drive",
    "inode-chardevice": "memory", "inode-fifo": "swap_horiz", "inode-socket": "cable",
    "inode-symlink": "link", "inode-directory-mime": "folder",
    "multipart-encrypted": "lock", "multipart-signed": "verified",
    "web-browser": "public", "internet-web-browser": "public",
    "internet-mail": "mail", "internet-news-reader": "rss_feed",
    "internet-chat": "chat", "internet-group-chat": "forum",
    "application-rss+xml": "rss_feed", "application-atom+xml": "rss_feed", "text-uri-list": "link",
    "x-scheme-handler-http": "public", "x-scheme-handler-https": "public",
    "x-scheme-handler-mailto": "mail",
}

# Preferences / categories / misc symbolic names that KDE and GTK use.
PREFERENCES: dict[str, str] = {
    "preferences-system": "settings", "preferences-other": "tune",
    "preferences-desktop": "desktop_windows", "preferences-desktop-theme": "palette",
    "preferences-desktop-color": "palette", "preferences-desktop-wallpaper": "wallpaper",
    "preferences-desktop-font": "font_download", "preferences-desktop-icons": "interests",
    "preferences-desktop-keyboard": "keyboard",
    "preferences-desktop-locale": "language", "preferences-desktop-peripherals": "devices",
    "preferences-desktop-accessibility": "accessibility_new",
    "preferences-desktop-screensaver": "mobile_screensaver",
    "preferences-desktop-sound": "volume_up", "preferences-desktop-user": "person", "preferences-desktop-default-applications": "apps",
    "preferences-desktop-cursors": "arrow_selector_tool",
    "preferences-desktop-effects": "auto_awesome",
    "preferences-system-windows": "web_asset", "preferences-system-network": "lan",
    "preferences-system-privacy": "privacy_tip", "preferences-system-session": "manage_accounts",
    "preferences-system-login": "login", "preferences-system-time": "schedule",
    "preferences-system-sharing": "share", "preferences-system-search": "manage_search",
    "preferences-system-printers": "print", "preferences-system-notifications": "notifications",
    "preferences-color": "palette", "preferences-plugin": "extension",
    "preferences-desktop-online-accounts": "cloud", "preferences-kde-connect": "devices",
    "preferences-activities": "dashboard", "preferences-window-behavior": "web_asset",
    # Complete Plasma 6 System Settings KCM coverage (monochrome symbolic, never app squircles).
    "preferences-desktop-mouse": "mouse",
    "preferences-desktop-touchpad": "touchpad_mouse",
    "preferences-desktop-touchscreen": "touch_app",
    "preferences-desktop-tablet": "draw",
    "preferences-desktop-gaming": "sports_esports",
    "preferences-desktop-animations": "animation",
    "preferences-desktop-activities": "dashboard",
    "preferences-desktop-baloo": "manage_search",
    "preferences-desktop-display-color": "palette",
    "preferences-desktop-display-randr": "monitor",
    "preferences-desktop-feedback": "feedback",
    "preferences-desktop-filetype-association": "description",
    "preferences-desktop-font-installer": "font_download",
    "preferences-desktop-keyboard-shortcut": "keyboard",
    "preferences-desktop-notification-bell": "notifications",
    "preferences-desktop-plasma": "style",
    "preferences-desktop-plasma-theme": "style",
    "preferences-desktop-theme-applications": "widgets",
    "preferences-desktop-theme-global": "palette",
    "preferences-desktop-theme-windowdecorations": "web_asset",
    "preferences-desktop-thunderbolt": "bolt",
    "preferences-desktop-user-password": "password",
    "preferences-desktop-virtual": "grid_view",
    "preferences-security-firewall": "security",
    "preferences-smart-status": "hard_drive",
    "preferences-system-disks": "hard_drive",
    "preferences-system-network-connection": "lan",
    "preferences-system-network-proxy": "vpn_lock",
    "preferences-system-power-management": "bolt",
    "preferences-system-session-services": "settings_applications",
    "preferences-system-splash": "auto_awesome",
    "preferences-system-tabbox": "tab",
    "preferences-system-users": "group",
    "preferences-system-windows-actions": "web_asset",
    "preferences-web-browser-shortcuts": "public",
    "plasma-search": "search",
    "krunner": "search",
    "applications-system": "settings", "applications-utilities": "build",
    "applications-accessories": "construction", "applications-development": "code",
    "applications-education": "school", "applications-games": "sports_esports",
    "applications-graphics": "palette", "applications-internet": "public",
    "applications-multimedia": "perm_media", "applications-office": "work",
    "applications-science": "science", "applications-engineering": "engineering",
    "applications-other": "category",
    "system-file-manager": "folder", "system-software-install": "shopping_bag",
    "system-software-update": "system_update", "system-help": "help",
    "system-users": "group", "system-monitor": "monitoring",
    "utilities-terminal": "terminal", "utilities-system-monitor": "monitoring", "utilities-file-archiver": "folder_zip",
    "accessories-text-editor": "edit_note", "accessories-calculator": "calculate",
    "accessories-character-map": "special_character", "accessories-screenshot": "screenshot_region",
    "accessories-camera": "photo_camera",
}

# Where each group is written (directory, fd.o context) and its table.
SYMBOLIC_GROUPS: list[tuple[str, str, dict[str, str]]] = [
    ("actions", "Actions", ACTIONS),
    ("status", "Status", STATUS),
    ("devices", "Devices", DEVICES),
    ("places", "Places", PLACES),
    ("mimetypes", "MimeTypes", MIMETYPES),
    ("categories", "Categories", PREFERENCES),
]

# --------------------------------------------------------------------------
# App icons: (Material symbol, [desktop-file icon names]).  The accent cycles
# primary -> tertiary -> warning -> success per group, in this order.
# Generic symbols only: no brand logos.
# --------------------------------------------------------------------------

APPS: list[tuple[str, list[str]]] = [
    ("folder", ["org.kde.dolphin", "system-file-manager", "nautilus", "org.gnome.Nautilus", "thunar", "pcmanfm"]),
    ("terminal", ["org.kde.konsole", "utilities-terminal", "org.gnome.Terminal", "gnome-terminal", "kitty", "alacritty", "xterm", "org.gnome.Ptyxis"]),
    ("settings", ["systemsettings", "org.kde.systemsettings", "gnome-control-center", "org.gnome.Settings"]),
    ("public", ["firefox", "org.mozilla.firefox", "chromium", "org.chromium.Chromium", "google-chrome", "brave-browser", "org.kde.falkon", "internet-web-browser", "web-browser", "epiphany", "org.gnome.Epiphany", "microsoft-edge", "vivaldi-stable", "opera"]),
    ("edit_note", ["org.kde.kate", "org.kde.kwrite", "accessories-text-editor", "gedit", "org.gnome.TextEditor", "org.gnome.gedit", "mousepad"]),
    ("screenshot_region", ["org.kde.spectacle", "spectacle", "org.gnome.Screenshot", "gnome-screenshot", "flameshot"]),
    ("shopping_bag", ["org.kde.discover", "plasma-discover", "org.gnome.Software", "software-center", "snap-store", "ubuntu-software"]),
    ("picture_as_pdf", ["org.kde.okular", "okular", "org.gnome.Evince", "evince", "org.gnome.Papers", "atril"]),
    ("image", ["org.kde.gwenview", "gwenview", "org.gnome.Loupe", "eog", "org.gnome.eog", "ristretto"]),
    ("play_circle", ["vlc", "org.videolan.VLC", "org.kde.haruna", "mpv", "io.github.celluloid_player.Celluloid", "org.gnome.Totem", "totem", "smplayer"]),
    ("music_note", ["org.kde.elisa", "elisa", "rhythmbox", "org.gnome.Rhythmbox3", "audacious", "org.gnome.Lollypop", "spotify", "org.kde.juk"]),
    ("mail", ["thunderbird", "org.mozilla.Thunderbird", "org.kde.kmail2", "kmail", "evolution", "org.gnome.Evolution", "geary", "org.gnome.Geary", "internet-mail"]),
    ("send", ["telegram", "org.telegram.desktop", "telegram-desktop", "org.kde.neochat"]),
    ("chat", ["discord", "signal-desktop", "org.signal.Signal", "element-desktop", "slack", "whatsapp", "empathy", "pidgin", "internet-chat"]),
    ("description", ["libreoffice-writer", "org.libreoffice.LibreOffice.writer", "libreoffice-startcenter", "libreoffice", "org.kde.calligrawords", "abiword"]),
    ("table", ["libreoffice-calc", "org.libreoffice.LibreOffice.calc", "org.kde.calligrasheets", "gnumeric"]),
    ("slideshow", ["libreoffice-impress", "org.libreoffice.LibreOffice.impress", "org.kde.calligrastage"]),
    ("draw", ["libreoffice-draw", "org.libreoffice.LibreOffice.draw", "inkscape", "org.inkscape.Inkscape", "org.kde.karbon"]),
    ("code", ["code", "visual-studio-code", "com.visualstudio.code", "org.kde.kdevelop", "kdevelop", "codium", "vscodium", "org.gnome.Builder", "org.gnome.gitlab.somas.Apostrophe-dev", "sublime_text", "jetbrains-idea"]),
    ("sports_esports", ["steam", "com.valvesoftware.Steam", "lutris", "net.lutris.Lutris", "heroic", "com.heroicgameslauncher.hgl", "org.kde.kpat", "applications-games"]),
    ("calculate", ["org.kde.kcalc", "kcalc", "org.gnome.Calculator", "gnome-calculator", "accessories-calculator"]),
    ("calendar_month", ["org.kde.korganizer", "org.kde.kalendar", "org.kde.merkuro.calendar", "org.gnome.Calendar", "calendar", "office-calendar"]),
    ("contacts", ["org.kde.kaddressbook", "org.kde.merkuro.contact", "org.gnome.Contacts", "x-office-address-book"]),
    ("task_alt", ["org.kde.ktimetracker", "org.gnome.Todo", "org.kde.kontact", "org.kde.planify", "io.github.alainm23.planify"]),
    ("photo_library", ["org.kde.digikam", "digikam", "org.gnome.Shotwell", "shotwell", "org.kde.kphotoalbum", "org.gnome.Photos"]),
    ("brush", ["org.kde.krita", "krita", "org.gimp.GIMP", "gimp", "org.kde.kolourpaint", "kolourpaint", "mypaint", "pinta"]),
    ("movie_edit", ["org.kde.kdenlive", "kdenlive", "org.shotcut.Shotcut", "openshot", "org.openshot.OpenShot", "olive-editor"]),
    ("view_in_ar", ["blender", "org.blender.Blender", "freecad", "org.freecadweb.FreeCAD"]),
    ("videocam", ["org.kde.kamoso", "org.gnome.Cheese", "cheese", "obs", "com.obsproject.Studio", "org.kde.kdenlive-capture"]),
    ("mic", ["org.gnome.SoundRecorder", "audacity", "org.audacityteam.Audacity", "org.kde.kwave"]),
    ("monitoring", ["org.kde.plasma-systemmonitor", "plasma-systemmonitor", "org.gnome.SystemMonitor", "gnome-system-monitor", "utilities-system-monitor", "htop", "btop"]),
    ("hard_drive", ["org.kde.partitionmanager", "partitionmanager", "gparted", "org.gnome.DiskUtility", "gnome-disks", "org.kde.filelight", "baobab", "org.gnome.baobab"]),
    ("folder_zip", ["org.kde.ark", "ark", "file-roller", "org.gnome.FileRoller", "engrampa", "xarchiver", "peazip"]),
    ("lan", ["org.kde.kdeconnect", "org.kde.kdeconnect.app", "kdeconnect", "org.kde.krdc", "org.kde.krfb", "remmina", "org.remmina.Remmina", "anydesk", "teamviewer"]),
    ("cloud_download", ["org.kde.ktorrent", "ktorrent", "qbittorrent", "org.qbittorrent.qBittorrent", "transmission-gtk", "com.transmissionbt.Transmission", "deluge"]),
    ("menu_book", ["org.kde.calibre", "calibre", "org.kde.koreader", "org.gnome.Evince-alt", "foliate", "com.github.johnfactotum.Foliate", "org.kde.kiwix"]),
    ("newspaper", ["org.kde.akregator", "akregator", "org.gnome.NewsFlash", "io.gitlab.news_flash.NewsFlash", "org.gnome.FeedReader", "liferea"]),
    ("password", ["org.keepassxc.KeePassXC", "keepassxc", "org.kde.kwalletmanager5", "kwalletmanager", "org.gnome.seahorse.Application", "seahorse", "bitwarden", "com.bitwarden.desktop"]),
    ("security", ["org.kde.kgpg", "kgpg", "gufw", "org.kde.kleopatra", "kleopatra"]),
    ("language", ["org.gnome.Translate", "translate", "goldendict", "org.kde.kmouth"]),
    ("sticky_note_2", ["org.kde.knotes", "knotes", "org.gnome.Notes", "joplin", "net.cozic.joplin_desktop", "obsidian", "md.obsidian.Obsidian"]),
    ("schedule", ["org.kde.kclock", "org.gnome.clocks", "clocks", "org.kde.korganizer-clock", "org.kde.ktimer", "ktimer"]),
    ("partly_cloudy_day", ["org.kde.kweather", "org.gnome.Weather", "weather"]),
    ("map", ["org.kde.marble", "marble", "org.gnome.Maps", "gnome-maps", "org.kde.kmymoney-map"]),
    ("account_balance_wallet", ["org.kde.kmymoney", "kmymoney", "org.gnome.Money", "skrooge", "org.kde.skrooge"]),
    ("terminal", ["org.kde.yakuake", "yakuake", "tilix", "com.gexperts.Tilix", "terminator", "konsole", "xfce4-terminal", "wezterm", "org.wezfurlong.wezterm", "foot", "ghostty", "com.mitchellh.ghostty"]),
    ("deployed_code", ["docker", "org.virt-manager.virt-manager", "virt-manager", "org.gnome.Boxes", "virtualbox", "org.kde.kvm", "podman-desktop", "io.podman_desktop.PodmanDesktop", "qemu"]),
    ("science", ["org.kde.kalzium", "kalzium", "org.kde.kstars", "kstars", "org.kde.cantor", "cantor", "org.kde.step", "octave"]),
    ("school", ["org.kde.kturtle", "org.kde.kanagram", "org.kde.parley", "parley", "org.kde.khangman", "org.kde.ktouch", "ktouch"]),
    ("keyboard", ["org.kde.kmenuedit", "org.kde.kcharselect", "kcharselect", "org.gnome.Characters", "gnome-characters", "org.kde.keyboard"]),
    ("apps", ["org.kde.plasma.desktop", "applications-all", "org.kde.plasmashell", "org.kde.kickoff", "org.kde.kmenuedit-apps"]),
    ("smartphone", ["org.kde.kdeconnect.sms", "org.kde.angelfish", "scrcpy", "org.kde.kdeconnect.handler", "org.kde.plasma.phone"]),
    ("verified_user", ["org.kde.kwalletd5", "org.kde.kwalletmanager", "org.kde.polkit-kde-authentication-agent-1", "polkit-kde-authentication-agent-1", "dialog-password-app"]),
    ("system_update", ["org.kde.discover.notifier", "update-manager", "software-properties-gtk", "software-updater", "org.gnome.Software.Update", "ubuntu-update"]),
    ("install_desktop", ["ubiquity", "ubuntu-installer", "calamares", "org.kde.calamares", "system-installer"]),
    ("print", ["org.kde.skanlite", "org.kde.system-config-printer", "system-config-printer", "simple-scan", "org.gnome.SimpleScan", "hplip", "cups"]),
    ("headphones", ["org.pulseaudio.pavucontrol", "pavucontrol", "org.kde.kmix", "kmix", "org.pipewire.Helvum", "qpwgraph", "easyeffects", "com.github.wwmm.easyeffects"]),
    ("palette", ["org.kde.kcolorchooser", "kcolorchooser", "org.gnome.tweaks", "gnome-tweaks", "org.gnome.Extensions", "kvantum", "org.kde.kvantummanager"]),
    ("extension", ["org.gnome.Extensions-alt", "org.kde.plasma.addons", "extension-manager", "com.mattjakeman.ExtensionManager", "flatseal", "com.github.tchx84.Flatseal"]),
    ("developer_board", ["arduino", "cc.arduino.IDE2", "org.kde.kicad", "kicad", "org.kicad.kicad", "platformio"]),
    ("fingerprint", ["org.gnome.seahorse", "fprintd", "org.kde.kinfocenter-fingerprint", "org.freedesktop.fprint"]),
    ("info", ["org.kde.kinfocenter", "kinfocenter", "org.kde.drkonqi", "org.kde.khelpcenter", "khelpcenter", "help-browser", "yelp", "org.gnome.Yelp"]),
]

# Vivid Google hues for app icons: (gradient top, gradient bottom, glyph color).
# Yellow takes a dark glyph because white has poor contrast on it.
APP_ACCENTS = [
    ("#5B9BF8", "#3B78E7", "#FFFFFF"),  # blue
    ("#F2594B", "#DB372B", "#FFFFFF"),  # red
    ("#FDC93A", "#F6B300", "#4A3400"),  # yellow
    ("#3FB661", "#2A9246", "#FFFFFF"),  # green
]

# Glyph em box relative to the 24px circle (ink ends up ~55% of the diameter).
APP_GLYPH_SCALE = 0.62
APP_CIRCLE_RADIUS = 11.5

# --------------------------------------------------------------------------
# Full-color folders (places/scalable), 64x64 grid
# --------------------------------------------------------------------------

# name: (back, front top, front bottom, emblem color)
FOLDER_PALETTES: dict[str, tuple[str, str, str, str]] = {
    "blue": ("#2F6BD6", "#7AABF8", "#5A93F2", "#FFFFFF"),
    "red": ("#C5352A", "#F5918A", "#EC6A5E", "#FFFFFF"),
    "yellow": ("#E69A00", "#FDDA72", "#FCC52C", "#5C4300"),
    "green": ("#1F873C", "#86CF99", "#52B56E", "#FFFFFF"),
}

# folder icon name -> Material symbol emblem (None: plain folder)
FOLDERS: dict[str, str | None] = {
    "folder": None, "inode-directory": None, "folder-blue": None,
    "folder-documents": "description", "folder-download": "download",
    "folder-downloads": "download", "folder-music": "music_note",
    "folder-pictures": "image", "folder-images": "image",
    "folder-videos": "movie", "folder-desktop": "desktop_windows",
    "user-desktop": "desktop_windows", "user-home": "home",
    "folder-home": "home", "folder-publicshare": "share",
    "folder-public": "share", "folder-templates": "note_stack",
    "folder-development": "code", "folder-code": "code",
    "folder-script": "code", "folder-scripts": "code",
    "folder-cloud": "cloud", "folder-network": "lan", "folder-remote": "lan",
    "network-folder": "lan", "network-share": "lan", "network-shares": "lan",
    "remote-folder": "lan", "folder-favorites": "star",
    "folder-important": "priority_high", "folder-git": "commit",
    "folder-tar": "folder_zip", "folder-zip": "folder_zip",
    "folder-recent": "history", "folder-locked": "lock",
    "user-bookmarks": "bookmarks",
}
FOLDER_VARIANTS = {"folder-red": "red", "folder-yellow": "yellow", "folder-green": "green"}
FOLDER_OPEN = "folder-open"
TRASH_EMPTY = ["user-trash", "user-trash-empty", "trash", "trash-empty"]
TRASH_FULL = ["user-trash-full"]

# --------------------------------------------------------------------------
# Full-color mimetype cards (mimetypes/scalable), 64x64 grid
# --------------------------------------------------------------------------

# name: (badge color, glyph color)
BADGES: dict[str, tuple[str, str]] = {
    "blue": ("#4285F4", "#FFFFFF"),
    "red": ("#EA4335", "#FFFFFF"),
    "green": ("#2E9D4F", "#FFFFFF"),
    "yellow": ("#FBBC04", "#4A3400"),
    "orange": ("#F4741A", "#FFFFFF"),
    "purple": ("#9B5DE5", "#FFFFFF"),
    "teal": ("#1597A5", "#FFFFFF"),
    "slate": ("#5F6A78", "#FFFFFF"),
    "gray": ("#8A9099", "#FFFFFF"),
}

# Symbol (from MIMETYPES) -> badge palette, and symbol remaps for the cards.
SYMBOL_BADGE = {
    "picture_as_pdf": "red", "table": "green", "slideshow": "yellow",
    "folder_zip": "yellow", "image": "purple", "gif": "purple", "brush": "purple",
    "movie": "red", "audio_file": "orange", "queue_music": "orange",
    "piano": "orange", "music_note": "orange", "article": "blue",
    "description": "blue", "menu_book": "blue", "event": "blue",
    "code": "slate", "terminal": "slate", "html": "slate", "css": "slate",
    "javascript": "slate", "data_object": "slate", "extension": "slate",
    "database": "slate", "font_download": "slate", "deployed_code": "teal",
    "album": "teal", "key": "teal", "verified": "teal", "verified_user": "teal",
    "lock": "teal", "palette": "teal", "draw": "purple", "contacts": "blue",
    "calendar_month": "blue", "cloud_download": "teal",
}
SYMBOL_REMAP = {"table": "table_chart", "audio_file": "music_note", "draft": "unknown_document"}
# name -> (symbol, badge) overrides
MIME_OVERRIDES: dict[str, tuple[str, str]] = {
    "text-x-generic": ("description", "blue"), "text-plain": ("article", "blue"),
    "text-markdown": ("markdown", "blue"), "text-x-markdown": ("markdown", "blue"),
    "application-octet-stream": ("unknown_document", "gray"),
    "application-x-generic": ("unknown_document", "gray"),
    "unknown": ("unknown_document", "gray"), "inode-x-generic": ("unknown_document", "gray"),
    "application-x-executable": ("terminal", "slate"),
    "application-x-shellscript": ("terminal", "slate"),
    "text-x-script": ("terminal", "slate"),
    "package-x-generic": ("deployed_code", "teal"),
    "application-x-iso9660-image": ("album", "teal"),
    "audio-x-generic": ("music_note", "orange"),
    "x-office-spreadsheet": ("table_chart", "green"),
    "x-office-spreadsheet-template": ("table_chart", "green"),
}
# Extra freedesktop names that have no entry in MIMETYPES.
MIME_EXTRA: dict[str, tuple[str, str]] = {
    "text-x-python": ("code", "slate"), "text-x-csrc": ("code", "slate"),
    "text-x-c++src": ("code", "slate"), "text-x-chdr": ("code", "slate"),
    "text-x-java": ("code", "slate"), "text-x-javascript": ("javascript", "slate"),
    "text-javascript": ("javascript", "slate"), "text-x-rust": ("code", "slate"),
    "text-x-go": ("code", "slate"), "text-x-sh": ("terminal", "slate"),
    "text-csv": ("table_chart", "green"), "text-x-csv": ("table_chart", "green"),
    "application-vnd.ms-excel": ("table_chart", "green"),
    "application-vnd.openxmlformats-officedocument.spreadsheetml.sheet": ("table_chart", "green"),
    "application-vnd.openxmlformats-officedocument.wordprocessingml.document": ("description", "blue"),
    "application-vnd.openxmlformats-officedocument.presentationml.presentation": ("slideshow", "yellow"),
    "application-x-7z-compressed": ("folder_zip", "yellow"),
    "application-x-tar": ("folder_zip", "yellow"),
    "image-bmp": ("image", "purple"), "image-tiff": ("image", "purple"),
    "image-avif": ("image", "purple"), "image-heif": ("image", "purple"),
    "video-x-msvideo": ("movie", "red"), "video-quicktime": ("movie", "red"),
    "video-ogg": ("movie", "red"), "audio-aac": ("music_note", "orange"),
    "audio-mp4": ("music_note", "orange"), "audio-x-ms-wma": ("music_note", "orange"),
    "font-ttf": ("font_download", "slate"), "font-otf": ("font_download", "slate"),
    "font-woff": ("font_download", "slate"), "application-x-font-ttf": ("font_download", "slate"),
}

# --------------------------------------------------------------------------
# SVG writers
# --------------------------------------------------------------------------

_SVG_OPEN = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">'
_SVG64 = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">'


def symbolic_svg(path_data: str) -> str:
    """Recolorable KDE symbolic SVG (one path, ColorScheme-Text)."""
    return (
        f"{_SVG_OPEN}"
        f'<style id="current-color-scheme" type="text/css">'
        f".ColorScheme-Text{{color:{DEFAULT_TEXT};}}</style>"
        f'<path class="ColorScheme-Text" style="fill:currentColor" d="{path_data}"/>'
        f"</svg>\n"
    )


def _vgrad(gid: str, top: str, bottom: str, y1: float = 0, y2: float = 1) -> str:
    return (
        f'<linearGradient id="{gid}" x1="0" y1="{y1}" x2="0" y2="{y2}">'
        f'<stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/>'
        f"</linearGradient>"
    )


def app_svg(path_data: str, top: str = "", bottom: str = "", fg: str = "") -> str:
    """Unified Antigravity/Gemini-style app icon: crisp white squircle with a
    Google Blue-anchored iridescent gradient symbol centered inside."""
    return (
        f"{_SVG_OPEN}<defs>"
        f"{_vgrad('bg', '#FFFFFF', '#F1F4F9')}"
        f'<linearGradient id="gm" x1="0.08" y1="0.88" x2="0.92" y2="0.12">'
        f'<stop offset="0%" stop-color="#4285F4"/>'
        f'<stop offset="42%" stop-color="#4285F4"/>'
        f'<stop offset="68%" stop-color="#EA4335"/>'
        f'<stop offset="86%" stop-color="#FBBC04"/>'
        f'<stop offset="100%" stop-color="#34A853"/>'
        f"</linearGradient>"
        f"</defs>"
        f'<rect x="1" y="1" width="22" height="22" rx="5.5" ry="5.5" '
        f'fill="url(#bg)" stroke="#DCE1EA" stroke-width="0.45"/>'
        f'<path fill="url(#gm)" d="{path_data}"/>'
        f"</svg>\n"
    )


_FOLDER_BACK = (
    "M8 10h15.2c1.8 0 3.4.8 4.5 2.1l1.7 2.1c.4.5 1 .8 1.7.8H56a4 4 0 0 1 4 4v28"
    "a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4V14a4 4 0 0 1 4-4z"
)
_FOLDER_FRONT = "M4 28a5 5 0 0 1 5-5h46a5 5 0 0 1 5 5v22a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4z"


def folder_svg(pal: tuple[str, str, str, str], emblem: str | None = None,
               opened: bool = False) -> str:
    back, top, bottom, fg = pal
    f = _font_filled()
    parts = [f"{_SVG64}<defs>{_vgrad('f', top, bottom, 0.3, 1)}</defs>",
             f'<path d="{_FOLDER_BACK}" fill="{back}"/>']
    if opened:
        parts.append('<rect x="10" y="17" width="42" height="20" rx="3" fill="#FFFFFF" opacity="0.92"/>')
        parts.append(
            f'<g transform="translate(9.2 0) skewX(-10)"><path d="{_FOLDER_FRONT}" fill="url(#f)"/></g>'
        )
    else:
        parts.append(f'<path d="{_FOLDER_FRONT}" fill="url(#f)"/>')
    if emblem:
        parts.append(f'<path fill="{fg}" opacity="0.95" d="{f.glyph_path(emblem, 25, 32, 39.5)}"/>')
    parts.append("</svg>\n")
    return "".join(parts)


def trash_svg(full: bool) -> str:
    f = _font_filled()
    parts = [f"{_SVG64}<defs>{_vgrad('t', '#9AAAB5', '#667C8A')}</defs>"]
    if full:
        parts.append('<rect x="19" y="9" width="17" height="19" rx="2.5" fill="#FDD663" transform="rotate(-14 27 18)"/>')
        parts.append('<rect x="30" y="7" width="17" height="19" rx="2.5" fill="#F28B82" transform="rotate(11 38 16)"/>')
        parts.append(f'<path fill="url(#t)" d="{f.glyph_path("delete", 54, 32, 36)}"/>')
    else:
        parts.append(f'<path fill="url(#t)" d="{f.glyph_path("delete", 58, 32, 32)}"/>')
    parts.append("</svg>\n")
    return "".join(parts)


_CARD = "M16 4h22.5L53 18.5V55a5 5 0 0 1-5 5H16a5 5 0 0 1-5-5V9a5 5 0 0 1 5-5z"
_CARD_FOLD = "M38.5 4v10.5a4 4 0 0 0 4 4H53z"


def mime_svg(symbol: str, palette: str) -> str:
    badge, fg = BADGES[palette]
    f = _font_filled()
    return (
        f"{_SVG64}<defs>{_vgrad('c', '#FFFFFF', '#E9ECF0')}</defs>"
        f'<path d="{_CARD}" fill="url(#c)" stroke="#CDD2D8" stroke-width="1"/>'
        f'<path d="{_CARD_FOLD}" fill="#CDD2D8"/>'
        f'<rect x="17" y="11" width="15" height="3" rx="1.5" fill="#D5D9DE"/>'
        f'<rect x="17" y="17" width="10" height="3" rx="1.5" fill="#D5D9DE"/>'
        f'<rect x="18.5" y="28" width="27" height="27" rx="8" fill="{badge}"/>'
        f'<path fill="{fg}" d="{f.glyph_path(symbol, 22, 32, 41.5)}"/>'
        f"</svg>\n"
    )


def _index_theme(dirs: list[tuple[str, str, int, int, int]]) -> str:
    """index.theme text for (directory, context, size, min, max) tuples."""
    names = ",".join(d[0] for d in dirs)
    out = [
        "[Icon Theme]",
        "Name=Material Glass",
        "Comment=Material Design 3 Expressive icons (Material Symbols Rounded)",
        "Inherits=breeze,breeze-dark,hicolor",
        f"Directories={names}",
        "FollowsColorScheme=true",
        "",
    ]
    for d, ctx, size, lo, hi in dirs:
        out += [
            f"[{d}]", f"Size={size}", f"MinSize={lo}", f"MaxSize={hi}",
            f"Context={ctx}", "Type=Scalable", "",
        ]
    return "\n".join(out)


def _link(link: Path, target: str) -> None:
    """(Re)create a relative symlink ``link`` -> ``target``."""
    if link.is_symlink() or link.exists():
        link.unlink()
    os.symlink(target, link)


def _mime_styles() -> dict[str, tuple[str, str]]:
    """Every colored mimetype name -> (filled symbol, badge palette)."""
    styles: dict[str, tuple[str, str]] = {}
    for name, symbol in MIMETYPES.items():
        sym = SYMBOL_REMAP.get(symbol, symbol)
        styles[name] = (sym, SYMBOL_BADGE.get(symbol, "slate"))
    styles.update(MIME_EXTRA)
    styles.update(MIME_OVERRIDES)
    return styles


def write_icons(schemes: dict, out_dir: Path) -> list[Path]:
    """Generate the whole icon theme into ``out_dir``; return written paths.

    ``schemes`` is the dict from tokens/generated/scheme.json (kept for API
    compatibility; the colored icons use fixed Google hues).  Raises
    ``KeyError`` if a mapped Material Symbol does not exist in the font.
    """
    out_dir = Path(out_dir)
    if out_dir.exists():
        shutil.rmtree(out_dir)  # generated output: always rebuild from scratch
    font = _font()
    filled = _font_filled()
    written: list[Path] = []
    dirs: list[tuple[str, str, int, int, int]] = []

    def put(path: Path, text: str) -> None:
        path.write_text(text, encoding="utf-8")
        written.append(path)

    def need(sym: str, name: str) -> None:
        if not filled.has(sym):
            raise KeyError(f"unknown Material Symbol {sym!r} for {name!r}")

    folder_names = (set(FOLDERS) | set(FOLDER_VARIANTS) | {FOLDER_OPEN}
                    | set(TRASH_EMPTY) | set(TRASH_FULL))
    mime_styles = _mime_styles()
    colored = {"places": folder_names, "mimetypes": set(mime_styles)}

    # --- symbolic icons ----------------------------------------------------
    for cat, ctx, table in SYMBOLIC_GROUPS:
        rel = f"{cat}/symbolic"
        dirs.append((rel, ctx, 16, 8, 48))
        d = out_dir / rel
        d.mkdir(parents=True, exist_ok=True)
        skip = colored.get(cat, set())
        for name, symbol in sorted(table.items()):
            if not font.has(symbol):
                raise KeyError(f"unknown Material Symbol {symbol!r} for {name!r}")
            svg = symbolic_svg(font.path(symbol))
            if name in skip:
                # color version lives in <cat>/scalable; keep only -symbolic
                if not name.endswith("-symbolic"):
                    put(d / f"{name}-symbolic.svg", svg)
                continue
            real = d / f"{name}.svg"
            put(real, svg)
            if not name.endswith("-symbolic"):
                link = d / f"{name}-symbolic.svg"
                _link(link, real.name)
                written.append(link)
        # symbolic variants of colored names that are not in the table
        if cat == "places":
            for name in sorted(folder_names - set(table)):
                if name in FOLDER_VARIANTS or name in FOLDERS or name in TRASH_FULL \
                        or name in TRASH_EMPTY or name == FOLDER_OPEN:
                    sym = {"user-trash-full": "delete"}.get(name) or FOLDERS.get(name) or "folder"
                    sym = {"description": "folder_open"}.get(sym, sym)
                    if not font.has(sym):
                        sym = "folder"
                    put(d / f"{name}-symbolic.svg", symbolic_svg(font.path(sym)))
        if cat == "mimetypes":
            for name in sorted(set(mime_styles) - set(table)):
                sym = mime_styles[name][0]
                sym = {"unknown_document": "draft"}.get(sym, sym)
                if not font.has(sym):
                    sym = "draft"
                put(d / f"{name}-symbolic.svg", symbolic_svg(font.path(sym)))

    # --- colored folders / trash ---------------------------------------------
    rel = "places/scalable"
    dirs.append((rel, "Places", 64, 16, 512))
    d = out_dir / rel
    d.mkdir(parents=True, exist_ok=True)
    blue = FOLDER_PALETTES["blue"]
    for name, emblem in FOLDERS.items():
        if emblem:
            need(emblem, name)
        put(d / f"{name}.svg", folder_svg(blue, emblem))
    for name, hue in FOLDER_VARIANTS.items():
        put(d / f"{name}.svg", folder_svg(FOLDER_PALETTES[hue]))
    put(d / f"{FOLDER_OPEN}.svg", folder_svg(blue, opened=True))
    for name in TRASH_EMPTY:
        put(d / f"{name}.svg", trash_svg(False))
    for name in TRASH_FULL:
        put(d / f"{name}.svg", trash_svg(True))

    # --- colored mimetype cards ----------------------------------------------
    rel = "mimetypes/scalable"
    dirs.append((rel, "MimeTypes", 64, 16, 512))
    d = out_dir / rel
    d.mkdir(parents=True, exist_ok=True)
    for name, (sym, pal) in sorted(mime_styles.items()):
        need(sym, name)
        put(d / f"{name}.svg", mime_svg(sym, pal))

    # --- app icons (identical in both themes) ----------------------------------
    rel = "apps/scalable"
    dirs.append((rel, "Applications", 64, 16, 512))
    d = out_dir / rel
    d.mkdir(parents=True, exist_ok=True)
    seen: set[str] = set()
    for i, (symbol, names) in enumerate(APPS):
        need(symbol, names[0])
        top, bottom, fg = APP_ACCENTS[i % len(APP_ACCENTS)]
        svg = app_svg(filled.path(symbol, scale=APP_GLYPH_SCALE), top, bottom, fg)
        for name in names:
            if name in seen:  # first group wins for duplicate names
                continue
            seen.add(name)
            put(d / f"{name}.svg", svg)

    # --- index.theme -------------------------------------------------------
    # color dirs first so large sizes resolve to them
    order = sorted(dirs, key=lambda t: 0 if t[0].endswith("/scalable") else 1)
    put(out_dir / "index.theme", _index_theme(order))
    return written
