import QtQuick
import QtQuick.Controls.Basic
import "../components" as Components

Row {
    id: root
    required property var status
    required property var themeModel
    spacing: 4

    function details(message: string): string {
        return message + (root.status.error ? "\n" + root.status.error : "");
    }
    function cpuGlyphs(cores): string {
        const glyphs = ["▁", "▂", "▃", "▄", "▅", "▆", "▇", "█"];
        let result = "";
        for (let i = 0; i < 4; ++i) {
            const value = cores && i < cores.length ? cores[i] : null;
            result += value === null ? "·" : glyphs[Math.min(7, Math.floor(value * 8 / 101))];
        }
        return result;
    }
    function duration(seconds): string {
        if (seconds === null || seconds === undefined)
            return "time unavailable";
        const minutes = Math.round(seconds / 60);
        return Math.floor(minutes / 60) + ":" + String(minutes % 60).padStart(2, "0");
    }
    function batteryIcon(battery): string {
        if (battery.state === "Charging")
            return "";
        if (battery.state === "Plugged in")
            return "";
        const icons = ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"];
        return icons[Math.max(0, Math.min(10, Math.round(battery.capacity / 10)))];
    }

    Components.ActionButton {
        theme: root.themeModel
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: Math.max(theme.controlHeight, Math.min(160, implicitContentWidth + leftPadding + rightPadding))
        text: root.status.gpuText
        Accessible.name: "GPU: " + text
        Accessible.description: "Click to select GPU"
        tooltipTitle: "GPU"
        tooltipText: root.status.gpuTooltip + (root.status.gpuError && root.status.gpuAvailable ? "\n" + root.status.gpuError : "")
        tooltipHint: "Click: select GPU"
        onClicked: root.status.toggleGpu()
    }
    Components.ActionButton {
        theme: root.themeModel
        anchors.verticalCenter: parent.verticalCenter
        text: !root.status.cpu || root.status.cpu.usage === null ? "󰍛 N/A" : root.status.cpuAlternate ? root.cpuGlyphs(root.status.cpu.cores) : "󰍛 " + root.status.cpu.usage + "%"
        Accessible.name: "CPU: " + text
        Accessible.description: "Click to toggle per-core display"
        tooltipTitle: "CPU"
        tooltipText: root.details(root.status.cpu && root.status.cpu.usage !== null ? "CPU usage: " + root.status.cpu.usage + "%" : "CPU usage unavailable or sampling")
        tooltipHint: root.status.cpu && root.status.cpu.usage !== null ? "Click: toggle first four cores" : ""
        onClicked: root.status.cpuAlternate = !root.status.cpuAlternate
    }
    Components.ActionButton {
        theme: root.themeModel
        anchors.verticalCenter: parent.verticalCenter
        text: !root.status.memory ? "󰾆 N/A" : root.status.memoryAlternate ? "󰾅 " + root.status.memory.used.toFixed(1) + "/" + root.status.memory.total.toFixed(1) + "GB" : "󰾆 " + root.status.memory.percent + "%"
        Accessible.name: "Memory: " + text
        Accessible.description: "Click to toggle used and total memory"
        tooltipTitle: "Memory"
        tooltipText: root.details(root.status.memory ? "Memory: " + root.status.memory.used.toFixed(1) + " / " + root.status.memory.total.toFixed(1) + " GiB" : "Memory unavailable")
        tooltipHint: root.status.memory ? "Click: toggle display" : ""
        onClicked: root.status.memoryAlternate = !root.status.memoryAlternate
    }
    Components.ActionButton {
        theme: root.themeModel
        anchors.verticalCenter: parent.verticalCenter
        text: root.status.brightness ? "☼ " + root.status.brightness.percent + "%" : "☼ N/A"
        Accessible.name: "Brightness: " + text
        Accessible.description: "Scroll to adjust brightness by two percent"
        tooltipTitle: "Brightness"
        tooltipText: root.details((root.status.brightness ? "Backlight " + root.status.brightness.device + ": " + root.status.brightness.percent + "%" : "Backlight unavailable") + (root.status.brightnessError ? "\n" + root.status.brightnessError : ""))
        tooltipHint: root.status.brightness ? "Scroll: adjust by 2%" : ""
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                if (event.angleDelta.y)
                    root.status.adjustBrightness(event.angleDelta.y > 0 ? 1 : -1);
                event.accepted = true;
            }
        }
    }
    Components.ActionButton {
        id: batteryButton
        theme: root.themeModel
        anchors.verticalCenter: parent.verticalCenter
        readonly property var battery: root.status.battery
        readonly property string level: !battery || battery.capacity === null ? "" : battery.capacity <= 20 ? "Critical" : battery.capacity <= 30 ? "Warning" : ""
        text: !battery || battery.capacity === null ? "󰁹 N/A" : root.status.batteryAlternate ? root.duration(battery.seconds) + " " + root.batteryIcon(battery) : root.batteryIcon(battery) + " " + battery.capacity + "%"
        selected: !!level
        Accessible.name: "Battery: " + text + (level ? ", " + level : "")
        Accessible.description: "Click to toggle remaining time"
        tooltipTitle: "Battery"
        tooltipText: root.details(battery ? battery.devices + ": " + (battery.capacity === null ? "capacity unavailable" : battery.capacity + "%") + " · " + battery.state + (level ? " · " + level : "") + "\n" + (battery.state === "Charging" ? "Time to full: " : battery.state === "Discharging" ? "Remaining time: " : "Time: ") + root.duration(battery.seconds) : "Battery unavailable")
        tooltipHint: battery ? "Click: toggle time" : ""
        onClicked: root.status.batteryAlternate = !root.status.batteryAlternate
    }
}
