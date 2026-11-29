# Material Glass - QtQuick Controls 2 style

`org.kde.materialglass` restyles QML-drawn controls (Kirigami apps, System Settings,
Discover, ...) in Material 3 Expressive. It is pure QML, no C++.

Overridden: Button, ToolButton, CheckBox, RadioButton, Switch, TextField, Slider,
ProgressBar, ItemDelegate, ScrollBar, Menu, MenuItem, ToolTip, ComboBox.
Everything else falls back to `org.kde.desktop`.

## How the fallback works

`qmldir` contains `import org.kde.desktop auto`, the same mechanism Qt's own Fusion
and Material styles use for `QtQuick.Controls.Basic`. Types listed in our qmldir win;
all other controls resolve from `org.kde.desktop`. `Menu` and `ToolTip` additionally
derive from the `org.kde.desktop` types and only replace their look.

## Colors

`m3/Tokens.qml` is a copy of `plasma/shared/m3/Tokens.qml`. Re-copy it whenever the
tokens change: `write_qqc2(Path("."))` from `tools/m3build/qqc2.py`.
Light/dark follows `Kirigami.Theme.backgroundColor`.

## Enable

    tools/install-qqc2.sh            # copies to ~/.local/lib/qt6/qml/org/kde/materialglass
    tools/install-qqc2.sh --uninstall

The script writes `~/.config/plasma-workspace/env/material-glass.sh` exporting
`QT_QUICK_CONTROLS_STYLE=org.kde.materialglass` and `QML_IMPORT_PATH`/`QML2_IMPORT_PATH`
(`~/.local/lib/qt6/qml`). Log out and in. To try one app first:

    QT_QUICK_CONTROLS_STYLE=org.kde.materialglass QML_IMPORT_PATH=~/.local/lib/qt6/qml systemsettings

## Caveats

- Verified: the style loads and overrides/falls back correctly (headless
  `qmltestrunner`); `KDEPlasmaPlatformTheme6.so` references `QQuickStyle::name()` and
  `QQuickStyle::setStyle()`.
- Assumed (not verified): the platform theme only forces `org.kde.desktop` when no
  style is configured, so the env var wins. Apps that call `QQuickStyle::setStyle()`
  unconditionally, or that ship a `qtquickcontrols2.conf`, ignore it.
- Plasma Shell/plasmoids use their own Plasma style and are unaffected.
- Widget controls (QStyle) are not touched; that is the separate `MaterialGlass` QStyle.
