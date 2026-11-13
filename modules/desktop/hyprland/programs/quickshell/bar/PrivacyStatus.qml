import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    required property string helperPath
    property bool available: false
    property var screens: []
    property var microphones: []
    property bool screenUnknown: false
    property bool micUnknown: false

    function clear(): void {
        root.available = false;
        root.screens = [];
        root.microphones = [];
        root.screenUnknown = false;
        root.micUnknown = false;
    }

    Process {
        id: observer
        command: ["python3", root.helperPath]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    const state = JSON.parse(line);
                    root.available = state.available === true;
                    root.screens = state.screens || [];
                    root.microphones = state.microphones || [];
                    root.screenUnknown = state.screenUnknown === true;
                    root.micUnknown = state.micUnknown === true;
                } catch (error) {
                    root.clear();
                }
            }
        }
        onExited: (code, status) => {
            root.clear();
            retry.start();
        }
    }
    Timer {
        id: retry
        interval: 5000
        onTriggered: observer.running = true
    }
}
