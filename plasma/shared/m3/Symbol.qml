// Symbol: a Material Symbols Rounded icon, drawn from the variable icon font
// by its ligature name (for example "wifi", "bluetooth", "dark_mode").
// Install the font with tools/install-fonts.sh.

import QtQuick

Text {
    id: symbol

    required property Tokens tokens
    property string name: ""
    property real size: 24
    property bool filled: false
    property int weight: 400

    text: name
    color: tokens.color.onSurface
    font.family: tokens.type.icons
    font.pixelSize: size
    font.variableAxes: ({ "FILL": filled ? 1 : 0, "wght": weight, "opsz": Math.max(20, Math.min(48, size)), "GRAD": 0 })
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    renderType: Text.QtRendering
    textFormat: Text.PlainText
    width: size
    height: size
}
