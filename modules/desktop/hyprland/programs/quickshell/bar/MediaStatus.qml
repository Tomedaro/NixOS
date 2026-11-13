import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Scope {
    id: root
    required property string cavaConfigPath
    readonly property string silence: "▁▁▁▁▁▁▁▁▁▁"
    property string bars: silence
    property bool available: false
    readonly property var players: Mpris.players.values
    readonly property var player: {
        const list = root.players;
        return list.find(p => p.isPlaying) || list[0] || null;
    }
    readonly property string mediaDescription: player ? [player.identity, [player.trackArtist, player.trackTitle].filter(Boolean).join(" — "), player.isPlaying ? "Playing" : "Paused or stopped"].filter(Boolean).join("\n") : "No media player available"

    function togglePlaying(): void {
        Quickshell.execDetached(["playerctl", "play-pause"]);
    }

    Process {
        id: cava
        command: ["cava", "-p", root.cavaConfigPath]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const values = line.trim().split(";").filter(value => value.length > 0);
                if (values.length !== 10 || values.some(value => !/^[0-7]$/.test(value)))
                    return;
                const glyphs = "▁▂▃▄▅▆▇█";
                root.bars = values.map(value => glyphs[Number(value)]).join("");
                root.available = true;
            }
        }
        onExited: (code, status) => {
            root.available = false;
            root.bars = root.silence;
            retry.start();
        }
    }
    Timer {
        id: retry
        interval: 5000
        onTriggered: cava.running = true
    }
}
