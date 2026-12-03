// SoundPlayer: plays one of the WAV files in ./sounds (made by tools/m3build/sounds.py)
// with pw-play, or paplay without PipeWire. Running a player process keeps
// QtMultimedia, and its memory, out of plasmashell.

import QtQuick
import org.kde.plasma.plasma5support as P5Support

Item {
    id: player
    visible: false

    property real volume: 0.6
    property int serial: 0

    function play(name) {
        const file = decodeURIComponent(Qt.resolvedUrl("sounds/" + name + ".wav").toString().replace(/^file:\/\//, ""));
        const quoted = "'" + file.replace(/'/g, "'\\''") + "'";
        // The trailing comment makes every call a distinct DataSource source.
        executable.connectSource("pw-play --media-role=Notification --volume=" + volume + " " + quoted
                                 + " 2>/dev/null || paplay " + quoted + " #" + (++serial));
    }

    P5Support.DataSource {
        id: executable
        engine: "executable"
        onNewData: sourceName => disconnectSource(sourceName)
    }
}
