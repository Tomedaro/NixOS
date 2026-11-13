import Quickshell
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import ".." as Shared
import "../components" as Components

FloatingWindow {
    id: gallery
    title: "Instrument — design preview"
    implicitWidth: 1000
    implicitHeight: 800
    minimumSize: Qt.size(480, 420)
    color: theme.canvas
    onClosed: Qt.quit()

    property int acknowledgements: 0
    property bool expandedText: false
    readonly property string longText: "Робочий простір / Нотатки — довга назва для перевірки читабельності, перенесення рядків і скорочення тексту. Українська · English · 0123456789"

    Shared.Theme {
        id: theme
    }
    readonly property var themeModel: theme
    Shared.HyprlandState {
        id: hyprland
    }
    readonly property var unassignedWorkspaces: hyprland.snapshot.workspaces.filter(w => !hyprland.snapshot.monitors.some(m => m.name === w.monitor))

    // Keep keyboard focus visible even when the window is tiled very small.
    function reveal(item: Item): void {
        const flick = viewport.contentItem;
        const y = item.mapToItem(content, 0, 0).y;
        if (y < flick.contentY)
            flick.contentY = y;
        else if (y + item.height > flick.contentY + viewport.availableHeight)
            flick.contentY = Math.min(y + item.height - viewport.availableHeight, Math.max(0, content.height - viewport.availableHeight));
    }

    component InstrumentText: Components.Label {
        theme: gallery.themeModel
        wrapMode: Text.WordWrap
    }

    component InstrumentButton: Components.ActionButton {
        id: control
        theme: gallery.themeModel
        onActiveFocusChanged: if (activeFocus)
            gallery.reveal(control)
    }

    component WorkspaceTag: Rectangle {
        required property var workspace
        implicitWidth: workspaceLabel.implicitWidth + theme.spacing * 2
        implicitHeight: theme.controlHeight
        width: Math.min(implicitWidth, parent ? parent.width : implicitWidth)
        radius: theme.cornerRadius
        color: workspace.active ? theme.surfaceSelected : theme.canvas
        border.color: workspace.active ? theme.accent : theme.border
        InstrumentText {
            id: workspaceLabel
            anchors.centerIn: parent
            width: Math.max(0, parent.width - theme.spacing * 2)
            wrapMode: Text.NoWrap
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            text: workspace.name + (workspace.active ? " / ACTIVE" : "")
            color: workspace.active ? theme.accent : theme.textPrimary
            font.weight: workspace.active ? Font.DemiBold : Font.Normal
            Accessible.description: "Workspace identity " + workspace.key + " on " + workspace.monitor + (workspace.persistent ? ", persistent" : "") + (workspace.active ? ", active" : "")
        }
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Qt.quit()

        ScrollView {
            id: viewport
            anchors.fill: parent
            padding: theme.padding
            clip: true
            contentWidth: availableWidth
            contentHeight: content.implicitHeight
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            ColumnLayout {
                id: content
                width: viewport.availableWidth
                spacing: theme.spacing

                RowLayout {
                    Layout.fillWidth: true
                    spacing: theme.spacing
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        InstrumentText {
                            text: "DESKTOP / LOCAL PREVIEW"
                            color: theme.accent
                            font.pixelSize: theme.labelSize
                            font.letterSpacing: 2
                        }
                        InstrumentText {
                            text: "INSTRUMENT"
                            font.pixelSize: theme.headingSize
                            font.weight: Font.DemiBold
                        }
                        InstrumentText {
                            Layout.fillWidth: true
                            text: "Live workspaces. Local appearance controls. No desktop changes."
                            color: theme.textMuted
                        }
                    }
                    Rectangle {
                        implicitWidth: mockLabel.implicitWidth + theme.spacing * 2
                        implicitHeight: theme.controlHeight
                        color: theme.surface
                        border.color: theme.border
                        radius: theme.cornerRadius
                        InstrumentText {
                            id: mockLabel
                            anchors.centerIn: parent
                            text: "READ ONLY"
                            color: theme.textMuted
                            font.pixelSize: theme.labelSize
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: theme.lineWidth
                    color: theme.border
                }

                InstrumentText {
                    text: "01 / APPEARANCE"
                    color: theme.textMuted
                    font.pixelSize: theme.labelSize
                    font.letterSpacing: 1
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: gallery.width < 720 ? 1 : 3
                    columnSpacing: theme.spacing
                    rowSpacing: theme.spacing
                    InstrumentButton {
                        id: densityButton
                        Layout.fillWidth: true
                        focus: true
                        text: theme.compact ? "Density / compact" : "Density / comfortable"
                        onClicked: theme.compact = !theme.compact
                    }
                    InstrumentButton {
                        Layout.fillWidth: true
                        text: theme.atmosphere ? "Surface / subtle" : "Surface / clean"
                        selected: theme.atmosphere
                        onClicked: theme.atmosphere = !theme.atmosphere
                    }
                    InstrumentButton {
                        Layout.fillWidth: true
                        text: theme.reducedMotion ? "Motion / reduced" : "Motion / gentle"
                        selected: !theme.reducedMotion
                        onClicked: theme.reducedMotion = !theme.reducedMotion
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: workspaceContent.implicitHeight + theme.padding * 2
                    color: theme.surface
                    border.color: theme.border
                    radius: theme.cornerRadius
                    ColumnLayout {
                        id: workspaceContent
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            margins: theme.padding
                        }
                        spacing: theme.spacing
                        InstrumentText {
                            text: "02 / WORKSPACES"
                            color: theme.textMuted
                            font.pixelSize: theme.labelSize
                        }
                        InstrumentText {
                            Layout.fillWidth: true
                            text: hyprland.snapshot.status.toUpperCase() + " / " + hyprland.snapshot.message
                            color: hyprland.snapshot.status === "ready" ? theme.success : theme.warning
                        }
                        Repeater {
                            model: hyprland.snapshot.monitors
                            ColumnLayout {
                                id: output
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: theme.spacing
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: theme.spacing
                                    InstrumentText {
                                        Layout.fillWidth: true
                                        text: output.modelData.name + (output.modelData.focused ? " / FOCUSED" : "")
                                        font.weight: Font.DemiBold
                                    }
                                    InstrumentText {
                                        text: output.modelData.width + " × " + output.modelData.height + " / " + output.modelData.scale.toFixed(2) + "×"
                                        color: theme.textMuted
                                        font.pixelSize: theme.labelSize
                                    }
                                }
                                Flow {
                                    Layout.fillWidth: true
                                    spacing: theme.spacing
                                    Repeater {
                                        model: hyprland.snapshot.workspaces.filter(w => w.monitor === output.modelData.name)
                                        WorkspaceTag {
                                            required property var modelData
                                            workspace: modelData
                                        }
                                    }
                                }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: gallery.unassignedWorkspaces.length > 0
                            spacing: theme.spacing
                            InstrumentText {
                                text: "UNASSIGNED OUTPUT"
                                color: theme.warning
                            }
                            Flow {
                                Layout.fillWidth: true
                                spacing: theme.spacing
                                Repeater {
                                    model: gallery.unassignedWorkspaces
                                    WorkspaceTag {
                                        required property var modelData
                                        workspace: modelData
                                    }
                                }
                            }
                        }
                        InstrumentText {
                            Layout.fillWidth: true
                            text: hyprland.snapshot.status === "ready" && hyprland.snapshot.monitors.length === 0 ? "No outputs reported by Hyprland." : "Workspace labels are passive. No focus, move or activation commands are sent."
                            color: theme.textMuted
                        }
                    }
                }

                InstrumentText {
                    text: "03 / STATUS STATES (MOCK)"
                    color: theme.textMuted
                    font.pixelSize: theme.labelSize
                    font.letterSpacing: 1
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: gallery.width < 720 ? 1 : 3
                    columnSpacing: theme.spacing
                    rowSpacing: theme.spacing
                    Repeater {
                        model: [
                            {
                                state: "READY",
                                title: "Signal present",
                                detail: "Mock value / 72%"
                            },
                            {
                                state: "EMPTY",
                                title: "Nothing queued",
                                detail: "No items in this specimen."
                            },
                            {
                                state: "UNAVAILABLE",
                                title: "No provider",
                                detail: "No real service is connected."
                            }
                        ]
                        Rectangle {
                            id: stateCard
                            required property var modelData
                            readonly property color statusColor: modelData.state === "READY" ? theme.success : modelData.state === "UNAVAILABLE" ? theme.warning : theme.textMuted
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            implicitHeight: stateContent.implicitHeight + theme.padding * 2
                            color: theme.surface
                            border.color: theme.border
                            radius: theme.cornerRadius
                            ColumnLayout {
                                id: stateContent
                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    top: parent.top
                                    margins: theme.padding
                                }
                                spacing: theme.spacing
                                RowLayout {
                                    spacing: 8
                                    Rectangle {
                                        implicitWidth: 6
                                        implicitHeight: 6
                                        color: stateCard.statusColor
                                    }
                                    InstrumentText {
                                        text: modelData.state
                                        color: stateCard.statusColor
                                        font.pixelSize: theme.labelSize
                                    }
                                }
                                InstrumentText {
                                    Layout.fillWidth: true
                                    text: modelData.title
                                    font.weight: Font.DemiBold
                                }
                                InstrumentText {
                                    Layout.fillWidth: true
                                    text: modelData.detail
                                    color: theme.textMuted
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: textContent.implicitHeight + theme.padding * 2
                    color: theme.surface
                    border.color: theme.border
                    radius: theme.cornerRadius
                    ColumnLayout {
                        id: textContent
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            margins: theme.padding
                        }
                        spacing: theme.spacing
                        InstrumentText {
                            text: "04 / TYPE & INTERACTION"
                            color: theme.textMuted
                            font.pixelSize: theme.labelSize
                        }
                        InstrumentText {
                            Layout.fillWidth: true
                            text: gallery.longText
                            wrapMode: gallery.expandedText ? Text.WordWrap : Text.NoWrap
                            elide: gallery.expandedText ? Text.ElideNone : Text.ElideRight
                        }
                        Flow {
                            Layout.fillWidth: true
                            spacing: theme.spacing
                            InstrumentButton {
                                text: gallery.expandedText ? "Collapse text" : "Expand text"
                                onClicked: gallery.expandedText = !gallery.expandedText
                            }
                            InstrumentButton {
                                text: "Acknowledge mock"
                                onClicked: gallery.acknowledgements += 1
                            }
                            InstrumentButton {
                                text: "Unavailable action"
                                enabled: false
                                Accessible.description: "Disabled specimen. No service or action is connected."
                            }
                        }
                        InstrumentText {
                            Layout.fillWidth: true
                            text: "Local acknowledgements / " + gallery.acknowledgements
                            color: theme.textMuted
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: theme.spacing
                    InstrumentText {
                        Layout.fillWidth: true
                        Layout.minimumHeight: implicitHeight
                        text: "WINDOW / " + (gallery.screen ? gallery.screen.name : "initializing") + " / " + gallery.devicePixelRatio.toFixed(2) + "x\nTab to navigate · Enter or Space to act · Escape to close"
                        color: theme.textMuted
                        font.pixelSize: theme.labelSize
                    }
                    InstrumentButton {
                        Layout.alignment: Qt.AlignBottom
                        text: "Close preview"
                        onClicked: Qt.quit()
                    }
                }
            }
        }

        // Static, local material only: no shader, timer or continuous animation.
        Canvas {
            anchors.fill: parent
            visible: theme.atmosphere
            opacity: theme.scanlineOpacity
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onVisibleChanged: if (visible)
                requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                ctx.fillStyle = theme.scanlineInk;
                for (let y = 0; y < height; y += theme.scanlinePitch)
                    ctx.fillRect(0, y, width, theme.lineWidth);
            }
        }
    }
}
