import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Hyprland
import "../components" as Components

Components.ActionButton {
    id: root
    required property var themeModel
    required property var clock
    property bool clock24: true
    property bool compact: false
    property bool alternate: false
    property bool yearMode: false
    property int offset: 0
    readonly property var panelWindow: root.QsWindow.window
    readonly property var localeModel: Qt.locale()
    readonly property date displayedDate: {
        const now = root.clock.date;
        return root.yearMode ? new Date(now.getFullYear() + root.offset, 0, 1) : new Date(now.getFullYear(), now.getMonth() + root.offset, 1);
    }

    theme: root.themeModel
    text: Qt.formatDateTime(clock.date, (compact ? "" : "ddd dd MMM ") + ((clock24 !== alternate) ? "HH:mm" : "hh:mm AP"))
    Accessible.name: "Clock: " + Qt.formatDateTime(clock.date, "dddd dd MMMM yyyy " + ((clock24 !== alternate) ? "HH:mm" : "hh:mm AP")) + ". Click to change time format; right click for calendar mode; scroll to change date."
    onClicked: alternate = !alternate
    onVisibleChanged: if (!visible)
        calendar.visible = false
    onPanelWindowChanged: if (!panelWindow)
        calendar.visible = false
    onHoveredChanged: {
        if (hovered && !calendar.visible)
            hoverOpen.restart();
        else if (!hovered) {
            hoverOpen.stop();
            hoverClose.restart();
        }
    }

    function toggleMode(): void {
        yearMode = !yearMode;
        offset = 0;
        hoverOpen.stop();
        calendar.visible = false;
        calendar.grabFocus = true;
        calendar.visible = true;
    }
    function shift(delta: int): void {
        offset += delta;
    }

    TapHandler {
        acceptedButtons: Qt.RightButton | Qt.BackButton | Qt.ForwardButton
        onTapped: (point, button) => {
            if (button === Qt.RightButton)
                root.toggleMode();
        // Waybar has no configured timezones, so back/forward do not change one.
        }
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if (event.angleDelta.y !== 0) {
                root.shift(event.angleDelta.y > 0 ? 1 : -1);
                event.accepted = true;
            }
        }
    }
    Timer {
        id: hoverOpen
        interval: 350
        onTriggered: {
            if (!calendar.visible && root.hovered && root.visible && root.panelWindow && root.panelWindow.visible) {
                calendar.grabFocus = false;
                calendar.visible = true;
            }
        }
    }
    Timer {
        id: hoverClose
        interval: 250
        onTriggered: if (!root.hovered && !popupHover.hovered && !calendar.grabFocus)
            calendar.visible = false
    }
    Connections {
        target: root.panelWindow
        function onVisibleChanged() {
            if (!root.panelWindow || !root.panelWindow.visible)
                calendar.visible = false;
        }
    }

    HyprlandFocusGrab {
        windows: [calendar]
        active: calendar.visible && calendar.grabFocus
        onCleared: calendar.visible = false
    }

    PopupWindow {
        id: calendar
        color: "transparent"
        implicitWidth: Math.max(1, Math.min(root.yearMode ? 720 : 300, root.panelWindow && root.panelWindow.screen ? root.panelWindow.screen.width - 24 : 720))
        implicitHeight: Math.max(1, Math.min(calendarContent.implicitHeight + 24, root.panelWindow && root.panelWindow.screen ? root.panelWindow.screen.height - root.panelWindow.height - 6 : 800))
        anchor {
            window: root.panelWindow
            gravity: Edges.Bottom | Edges.Right
            onAnchoring: {
                const pos = root.QsWindow.contentItem.mapFromItem(root, root.width / 2 - calendar.width / 2, 0);
                anchor.rect.x = Math.max(12, Math.min(pos.x, root.panelWindow.width - calendar.width - 12));
                anchor.rect.y = root.panelWindow.height + 6;
            }
        }
        Rectangle {
            anchors.fill: parent
            color: root.themeModel.tooltipSurface
            border.color: root.themeModel.border
            radius: root.themeModel.popupRadius
            focus: true
            Keys.onEscapePressed: calendar.visible = false
            HoverHandler {
                id: popupHover
                onHoveredChanged: if (!hovered)
                    hoverClose.restart()
            }
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: root.toggleMode()
            }
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    if (event.angleDelta.y !== 0) {
                        root.shift(event.angleDelta.y > 0 ? 1 : -1);
                        event.accepted = true;
                    }
                }
            }
            Flickable {
                anchors.fill: parent
                anchors.margins: 12
                contentWidth: width
                contentHeight: calendarContent.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick
                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                    width: 6
                    contentItem: Rectangle {
                        implicitWidth: 6
                        radius: 3
                        color: root.themeModel.border
                    }
                }
                Column {
                    id: calendarContent
                    width: Math.max(0, parent.width - 10)
                    spacing: 10
                    Text {
                        width: parent.width
                        height: 28
                        text: root.yearMode ? String(root.displayedDate.getFullYear()) : Qt.formatDate(root.displayedDate, "MMMM yyyy")
                        color: root.themeModel.textPrimary
                        font.family: root.themeModel.fontFamily
                        font.pixelSize: 15
                        font.bold: true
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    Grid {
                        id: months
                        readonly property int monthColumns: root.yearMode ? Math.max(1, Math.min(3, Math.floor((width + columnSpacing) / 210))) : 1
                        width: parent.width
                        columns: monthColumns
                        columnSpacing: 12
                        rowSpacing: 16
                        Repeater {
                            model: root.yearMode ? 12 : 1
                            delegate: Column {
                                id: month
                                required property int index
                                readonly property date date: root.yearMode ? new Date(root.displayedDate.getFullYear(), index, 1) : root.displayedDate
                                readonly property int firstDay: (date.getDay() - root.localeModel.firstDayOfWeek + 7) % 7
                                readonly property int dayCount: new Date(date.getFullYear(), date.getMonth() + 1, 0).getDate()
                                width: (months.width - (months.monthColumns - 1) * months.columnSpacing) / months.monthColumns
                                spacing: 4
                                Accessible.name: Qt.formatDate(date, "MMMM yyyy")
                                Text {
                                    visible: root.yearMode
                                    width: parent.width
                                    height: visible ? 24 : 0
                                    text: Qt.formatDate(month.date, "MMMM")
                                    color: root.themeModel.textPrimary
                                    font.family: root.themeModel.fontFamily
                                    font.pixelSize: 13
                                    font.bold: true
                                    elide: Text.ElideRight
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                Grid {
                                    width: parent.width
                                    columns: 7
                                    Repeater {
                                        model: 7
                                        Text {
                                            required property int index
                                            width: month.width / 7
                                            height: 22
                                            text: root.localeModel.dayName((root.localeModel.firstDayOfWeek + index) % 7, Locale.ShortFormat)
                                            color: root.themeModel.textMuted
                                            font.family: root.themeModel.fontFamily
                                            font.pixelSize: 12
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                            elide: Text.ElideRight
                                            Accessible.name: root.localeModel.dayName((root.localeModel.firstDayOfWeek + index) % 7, Locale.LongFormat)
                                        }
                                    }
                                    Repeater {
                                        model: 42
                                        Rectangle {
                                            required property int index
                                            readonly property int day: index - month.firstDay + 1
                                            readonly property bool validDay: day > 0 && day <= month.dayCount
                                            readonly property bool today: validDay && day === root.clock.date.getDate() && month.date.getMonth() === root.clock.date.getMonth() && month.date.getFullYear() === root.clock.date.getFullYear()
                                            width: month.width / 7
                                            height: 24
                                            color: today ? root.themeModel.surfaceSelected : "transparent"
                                            radius: root.themeModel.cornerRadius
                                            Accessible.role: Accessible.StaticText
                                            Accessible.name: validDay ? Qt.formatDate(new Date(month.date.getFullYear(), month.date.getMonth(), day), "dddd dd MMMM yyyy") + (today ? ", today" : "") : ""
                                            Text {
                                                anchors.fill: parent
                                                text: parent.validDay ? String(parent.day) : ""
                                                color: parent.today ? root.themeModel.accent : root.themeModel.textPrimary
                                                font.family: root.themeModel.fontFamily
                                                font.pixelSize: 13
                                                font.bold: parent.today
                                                horizontalAlignment: Text.AlignHCenter
                                                verticalAlignment: Text.AlignVCenter
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
