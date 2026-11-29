/*
    Now-playing card for the lock screen, restyled from the Breeze version.
*/

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.private.mpris as Mpris

import "../components/m3" as M3

Item {
    id: media

    required property M3.Tokens tokens
    // Emitted on any interaction so the lock screen does not fade out meanwhile.
    signal interacted()

    visible: instantiator.count > 0
    implicitHeight: visible ? 56 : 0
    implicitWidth: 320

    Repeater {
        id: instantiator
        model: Mpris.MultiplexerModel { }

        RowLayout {
            anchors.fill: parent
            spacing: 12
            enabled: model.canControl

            Image {
                Layout.preferredWidth: height
                Layout.fillHeight: true
                visible: status === Image.Loading || status === Image.Ready
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                source: model.artUrl
                sourceSize.height: height * 2
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    textFormat: Text.PlainText
                    color: media.tokens.color.onSurface
                    font.family: media.tokens.type.plain
                    font.pixelSize: media.tokens.type.titleSmall.size
                    font.weight: media.tokens.type.titleSmall.weight
                    text: model.track.length > 0
                            ? model.track
                            : (model.playbackStatus > Mpris.PlaybackStatus.Stopped
                                ? i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "No title")
                                : i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "No media playing"))
                }

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    textFormat: Text.PlainText
                    color: media.tokens.color.onSurfaceVariant
                    font.family: media.tokens.type.plain
                    font.pixelSize: media.tokens.type.bodySmall.size
                    // if no artist is given, show player name instead
                    text: model.artist || model.identity
                }
            }

            M3.IconButton {
                tokens: media.tokens
                icon: LayoutMirroring.enabled ? "skip_next" : "skip_previous"
                visible: model.canGoBack || model.canGoNext
                enabled: model.canGoPrevious
                onClicked: {
                    media.interacted();
                    model.container.Previous();
                }
            }

            M3.IconButton {
                tokens: media.tokens
                variant: "tonal"
                size: 48
                icon: model.playbackStatus === Mpris.PlaybackStatus.Playing ? "pause" : "play_arrow"
                onClicked: {
                    media.interacted();
                    model.container.PlayPause();
                }
            }

            M3.IconButton {
                tokens: media.tokens
                icon: LayoutMirroring.enabled ? "skip_previous" : "skip_next"
                visible: model.canGoBack || model.canGoNext
                enabled: model.canGoNext
                onClicked: {
                    media.interacted();
                    model.container.Next();
                }
            }
        }
    }
}
