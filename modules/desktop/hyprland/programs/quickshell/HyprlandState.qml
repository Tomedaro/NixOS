import Quickshell
import Quickshell.Io
import QtQuick

// Quickshell 0.3.2's Hyprland singleton does not reconnect its event socket.
// Keep one explicit event connection and resnapshot only on connect or relevant events.
Scope {
    id: root

    readonly property var snapshot: _snapshot
    property var _snapshot: ({
            status: "loading",
            message: "Connecting to Hyprland",
            monitors: [],
            workspaces: []
        })
    readonly property string signature: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || ""
    readonly property string runtimeDirectory: Quickshell.env("XDG_RUNTIME_DIR") || ""
    readonly property string eventPath: signature && runtimeDirectory ? runtimeDirectory + "/hypr/" + signature + "/.socket2.sock" : ""
    property int _epoch: 0
    property bool _fetching: false
    property bool _pending: false

    function clear(status: string, message: string): void {
        _snapshot = {
            status,
            message,
            monitors: [],
            workspaces: []
        };
    }

    function disconnected(): void {
        _epoch += 1;
        _fetching = false;
        _pending = false;
        debounce.stop();
        clear("unavailable", "Hyprland connection unavailable; no cached state is shown");
        if (eventPath)
            retry.restart();
    }

    function refresh(): void {
        if (!events.connected)
            return;
        if (_fetching)
            _pending = true;
        else
            debounce.start();
    }

    function identity(workspace): string {
        if (!workspace || typeof workspace.name !== "string" || !workspace.name)
            return "";
        if (typeof workspace.address === "string" && workspace.address)
            return "address:" + workspace.address;
        if (Number.isInteger(workspace.id))
            return "id:" + workspace.id;
        return "name:" + workspace.name;
    }

    function failed(epoch: int, message: string): void {
        if (epoch !== _epoch || !events.connected)
            return;
        _fetching = false;
        _pending = false;
        clear("error", message);
        retry.restart();
    }

    function publish(epoch: int, monitorRows, workspaceRows): void {
        if (epoch !== _epoch || !events.connected)
            return;
        // An event during a request invalidates the pair; fetch once more, not in parallel.
        if (_pending) {
            _fetching = false;
            _pending = false;
            debounce.start();
            return;
        }
        try {
            if (!Array.isArray(monitorRows) || !Array.isArray(workspaceRows))
                throw new Error("Expected snapshot arrays");
            const monitorNames = new Set();
            const monitors = monitorRows.map(m => {
                if (!m || typeof m.name !== "string" || !m.name || monitorNames.has(m.name) || !Number.isInteger(m.id) || !Number.isFinite(m.scale) || m.scale <= 0 || !Number.isFinite(m.width) || !Number.isFinite(m.height))
                    throw new Error("Invalid monitor identity or geometry");
                monitorNames.add(m.name);
                return {
                    id: m.id,
                    name: m.name,
                    width: m.width,
                    height: m.height,
                    scale: m.scale,
                    focused: m.focused === true,
                    activeKeys: [identity(m.activeWorkspace), identity(m.specialWorkspace)].filter(k => k)
                };
            }).sort((a, b) => a.id - b.id);
            const keys = new Set();
            const workspaces = workspaceRows.map(w => {
                const key = identity(w);
                if (!key || keys.has(key) || typeof w.monitor !== "string")
                    throw new Error("Invalid workspace identity");
                keys.add(key);
                const monitor = monitors.find(m => m.name === w.monitor);
                return {
                    key,
                    id: Number.isInteger(w.id) ? w.id : null,
                    name: w.name,
                    monitor: w.monitor,
                    persistent: w.ispersistent === true,
                    active: monitor ? monitor.activeKeys.includes(key) : false
                };
            }).sort((a, b) => {
                if (a.id !== null && b.id !== null)
                    return a.id - b.id;
                if (a.id !== null || b.id !== null)
                    return a.id !== null ? -1 : 1;
                return a.name.localeCompare(b.name);
            });
            _snapshot = {
                status: "ready",
                message: monitors.length + " outputs / " + workspaces.length + " workspaces / read only",
                monitors,
                workspaces
            };
            _fetching = false;
            retry.stop();
        } catch (error) {
            failed(epoch, "Invalid Hyprland snapshot; no cached state is shown");
        }
    }

    Component.onCompleted: {
        if (eventPath)
            events.connected = true;
        else
            clear("unavailable", "No Hyprland session environment");
    }

    Socket {
        id: events
        path: root.eventPath
        onConnectedChanged: {
            if (connected) {
                retry.stop();
                root._epoch += 1;
                root.clear("loading", "Reading Hyprland state");
                root.refresh();
            } else {
                root.disconnected();
            }
        }
        onError: if (!connected)
            root.disconnected()
        parser: SplitParser {
            onRead: line => {
                const separator = line.indexOf(">>");
                if (separator < 0)
                    return;
                const name = line.slice(0, separator);
                if (/^(workspace|focusedmon|monitoradded|monitorremoved|createworkspace|destroyworkspace|moveworkspace|renameworkspace|activespecial|configreloaded)/.test(name))
                    root.refresh();
            }
        }
    }

    Timer {
        id: retry
        interval: 1000
        onTriggered: {
            if (events.connected)
                root.refresh();
            else
                events.connected = true;
        }
    }

    Timer {
        id: debounce
        interval: 50
        onTriggered: if (events.connected)
            root._fetching = true
    }

    Loader {
        active: root._fetching
        sourceComponent: Component {
            Scope {
                id: request
                property int epoch: -1
                Component.onCompleted: epoch = root._epoch
                property var monitors: null
                property var workspaces: null
                property bool completed: false

                function receive(kind: string, text: string): void {
                    if (completed)
                        return;
                    try {
                        const parsed = JSON.parse(text);
                        if (kind === "monitors")
                            monitors = parsed;
                        else
                            workspaces = parsed;
                        if (monitors !== null && workspaces !== null) {
                            completed = true;
                            const e = epoch, m = monitors, w = workspaces;
                            Qt.callLater(() => root.publish(e, m, w));
                        }
                    } catch (error) {
                        reject();
                    }
                }

                function reject(): void {
                    if (completed)
                        return;
                    completed = true;
                    const e = epoch;
                    Qt.callLater(() => root.failed(e, "Hyprland snapshot request failed"));
                }

                // Fixed argv only. No workspace names, event data or user commands are executed.
                Process {
                    command: ["hyprctl", "-j", "monitors"]
                    running: true
                    stdout: StdioCollector {
                        id: monitorOutput
                    }
                    onExited: (code, status) => {
                        if (code === 0 && status === 0)
                            request.receive("monitors", monitorOutput.text);
                        else
                            request.reject();
                    }
                }
                Process {
                    command: ["hyprctl", "-j", "workspaces"]
                    running: true
                    stdout: StdioCollector {
                        id: workspaceOutput
                    }
                    onExited: (code, status) => {
                        if (code === 0 && status === 0)
                            request.receive("workspaces", workspaceOutput.text);
                        else
                            request.reject();
                    }
                }
                Timer {
                    interval: 1500
                    running: true
                    onTriggered: request.reject()
                }
            }
        }
    }
}
