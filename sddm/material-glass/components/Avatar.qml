// Avatar: circular user picture rendered with pure QtQuick Canvas (no QtQuick.Effects),
// falling back cleanly to a Material Symbol "person" on primaryContainer.

import QtQuick
import "m3"

Item {
    id: avatar

    required property Tokens tokens
    property url source
    property real size: 96
    property bool selected: false

    implicitWidth: size
    implicitHeight: size

    readonly property bool hasImage: photoCanvas.loadedUrl !== "" && photoCanvas.isImageLoaded(photoCanvas.loadedUrl)

    Rectangle {
        id: disc
        anchors.fill: parent
        radius: width / 2
        color: avatar.tokens.color.primaryContainer
        border.width: avatar.selected ? 2 : 0
        border.color: avatar.tokens.color.primary
    }

    Symbol {
        anchors.centerIn: parent
        tokens: avatar.tokens
        name: "person"
        filled: true
        size: avatar.size * 0.5
        color: avatar.tokens.color.onPrimaryContainer
        visible: !avatar.hasImage
    }

    Image {
        id: probe
        visible: false
        asynchronous: true
        source: avatar.source
        onStatusChanged: {
            if (status === Image.Ready) {
                photoCanvas.syncSource();
            }
        }
    }

    Canvas {
        id: photoCanvas
        anchors.fill: parent
        anchors.margins: avatar.selected ? 3 : 0
        antialiasing: true
        renderTarget: Canvas.Image

        property string loadedUrl: ""

        function syncSource() {
            const url = avatar.source ? String(avatar.source) : "";
            if (url === loadedUrl) {
                requestPaint();
                return;
            }
            if (loadedUrl !== "") {
                unloadImage(loadedUrl);
            }
            loadedUrl = url;
            if (loadedUrl !== "") {
                loadImage(loadedUrl);
            }
            requestPaint();
        }

        Component.onCompleted: syncSource()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onImageLoaded: requestPaint()

        Connections {
            target: avatar
            function onSourceChanged() { photoCanvas.syncSource(); }
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            if (!loadedUrl || !isImageLoaded(loadedUrl) || width <= 0 || height <= 0) {
                return;
            }

            const r = Math.min(width, height) / 2;
            ctx.save();
            ctx.beginPath();
            ctx.arc(width / 2, height / 2, r, 0, Math.PI * 2);
            ctx.closePath();
            ctx.clip();

            const iw = probe.implicitWidth;
            const ih = probe.implicitHeight;
            if (iw > 0 && ih > 0) {
                const side = Math.min(iw, ih);
                const sx = (iw - side) / 2;
                const sy = (ih - side) / 2;
                ctx.drawImage(loadedUrl, sx, sy, side, side, 0, 0, width, height);
            } else {
                ctx.drawImage(loadedUrl, 0, 0, width, height);
            }
            ctx.restore();
        }
    }
}
