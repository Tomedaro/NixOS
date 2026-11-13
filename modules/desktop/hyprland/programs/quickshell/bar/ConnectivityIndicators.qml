import QtQuick
import QtQuick.Controls
import Quickshell
import "../components" as Components

Row {
    id: root
    required property var status
    required property var themeModel
    property bool networkAlternate: false
    spacing: 8

    Components.ActionButton {
        id: networkButton
        theme: root.themeModel
        anchors.verticalCenter: parent.verticalCenter
        selected: root.status.network.kind === "wifi" || root.status.network.kind === "ethernet"
        text: {
            const net = root.status.network;
            if (!net.available)
                return "󰤮 N/A";
            if (net.kind === "wifi")
                return root.networkAlternate ? "󰤨 " + (net.signal === null || net.signal === undefined ? "N/A" : net.signal + "%") : "󰤨 Wi-Fi";
            if (net.kind === "ethernet")
                return "󱘖 Wired";
            return "󰤮 Off";
        }
        Accessible.name: "Network, " + text
        Accessible.description: "Left click toggles signal display; right click opens connection editor"
        tooltipTitle: "Network"
        tooltipText: root.status.network.tooltip + (root.status.networkRates ? "\n" + root.status.networkRates : "")
        tooltipHint: "Left: signal display · Right: connection editor"
        onClicked: root.networkAlternate = !root.networkAlternate
        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: Quickshell.execDetached(["systemd-run", "--user", "--scope", "--collect", "--slice=app.slice", "--", "nm-connection-editor"])
        }
    }

    Components.ActionButton {
        id: bluetoothButton
        theme: root.themeModel
        anchors.verticalCenter: parent.verticalCenter
        selected: root.status.bluetooth.available && root.status.bluetooth.powered && root.status.bluetooth.connected > 0
        text: !root.status.bluetooth.available ? " N/A" : !root.status.bluetooth.powered ? " Off" : root.status.bluetooth.connected > 0 ? " " + root.status.bluetooth.connected : ""
        Accessible.name: "Bluetooth, " + root.status.bluetooth.tooltip
        Accessible.description: "Click opens Bluetooth manager"
        tooltipTitle: "Bluetooth"
        tooltipText: root.status.bluetooth.tooltip
        tooltipHint: "Click: Bluetooth manager"
        onClicked: Quickshell.execDetached(["systemd-run", "--user", "--scope", "--collect", "--slice=app.slice", "--", "blueman-manager"])
    }
}
