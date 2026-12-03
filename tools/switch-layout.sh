#!/usr/bin/env bash
# switch-layout.sh - switch Material Glass panel layouts live without touching desktop widgets.
#
# Usage:
#   ./tools/switch-layout.sh islands   # top-center Dynamic Island + bottom dock (both dodgewindows)
#   ./tools/switch-layout.sh shelf     # single unified always-on bottom island (ChromeOS / M3 Shelf)
set -euo pipefail

MODE="${1:-}"
case "$MODE" in
  islands|shelf) ;;
  -h|--help|"")
    sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  *)
    echo "Unknown layout '$MODE'. Expected: islands or shelf." >&2
    exit 2
    ;;
esac

JS="$(cat <<EOF
const MODE = "${MODE}";
const HIDDEN_TRAY_ITEMS = [
    "org.kde.plasma.networkmanagement",
    "org.kde.plasma.volume",
    "org.kde.plasma.bluetooth",
    "org.kde.plasma.battery",
    "org.kde.plasma.brightness",
    "org.kde.plasma.mediacontroller",
];

function configureTray(systray) {
    systray.currentConfigGroup = ["General"];
    systray.writeConfig("hiddenItems", HIDDEN_TRAY_ITEMS);
    systray.writeConfig("iconSpacing", 2);
    systray.writeConfig("scaleIconsToFit", false);
    const inner = desktopById(Number(systray.readConfig("SystrayContainmentId", 0)));
    if (inner) {
        inner.currentConfigGroup = ["General"];
        inner.writeConfig("hiddenItems", HIDDEN_TRAY_ITEMS);
        inner.writeConfig("iconSpacing", 2);
        inner.writeConfig("scaleIconsToFit", false);
    }
}

function configureClock(clock) {
    clock.currentConfigGroup = ["Appearance"];
    clock.writeConfig("autoFontAndSize", false);
    clock.writeConfig("fontFamily", "Google Sans");
    clock.writeConfig("fontSize", 10);
    clock.writeConfig("boldText", false);
    clock.writeConfig("showDate", true);
    clock.writeConfig("dateFormat", "custom");
    clock.writeConfig("customDateFormat", "d MMM");
}

function configureTasks(tasks) {
    tasks.currentConfigGroup = ["General"];
    tasks.writeConfig("indicateAudioStreams", false);
    tasks.writeConfig("launchers", [
        "preferred://browser",
        "preferred://filemanager",
        "applications:org.kde.konsole.desktop",
        "applications:systemsettings.desktop",
    ]);
}

// Replace only panels — desktop containments and user widgets stay untouched.
for (const p of panels()) {
    p.remove();
}

if (MODE === "islands") {
    const apps = new Panel;
    apps.location = "bottom";
    apps.height = 60;
    apps.floating = true;
    apps.lengthMode = "fit";
    apps.alignment = "center";
    apps.hiding = "dodgewindows";
    apps.addWidget("materialglass.launcher");
    configureTasks(apps.addWidget("org.kde.plasma.icontasks"));

    const status = new Panel;
    status.location = "top";
    status.height = 54;
    status.floating = true;
    status.lengthMode = "fit";
    status.alignment = "center";
    status.hiding = "dodgewindows";
    configureTray(status.addWidget("org.kde.plasma.systemtray"));
    status.addWidget("materialglass.divider");
    status.addWidget("materialglass.quicksettings");
    status.addWidget("materialglass.divider");
    configureClock(status.addWidget("org.kde.plasma.digitalclock"));
} else if (MODE === "shelf") {
    // Single unified always-on bottom island (ChromeOS / M3 Shelf).
    const shelf = new Panel;
    shelf.location = "bottom";
    shelf.height = 58;
    shelf.floating = true;
    shelf.lengthMode = "fill";
    shelf.alignment = "center";
    shelf.hiding = "none";
    shelf.addWidget("materialglass.launcher");
    configureTasks(shelf.addWidget("org.kde.plasma.icontasks"));
    shelf.addWidget("org.kde.plasma.panelspacer");
    configureTray(shelf.addWidget("org.kde.plasma.systemtray"));
    shelf.addWidget("materialglass.divider");
    shelf.addWidget("materialglass.quicksettings");
    shelf.addWidget("materialglass.divider");
    configureClock(shelf.addWidget("org.kde.plasma.digitalclock"));
}
EOF
)"

kwriteconfig6 --file material-glassrc --group Layout --key mode "$MODE" 2>/dev/null || true
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$JS"
echo "Applied Material Glass panel layout: $MODE (desktop widgets preserved)."
