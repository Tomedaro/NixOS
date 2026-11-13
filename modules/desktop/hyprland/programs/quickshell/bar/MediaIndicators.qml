import QtQuick
import QtQuick.Controls.Basic
import "../components" as Components

Components.ActionButton {
    id: root
    required property var status
    required property var themeModel
    theme: root.themeModel
    text: status.bars
    Accessible.name: "Media visualizer"
    Accessible.description: status.mediaDescription + "\nLeft click: play or pause"
    tooltipTitle: "Media"
    tooltipText: status.mediaDescription + (status.available ? "" : "\nAudio visualizer unavailable")
    tooltipHint: "Left click: play or pause"
    onClicked: status.togglePlaying()
}
