import QtQuick
import QtQuick.Controls
import Quickshell.Wayland
import "../components" as Components

Components.ActionButton {
    id: root
    required property var themeModel
    required property var panelWindow
    property bool inhibited: false
    signal toggleRequested

    theme: root.themeModel
    enabled: panelWindow !== null && panelWindow.visible
    selected: inhibited && enabled
    text: selected ? "󰥔" : ""
    Accessible.name: selected ? "Idle inhibition enabled" : "Idle inhibition disabled"
    tooltipTitle: "Idle inhibition"
    tooltipText: selected ? "Idle inhibition enabled" : "Idle inhibition disabled"
    tooltipHint: selected ? "Click: allow idle" : "Click: prevent idle"
    onClicked: toggleRequested()

    IdleInhibitor {
        window: root.panelWindow
        enabled: root.inhibited && root.enabled && root.visible
    }
}
