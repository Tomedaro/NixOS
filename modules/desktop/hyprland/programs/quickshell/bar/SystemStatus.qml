import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property var sample: ({
            cpu: null,
            memory: null,
            brightness: null,
            battery: null,
            error: ""
        })
    readonly property var cpu: sample.cpu || null
    readonly property var memory: sample.memory || null
    readonly property var brightness: sample.brightness || null
    readonly property var battery: sample.battery || null
    property string error: ""
    property string gpuText: "GPU N/A"
    property string gpuTooltip: "GPU status unavailable"
    property bool gpuAvailable: false
    property string gpuError: ""
    property string brightnessError: ""
    property bool cpuAlternate: false
    property bool memoryAlternate: false
    property bool batteryAlternate: false
    property int brightnessPending: 0
    property string brightnessDevice: ""
    onBrightnessChanged: {
        const device = brightness && brightness.device ? brightness.device : "";
        if (device !== brightnessDevice) {
            brightnessPending = 0;
            brightnessDevice = device;
        }
    }

    function plainMarkup(value): string {
        const entities = {
            amp: "&",
            lt: "<",
            gt: ">",
            quot: "\"",
            apos: "'",
            nbsp: "\u00a0"
        };
        return String(value).replace(/<[^>]*>/g, "").replace(/&(#x[0-9a-f]+|#[0-9]+|amp|lt|gt|quot|apos|nbsp);/gi, (match, entity) => {
            if (entity[0] !== "#")
                return entities[entity.toLowerCase()] || match;
            const number = entity[1].toLowerCase() === "x" ? parseInt(entity.slice(2), 16) : parseInt(entity.slice(1), 10);
            return number > 0 && number <= 0x10ffff && !(number >= 0xd800 && number <= 0xdfff) ? String.fromCodePoint(number) : match;
        });
    }

    function refreshGpu(): void {
        if (!gpuQuery.running && !gpuToggle.running) {
            gpuQuery.attempted = true;
            gpuQuery.running = true;
        }
    }
    function toggleGpu(): void {
        if (!gpuToggle.running && !gpuQuery.running) {
            gpuToggle.attempted = true;
            gpuToggle.running = true;
        }
    }
    function adjustBrightness(direction: int): void {
        if (!brightness || !brightness.device || !direction)
            return;
        brightnessPending += direction > 0 ? 1 : -1;
        runBrightness();
    }
    function runBrightness(): void {
        if (brightnessCommand.running || !brightnessPending)
            return;
        if (!brightness || !brightness.device || brightness.device !== brightnessDevice) {
            brightnessPending = 0;
            return;
        }
        const direction = brightnessPending > 0 ? 1 : -1;
        brightnessPending -= direction;
        brightnessCommand.command = ["brightnessctl", "--device", brightnessDevice, "set", direction > 0 ? "2%+" : "2%-"];
        brightnessCommand.attempted = true;
        brightnessCommand.running = true;
    }

    Process {
        id: sampler
        command: ["instrument-system-status"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    const value = JSON.parse(line);
                    if (!value || typeof value !== "object" || Array.isArray(value))
                        throw new Error("expected status object");
                    root.sample = value;
                    root.error = value.error || "";
                } catch (e) {
                    root.sample = {
                        cpu: null,
                        memory: null,
                        brightness: null,
                        battery: null,
                        error: ""
                    };
                    root.error = "Invalid system status output: " + e;
                }
            }
        }
        stderr: StdioCollector {
            id: samplerErrors
        }
        onExited: (code, status) => {
            root.sample = {
                cpu: null,
                memory: null,
                brightness: null,
                battery: null,
                error: ""
            };
            root.error = "System status helper stopped" + (samplerErrors.text ? ": " + samplerErrors.text.trim() : " (exit " + code + ")");
            restartTimer.start();
        }
    }
    Timer {
        id: restartTimer
        interval: 5000
        onTriggered: sampler.running = true
    }
    Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: {
            if (!sampler.running && !restartTimer.running) {
                root.sample = {
                    cpu: null,
                    memory: null,
                    brightness: null,
                    battery: null,
                    error: ""
                };
                root.error = "System status helper unavailable";
                sampler.running = true;
            }
        }
    }
    Process {
        id: gpuQuery
        property bool attempted: false
        onRunningChanged: {
            if (!running && attempted) {
                attempted = false;
                root.gpuText = "GPU N/A";
                root.gpuError = "GPU status helper unavailable";
                root.gpuTooltip = root.gpuError;
                root.gpuAvailable = false;
            }
        }
        command: ["gpuinfo"]
        stdout: StdioCollector {
            id: gpuOutput
        }
        stderr: StdioCollector {
            id: gpuErrors
        }
        onExited: (code, status) => {
            attempted = false;
            if (code === 0 && status === 0) {
                try {
                    const value = JSON.parse(gpuOutput.text);
                    if (!value.text)
                        throw new Error("empty GPU status");
                    root.gpuText = root.plainMarkup(value.text);
                    root.gpuTooltip = root.plainMarkup(value.tooltip || value.text);
                    root.gpuAvailable = true;
                    root.gpuError = "";
                    return;
                } catch (e) {
                    root.gpuError = "Invalid GPU status: " + e;
                }
            } else {
                root.gpuError = "GPU status failed" + (gpuErrors.text ? ": " + gpuErrors.text.trim() : " (exit " + code + ")");
            }
            root.gpuText = "GPU N/A";
            root.gpuTooltip = root.gpuError;
            root.gpuAvailable = false;
        }
    }
    Process {
        id: gpuToggle
        property bool attempted: false
        onRunningChanged: {
            if (!running && attempted) {
                attempted = false;
                root.gpuError = "GPU toggle helper unavailable";
            }
        }
        command: ["gpuinfo", "--toggle"]
        stderr: StdioCollector {
            id: toggleErrors
        }
        onExited: (code, status) => {
            attempted = false;
            if (code !== 0 || status !== 0)
                root.gpuError = "GPU toggle failed" + (toggleErrors.text ? ": " + toggleErrors.text.trim() : " (exit " + code + ")");
            else
                root.refreshGpu();
        }
    }
    Process {
        id: brightnessCommand
        property bool attempted: false
        onRunningChanged: {
            if (!running && attempted) {
                attempted = false;
                root.brightnessPending = 0;
                root.brightnessError = "Brightness control unavailable";
            }
        }
        stderr: StdioCollector {
            id: brightnessErrors
        }
        onExited: (code, status) => {
            attempted = false;
            if (code !== 0 || status !== 0) {
                root.brightnessPending = 0;
                root.brightnessError = "Brightness adjustment failed" + (brightnessErrors.text ? ": " + brightnessErrors.text.trim() : " (exit " + code + ")");
            } else {
                root.brightnessError = "";
                root.runBrightness();
            }
        }
    }
    Timer {
        interval: 5000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.refreshGpu()
    }
}
