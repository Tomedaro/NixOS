import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import "../components" as Components

Components.ActionButton {
    id: root
    required property var themeModel
    required property var status
    readonly property var panelWindow: root.QsWindow.window
    readonly property bool healthy: status.snapshot.status === "ready" && !status.actionError
    readonly property string selectedLabel: {
        const profile = status.snapshot.profiles.find(item => item.id === status.snapshot.activeProfile);
        return profile ? profile.label : status.snapshot.label;
    }
    property bool showDevices: false
    property int wheelRemainder: 0
    property int wheelSteps: 0

    function flushWheel(): void {
        if (!healthy) {
            wheelSteps = 0;
            wheelRemainder = 0;
            return;
        }
        if (status.busy || !wheelSteps)
            return;
        const profiles = status.snapshot.profiles;
        const index = profiles.findIndex(profile => profile.id === status.snapshot.activeProfile);
        const steps = wheelSteps;
        wheelSteps = 0;
        if (index >= 0) {
            const target = ((index + steps) % profiles.length + profiles.length) % profiles.length;
            status.select(["select", profiles[target].id]);
        }
    }

    Connections {
        target: root.status
        function onBusyChanged() {
            if (!root.status.busy)
                Qt.callLater(() => root.flushWheel());
        }
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            event.accepted = event.angleDelta.y !== 0;
            if (!event.accepted)
                return;
            root.wheelRemainder += event.angleDelta.y;
            const steps = Math.trunc(root.wheelRemainder / 120);
            root.wheelRemainder -= steps * 120;
            root.wheelSteps -= steps;
            root.flushWheel();
        }
    }

    theme: themeModel
    width: 64
    text: healthy ? status.snapshot.label : "KB !"
    Accessible.name: healthy ? "Keyboard, " + selectedLabel : "Keyboard warning"
    Accessible.description: "Click to choose a keyboard layout; scroll down for next, up for previous"
    tooltipTitle: chooser.visible ? "" : "Keyboard"
    tooltipText: chooser.visible ? "" : healthy ? selectedLabel : (status.actionError || status.snapshot.message)
    tooltipHint: chooser.visible ? "" : "Click: choose · Scroll: change layout"
    contentItem: Components.Label {
        theme: root.themeModel
        text: root.text
        color: root.healthy ? root.themeModel.textPrimary : root.themeModel.warning
        horizontalAlignment: Text.AlignHCenter
    }
    onClicked: chooser.visible = !chooser.visible
    onVisibleChanged: if (!visible)
        chooser.visible = false
    onPanelWindowChanged: if (!panelWindow)
        chooser.visible = false

    Connections {
        target: root.panelWindow
        function onVisibleChanged() {
            if (!root.panelWindow || !root.panelWindow.visible)
                chooser.visible = false;
        }
    }
    PopupWindow {
        id: chooser
        color: "transparent"
        grabFocus: true
        implicitWidth: Math.max(1, Math.min(320, root.panelWindow && root.panelWindow.screen ? root.panelWindow.screen.width - 24 : 320))
        implicitHeight: Math.max(1, Math.min(content.implicitHeight + 24, root.panelWindow && root.panelWindow.screen ? root.panelWindow.screen.height - root.panelWindow.height - 6 : 800))
        onVisibleChanged: if (visible)
            Qt.callLater(() => {
                const first = profiles.itemAt(0);
                if (first && first.enabled)
                    first.forceActiveFocus();
                else
                    chooserSurface.forceActiveFocus();
            })
        anchor {
            window: root.panelWindow
            gravity: Edges.Bottom | Edges.Right
            onAnchoring: {
                const pos = root.QsWindow.contentItem.mapFromItem(root, root.width / 2 - chooser.width / 2, 0);
                anchor.rect.x = Math.max(0, Math.min(pos.x, root.panelWindow.width - chooser.width));
                anchor.rect.y = root.panelWindow.height + 6;
            }
        }
        Rectangle {
            id: chooserSurface
            anchors.fill: parent
            color: root.themeModel.tooltipSurface
            border.color: root.themeModel.border
            radius: root.themeModel.popupRadius
            focus: true
            Keys.onEscapePressed: chooser.visible = false
            Flickable {
                anchors.fill: parent
                anchors.margins: 12
                contentWidth: width
                contentHeight: content.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick
                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }
                Column {
                    id: content
                    width: parent.width
                    spacing: 6
                    Text {
                        width: parent.width
                        text: "Keyboard"
                        color: root.themeModel.textPrimary
                        font.family: root.themeModel.fontFamily
                        font.pixelSize: 15
                        font.bold: true
                    }
                    Text {
                        width: parent.width
                        visible: !root.healthy
                        text: root.status.actionError || root.status.snapshot.message
                        color: root.themeModel.warning
                        font.family: root.themeModel.fontFamily
                        wrapMode: Text.Wrap
                    }
                    Repeater {
                        id: profiles
                        model: root.status.snapshot.profiles
                        Components.ActionButton {
                            required property var modelData
                            width: content.width
                            theme: root.themeModel
                            text: modelData.label
                            selected: root.status.snapshot.activeProfile === modelData.id
                            enabled: !root.status.busy
                            Accessible.name: modelData.label + (selected ? ", selected" : "")
                            onClicked: {
                                root.status.select(["select", modelData.id]);
                                chooser.visible = false;
                            }
                        }
                    }
                    Components.ActionButton {
                        width: parent.width
                        theme: root.themeModel
                        visible: root.status.snapshot.devices.length > 0
                        text: root.showDevices ? "Hide device details" : "Show device details"
                        Accessible.name: text
                        onClicked: root.showDevices = !root.showDevices
                    }
                    Repeater {
                        model: root.showDevices || !root.healthy ? root.status.snapshot.devices : []
                        Text {
                            required property var modelData
                            width: content.width
                            text: modelData.name + ": " + (modelData.active_keymap || "unknown") + " (slot " + modelData.active_layout_index + ", expected " + modelData.expectedIndex + ")" + (modelData.inSync ? "" : " — out of sync")
                            color: modelData.inSync ? root.themeModel.textPrimary : root.themeModel.warning
                            font.family: root.themeModel.fontFamily
                            wrapMode: Text.WrapAnywhere
                            Accessible.role: Accessible.StaticText
                            Accessible.name: text
                        }
                    }
                }
            }
        }
    }
}
