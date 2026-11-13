import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property var network: ({
            available: false,
            kind: "unavailable",
            tooltip: "NetworkManager unavailable",
            signal: null
        })
    property var bluetooth: ({
            available: false,
            powered: false,
            connected: 0,
            tooltip: "Bluetooth unavailable"
        })
    property var previousCounters: ({})
    property real previousSample: 0
    property string networkRates: ""

    function bytesPerSecond(value: real): string {
        const units = ["B/s", "KiB/s", "MiB/s", "GiB/s"];
        let unit = 0;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            ++unit;
        }
        return (unit === 0 ? Math.round(value) : value.toFixed(1)) + " " + units[unit];
    }

    function clear(): void {
        network = {
            available: false,
            kind: "unavailable",
            tooltip: "NetworkManager unavailable",
            signal: null
        };
        bluetooth = {
            available: false,
            powered: false,
            connected: 0,
            tooltip: "Bluetooth unavailable"
        };
        previousCounters = {};
        previousSample = 0;
        networkRates = "";
    }

    function receive(data: var): void {
        if (!data || !data.network || !data.bluetooth)
            throw new Error("Invalid connectivity snapshot");
        const net = data.network;
        let rates = [];
        let nextCounters = {};
        const elapsed = net.sampledAt - previousSample;
        for (const counter of (net.counters || [])) {
            const old = previousCounters[counter.name];
            if (old && previousSample > 0 && elapsed > 0 && counter.rx >= old.rx && counter.tx >= old.tx) {
                rates.push(counter.name + ": ↓ " + bytesPerSecond((counter.rx - old.rx) / elapsed) + "  ↑ " + bytesPerSecond((counter.tx - old.tx) / elapsed));
            }
            nextCounters[counter.name] = {
                rx: counter.rx,
                tx: counter.tx
            };
        }
        previousCounters = nextCounters;
        previousSample = net.sampledAt || 0;
        networkRates = rates.join("\n");
        network = net;
        bluetooth = data.bluetooth;
    }

    Process {
        id: collector
        command: ["python3", Quickshell.shellDir + "/bar/connectivity-status.py"]
        stdout: StdioCollector {
            id: output
        }
        onExited: (code, status) => {
            if (code !== 0 || status !== 0) {
                root.clear();
                return;
            }
            try {
                root.receive(JSON.parse(output.text));
            } catch (error) {
                root.clear();
            }
        }
    }
    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!collector.running)
            collector.running = true
    }
    Timer {
        interval: 16000
        running: collector.running
        onTriggered: {
            root.clear();
            collector.running = false;
        }
    }
}
