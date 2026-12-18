import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property var snapshot: unavailable("Connecting to keyboard controller")
    property string actionError: ""
    readonly property bool busy: action.running

    function unavailable(message: string): var {
        return {
            status: "unavailable",
            message: message,
            activeProfile: "",
            label: "",
            profiles: [],
            devices: []
        };
    }
    function receive(line: string): void {
        try {
            const data = JSON.parse(line);
            if (!data || !["ready", "error", "unavailable"].includes(data.status) || typeof data.message !== "string" || (data.activeProfile !== null && typeof data.activeProfile !== "string") || typeof data.label !== "string" || !Array.isArray(data.profiles) || !Array.isArray(data.devices))
                throw new Error("Invalid keyboard snapshot");
            snapshot = data;
            if (data.status === "ready")
                actionError = "";
        } catch (error) {
            snapshot = unavailable("Invalid keyboard controller response");
        }
    }
    function select(args: var): void {
        if (action.running)
            return;
        actionError = "";
        action.command = ["instrument-keyboard"].concat(args);
        action.running = true;
    }

    Process {
        id: watch
        command: ["instrument-keyboard", "watch"]
        running: true
        stdout: SplitParser {
            onRead: line => root.receive(line)
        }
        onExited: {
            root.snapshot = root.unavailable("Keyboard controller disconnected; retrying");
            retry.restart();
        }
    }
    Timer {
        id: retry
        interval: 3000
        onTriggered: watch.running = true
    }
    Process {
        id: action
        stdout: StdioCollector {
            id: actionOutput
        }
        stderr: StdioCollector {
            id: actionErrors
        }
        onExited: (code, status) => {
            if (code === 0 && status === 0 && actionOutput.text.trim())
                root.receive(actionOutput.text);
            if (code !== 0 || status !== 0) {
                root.actionError = actionErrors.text.trim() || "Keyboard action failed";
                if (actionOutput.text.trim()) {
                    try {
                        const result = JSON.parse(actionOutput.text);
                        if (result.message)
                            root.actionError = result.message;
                    } catch (error) {}
                }
            }
        }
    }
}
