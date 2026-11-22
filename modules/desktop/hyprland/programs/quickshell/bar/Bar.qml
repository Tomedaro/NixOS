import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import ".." as Shared
import "../components" as Components

ShellRoot {
    id: root
    property bool panelsVisible: true
    property bool idleInhibited: false
    onPanelsVisibleChanged: if (!panelsVisible)
        idleInhibited = false
    property string actionError: ""
    readonly property var themeModel: theme
    readonly property bool clock24: Quickshell.env("INSTRUMENT_CLOCK_24H") !== "0"
    property var notificationState: ({
            text: "",
            alt: "unavailable",
            tooltip: "Notification state unavailable"
        })

    Shared.Theme {
        id: theme
        compact: true
    }
    Shared.HyprlandState {
        id: hyprland
    }
    SystemClock {
        id: systemClock
        precision: SystemClock.Minutes
    }
    AudioStatus {
        id: audio
    }
    SystemStatus {
        id: systemStatus
    }
    ConnectivityStatus {
        id: connectivity
    }
    KeyboardStatus {
        id: keyboard
    }
    MediaStatus {
        id: media
        cavaConfigPath: Quickshell.shellDir + "/bar/cava.conf"
    }
    PrivacyStatus {
        id: privacy
        helperPath: Quickshell.shellDir + "/bar/privacy-status.py"
    }

    // Lua strings are passed as a single argv element, never through a shell.
    // Decimal escapes are always three digits so following digits cannot extend them.
    function luaString(value: string): string {
        let result = '"';
        for (let i = 0; i < value.length; ++i) {
            const c = value.charCodeAt(i);
            if (c === 34 || c === 92)
                result += "\\" + value[i];
            else if (c < 32 || c === 127)
                result += "\\" + ("00" + c).slice(-3);
            else
                result += value[i];
        }
        return result + '"';
    }

    function focusWorkspace(name: string): void {
        if (workspaceCommand.running || !name)
            return;
        const special = name.startsWith("special:");
        const selector = /^(\d+|special:.*)$/.test(name) ? name : "name:" + name;
        actionError = "";
        workspaceCommand.command = ["hyprctl", "dispatch", special ? "hl.dsp.workspace.toggle_special(" + luaString(name.slice(8)) + ")" : "hl.dsp.focus({ workspace = " + luaString(selector) + " })"];
        workspaceCommand.running = true;
    }

    function scrollWorkspace(direction: int): void {
        if (workspaceCommand.running)
            return;
        root.actionError = "";
        workspaceCommand.command = ["hyprctl", "dispatch", direction < 0 ? 'hl.dsp.focus({ workspace = "e-1" })' : 'hl.dsp.focus({ workspace = "e+1" })'];
        workspaceCommand.running = true;
    }

    Process {
        id: workspaceCommand
        onExited: (code, status) => {
            if ((code !== 0 || status !== 0) && !root.actionError)
                root.actionError = "Workspace action failed";
        }
    }
    Timer {
        interval: 1500
        running: workspaceCommand.running
        onTriggered: {
            root.actionError = "Workspace action timed out";
            workspaceCommand.running = false;
        }
    }
    function clearNotificationState(): void {
        notificationState = {
            text: "",
            alt: "unavailable",
            tooltip: "Notification state unavailable"
        };
    }
    function controlNotifications(dnd: bool): void {
        if (notificationsCommand.running)
            return;
        root.actionError = "";
        notificationsCommand.command = ["swaync-client", dnd ? "-d" : "-t"];
        notificationsCommand.running = true;
    }
    Process {
        id: notificationSubscription
        command: ["swaync-client", "-swb"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    const state = JSON.parse(line);
                    if (!state || typeof state.alt !== "string")
                        throw new Error("Invalid notification state");
                    root.notificationState = state;
                } catch (error) {
                    root.clearNotificationState();
                }
            }
        }
        onExited: {
            root.clearNotificationState();
            notificationRetry.start();
        }
    }
    Timer {
        id: notificationRetry
        interval: 5000
        onTriggered: notificationSubscription.running = true
    }
    Process {
        id: notificationsCommand
        command: ["swaync-client", "-t"]
        onExited: (code, status) => {
            if ((code !== 0 || status !== 0) && !root.actionError)
                root.actionError = "Notification control center unavailable";
        }
    }
    Timer {
        interval: 1500
        running: notificationsCommand.running
        onTriggered: {
            root.actionError = "Notification action timed out";
            notificationsCommand.running = false;
        }
    }
    IpcHandler {
        target: "bar"
        function toggle(): void {
            root.panelsVisible = !root.panelsVisible;
        }
    }

    component Label: Components.Label {
        theme: root.themeModel
    }

    component BarButton: Components.ActionButton {
        theme: root.themeModel
    }

    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: panel
            required property var modelData
            screen: modelData
            visible: root.panelsVisible
            anchors {
                top: true
                left: true
                right: true
            }
            implicitHeight: theme.barHeight
            exclusiveZone: implicitHeight
            WlrLayershell.namespace: "instrument-bar"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            color: "transparent"

            readonly property bool outputKnown: hyprland.snapshot.status === "ready" && hyprland.snapshot.monitors.some(m => m.name === panel.modelData.name)
            readonly property var localWorkspaces: outputKnown ? hyprland.snapshot.workspaces.filter(w => w.monitor === panel.modelData.name) : []

            Rectangle {
                anchors {
                    fill: parent
                    margins: 4
                    leftMargin: 8
                    rightMargin: 8
                }
                color: theme.canvas
                radius: theme.cornerRadius
                border.width: theme.lineWidth
                border.color: theme.border
            }

            // Independent bounded regions keep long workspace names and tray lists out of the clock.
            Flickable {
                id: workspaces
                anchors {
                    left: parent.left
                    leftMargin: 16
                    verticalCenter: parent.verticalCenter
                }
                width: Math.max(0, Math.min(contentWidth, parent.width * 0.25, statusViewport.x - clockLabel.implicitWidth - mediaControl.implicitWidth - idleControl.implicitWidth - arrangeControl.implicitWidth - 48))
                height: theme.controlHeight + 4
                contentWidth: workspaceRow.implicitWidth
                contentHeight: height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.HorizontalFlick
                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => {
                        if (event.angleDelta.y)
                            root.scrollWorkspace(event.angleDelta.y > 0 ? -1 : 1);
                        event.accepted = true;
                    }
                }
                Row {
                    id: workspaceRow
                    height: parent.height
                    spacing: 4
                    Label {
                        id: actionErrorLabel
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.actionError !== ""
                        text: "ACTION FAILED"
                        color: theme.warning
                        Accessible.name: root.actionError
                        HoverHandler {
                            id: errorHover
                        }
                        Components.HoverTip {
                            theme: root.themeModel
                            target: actionErrorLabel
                            hovered: errorHover.hovered
                            title: "Action unavailable"
                            text: root.actionError
                        }
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !panel.outputKnown
                        text: hyprland.snapshot.status === "loading" ? "HYPR …" : "HYPR UNAVAILABLE"
                        color: theme.textMuted
                        Accessible.name: text
                    }
                    Repeater {
                        model: panel.localWorkspaces
                        BarButton {
                            required property var modelData
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(120, implicitWidth)
                            onActiveFocusChanged: if (activeFocus) {
                                if (x < workspaces.contentX)
                                    workspaces.contentX = x;
                                else if (x + width > workspaces.contentX + workspaces.width)
                                    workspaces.contentX = Math.min(x + width - workspaces.width, Math.max(0, workspaces.contentWidth - workspaces.width));
                            }
                            text: modelData.name
                            selected: modelData.active
                            Accessible.name: "Workspace " + modelData.name + (modelData.active ? ", active" : "")
                            tooltipTitle: "Workspace " + modelData.name
                            tooltipText: (modelData.active ? "Active on " : "Display: ") + modelData.monitor
                            tooltipHint: modelData.name.startsWith("special:") ? "Click: show or hide" : "Click: switch · Scroll: previous / next"
                            onClicked: root.focusWorkspace(modelData.name)
                            Keys.onEscapePressed: focus = false
                        }
                    }
                }
            }
            BarButton {
                id: arrangeControl
                anchors.left: workspaces.right
                anchors.leftMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                text: "Arrange"
                focusPolicy: Qt.NoFocus
                Accessible.name: "Arrange focused window"
                tooltipTitle: "Window arrangements"
                tooltipText: "Halves, quarters, thirds, centering and return to tiling"
                tooltipHint: "Super+R: arrangement menu"
                onClicked: Quickshell.execDetached(["instrument-arrange"])
            }
            MediaIndicators {
                id: mediaControl
                anchors.left: arrangeControl.right
                anchors.leftMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                status: media
                themeModel: root.themeModel
            }
            IdleControl {
                id: idleControl
                anchors.left: mediaControl.right
                anchors.leftMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                themeModel: root.themeModel
                panelWindow: panel
                inhibited: root.idleInhibited
                onToggleRequested: root.idleInhibited = !root.idleInhibited
            }

            ClockControl {
                id: clockLabel
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(idleControl.x + idleControl.width + 8, Math.min((parent.width - width) / 2, statusViewport.x - width - 8))
                width: Math.max(0, Math.min(implicitWidth, statusViewport.x - idleControl.x - idleControl.width - 16))
                themeModel: root.themeModel
                clock: systemClock
                clock24: root.clock24
            }
            Flickable {
                id: statusViewport
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(statusRow.implicitWidth, parent.width * 0.68)
                height: theme.controlHeight + 4
                contentWidth: statusRow.implicitWidth
                contentHeight: height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.HorizontalFlick
                Row {
                    id: statusRow
                    height: theme.controlHeight + 4
                    spacing: 6
                    SystemIndicators {
                        anchors.verticalCenter: parent.verticalCenter
                        height: theme.controlHeight + 4
                        status: systemStatus
                        themeModel: root.themeModel
                    }
                    BarButton {
                        id: audioButton
                        anchors.verticalCenter: parent.verticalCenter
                        text: !audio.outputReady ? "VOL N/A" : audio.outputMuted ? "VOL MUTED" : "VOL " + Math.round(audio.outputVolume * 100) + "%"
                        Accessible.name: "Speaker, " + text
                        Accessible.description: "Left click opens output mixer; middle click toggles mute; scroll changes volume"
                        tooltipTitle: "Speaker"
                        tooltipText: audio.outputReady ? (audio.output.description || audio.output.name) + " · " + Math.round(audio.outputVolume * 100) + "%" + (audio.outputMuted ? " · muted" : "") : "Output unavailable"
                        tooltipHint: "Left: mixer · Middle: mute · Scroll: volume"
                        function openMixer(tab: int): void {
                            Quickshell.execDetached(["systemd-run", "--user", "--scope", "--collect", "--slice=app.slice", "--", "pavucontrol", "-t", String(tab)]);
                        }
                        onClicked: openMixer(3)
                        TapHandler {
                            acceptedButtons: Qt.MiddleButton
                            onTapped: audio.toggleMute(true)
                        }
                        WheelHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            onWheel: event => {
                                if (event.angleDelta.y)
                                    audio.adjustVolume(true, 0.04 * event.angleDelta.y / 120);
                                event.accepted = true;
                            }
                        }
                    }
                    BarButton {
                        id: microphoneButton
                        anchors.verticalCenter: parent.verticalCenter
                        text: !audio.inputReady ? "MIC N/A" : "MIC " + Math.round(audio.inputVolume * 100) + "%" + (audio.inputMuted ? " MUTED" : "")
                        Accessible.name: "Microphone, " + text
                        Accessible.description: "Left click toggles mute; right click opens input mixer; scroll changes volume"
                        tooltipTitle: "Microphone"
                        tooltipText: audio.inputReady ? (audio.input.description || audio.input.name) + " · " + Math.round(audio.inputVolume * 100) + "%" + (audio.inputMuted ? " · muted" : "") : "Microphone unavailable"
                        tooltipHint: "Left: mute · Right: mixer · Scroll: volume"
                        onClicked: audio.toggleMute(false)
                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            onTapped: audioButton.openMixer(4)
                        }
                        WheelHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            onWheel: event => {
                                if (event.angleDelta.y)
                                    audio.adjustVolume(false, 0.02 * event.angleDelta.y / 120);
                                event.accepted = true;
                            }
                        }
                    }
                    PrivacyIndicators {
                        anchors.verticalCenter: parent.verticalCenter
                        status: privacy
                        themeModel: root.themeModel
                    }
                    ConnectivityIndicators {
                        anchors.verticalCenter: parent.verticalCenter
                        height: theme.controlHeight + 4
                        status: connectivity
                        themeModel: root.themeModel
                    }
                    KeyboardControl {
                        anchors.verticalCenter: parent.verticalCenter
                        status: keyboard
                        themeModel: root.themeModel
                    }
                    Flickable {
                        id: tray
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(trayRow.implicitWidth, panel.width >= 800 ? theme.controlHeight * 3 + 8 : theme.controlHeight)
                        visible: width > 0
                        height: theme.controlHeight
                        contentWidth: trayRow.implicitWidth
                        contentHeight: height
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        flickableDirection: Flickable.HorizontalFlick
                        WheelHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            onWheel: event => {
                                tray.contentX = Math.max(0, Math.min(tray.contentWidth - tray.width, tray.contentX - (event.angleDelta.x || event.angleDelta.y)));
                                event.accepted = true;
                            }
                        }
                        Row {
                            id: trayRow
                            height: parent.height
                            spacing: 4
                            Repeater {
                                model: SystemTray.items
                                BarButton {
                                    id: trayButton
                                    required property var modelData
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: theme.controlHeight
                                    text: ""
                                    Accessible.name: modelData.title || modelData.id || "Tray item"
                                    tooltipTitle: modelData.tooltipTitle || modelData.title || modelData.id
                                    tooltipText: modelData.tooltipDescription
                                    tooltipHint: modelData.hasMenu ? "Right click: menu" : ""
                                    Image {
                                        anchors.centerIn: parent
                                        width: 20
                                        height: 20
                                        source: trayButton.modelData.icon
                                        fillMode: Image.PreserveAspectFit
                                    }
                                    onClicked: {
                                        if (modelData.onlyMenu && modelData.hasMenu) {
                                            const point = trayButton.mapToItem(null, 0, trayButton.height);
                                            modelData.display(panel, point.x, point.y);
                                        } else
                                            modelData.activate();
                                    }
                                    TapHandler {
                                        acceptedButtons: Qt.RightButton
                                        onTapped: if (trayButton.modelData.hasMenu) {
                                            const point = trayButton.mapToItem(null, 0, trayButton.height);
                                            trayButton.modelData.display(panel, point.x, point.y);
                                        }
                                    }
                                    TapHandler {
                                        acceptedButtons: Qt.MiddleButton
                                        onTapped: trayButton.modelData.secondaryActivate()
                                    }
                                    WheelHandler {
                                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                        onWheel: event => {
                                            if (event.angleDelta.y)
                                                trayButton.modelData.scroll(event.angleDelta.y, false);
                                            if (event.angleDelta.x)
                                                trayButton.modelData.scroll(event.angleDelta.x, true);
                                            event.accepted = true;
                                        }
                                    }
                                    Keys.onMenuPressed: if (modelData.hasMenu) {
                                        const point = trayButton.mapToItem(null, 0, trayButton.height);
                                        modelData.display(panel, point.x, point.y);
                                    }
                                    onActiveFocusChanged: if (activeFocus) {
                                        if (x < tray.contentX)
                                            tray.contentX = x;
                                        else if (x + width > tray.contentX + tray.width)
                                            tray.contentX = Math.min(x + width - tray.width, Math.max(0, tray.contentWidth - tray.width));
                                    }
                                    Keys.onEscapePressed: focus = false
                                }
                            }
                        }
                    }
                    BarButton {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.notificationState.alt === "unavailable" ? " N/A" : (root.notificationState.alt.startsWith("dnd") ? "" : "") + (root.notificationState.text && root.notificationState.text !== "0" ? " " + root.notificationState.text : "")
                        selected: root.notificationState.alt.startsWith("dnd")
                        Accessible.name: "Notifications, " + (root.notificationState.tooltip || "status unavailable") + (selected ? ", do not disturb" : "")
                        Accessible.description: "Left click: control center. Right click: do not disturb."
                        tooltipTitle: "Notifications"
                        tooltipText: root.notificationState.tooltip || "Notification state unavailable"
                        tooltipHint: "Left: control center · Right: do not disturb"
                        onClicked: root.controlNotifications(false)
                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            onTapped: root.controlNotifications(true)
                        }
                        Keys.onEscapePressed: focus = false
                    }
                }
            }
        }
    }
}
