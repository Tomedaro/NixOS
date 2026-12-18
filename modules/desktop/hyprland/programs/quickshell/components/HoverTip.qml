import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import "TooltipState.js" as TooltipState

Item {
    id: root
    required property var theme
    required property Item target
    property bool hovered: false
    property bool focused: false
    property string title: ""
    property string text: ""
    property string hint: ""
    readonly property var panelWindow: target ? target.QsWindow.window : null
    readonly property bool shown: popup.visible
    property point lastPosition: Qt.point(0, 0)
    readonly property bool available: target && target.visible && root.visible && panelWindow && panelWindow.visible
    readonly property bool hasContent: !!(plain(title).trim() || plain(text).trim() || plain(hint).trim())
    property bool dismissed: false
    width: 0
    height: 0

    // StatusNotifier tooltips can contain a small HTML subset. Render it as
    // text, never as rich text (which could fetch remote images).
    function plain(value: string): string {
        return value.replace(/<br\s*\/?\s*>/gi, "\n").replace(/<\/(?:p|div)>/gi, "\n").replace(/<\/?(?:b|i|u|em|strong|p|span|div|a)(?:\s[^>]*)?>/gi, "").replace(/<img\b[^>]*>/gi, "").replace(/&lt;/gi, "<").replace(/&gt;/gi, ">").replace(/&quot;/gi, '"').replace(/&apos;|&#39;/gi, "'").replace(/&amp;/gi, "&").replace(/&nbsp;/gi, " ");
    }
    function dismiss(): void {
        dismissed = true;
        openDelay.stop();
        closeDelay.stop();
        popup.visible = false;
    }
    function update(): void {
        if (!available || !hasContent) {
            openDelay.stop();
            closeDelay.stop();
            popup.visible = false;
        } else if (hovered || focused || popupHover.hovered) {
            closeDelay.stop();
            if (!dismissed && !popup.visible && !openDelay.running)
                openDelay.start();
        } else {
            dismissed = false;
            openDelay.stop();
            if (popup.visible && !closeDelay.running)
                closeDelay.start();
        }
    }
    onHoveredChanged: {
        if (hovered)
            dismissed = false;
        update();
    }
    onFocusedChanged: {
        if (focused)
            dismissed = false;
        update();
    }
    onAvailableChanged: update()
    onHasContentChanged: update()
    Component.onDestruction: {
        TooltipState.release(root);
        popup.visible = false;
    }

    Timer {
        id: openDelay
        interval: root.theme.tooltipDelay
        onTriggered: if (root.available && root.hasContent && !root.dismissed && (root.hovered || root.focused))
            popup.visible = true
    }
    Timer {
        id: closeDelay
        interval: 180
        onTriggered: if (!root.hovered && !root.focused && !popupHover.hovered)
            popup.visible = false
    }
    Timer {
        interval: 100
        repeat: true
        running: popup.visible && !!root.panelWindow
        onTriggered: {
            const position = root.target.mapToItem(root.panelWindow.contentItem, 0, 0);
            if (position.x !== root.lastPosition.x || position.y !== root.lastPosition.y) {
                root.lastPosition = position;
                popup.anchor.updateAnchor();
            }
        }
    }
    TapHandler {
        parent: root.target
        acceptedButtons: Qt.AllButtons
        gesturePolicy: TapHandler.DragThreshold
        onPressedChanged: if (pressed)
            root.dismiss()
    }
    PopupWindow {
        id: popup
        visible: false
        onVisibleChanged: {
            if (visible)
                TooltipState.claim(root);
            else
                TooltipState.release(root);
        }
        color: "transparent"
        grabFocus: false
        implicitWidth: Math.max(1, Math.min(root.theme.tooltipWidth, root.panelWindow && root.panelWindow.screen ? root.panelWindow.screen.width - 24 : root.theme.tooltipWidth))
        implicitHeight: Math.max(1, Math.min(root.theme.tooltipHeight, content.implicitHeight + root.theme.tooltipPadding * 2, root.panelWindow && root.panelWindow.screen ? Math.max(1, root.panelWindow.screen.height - root.panelWindow.height - 8) : root.theme.tooltipHeight))
        anchor {
            window: root.panelWindow
            gravity: Edges.Bottom | Edges.Right
            adjustment: PopupAdjustment.Slide | PopupAdjustment.Resize
            onAnchoring: {
                const point = root.target.mapToItem(root.panelWindow.contentItem, 0, 0);
                root.lastPosition = point;
                popup.anchor.rect.x = Math.max(12, Math.min(point.x + (root.target.width - popup.width) / 2, root.panelWindow.width - popup.width - 12));
                popup.anchor.rect.y = root.panelWindow.height + 6;
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: root.theme.popupRadius
            color: root.theme.tooltipSurface
            border.width: 1
            border.color: root.theme.border
            Accessible.role: Accessible.ToolTip
            Accessible.name: [root.plain(root.title), root.plain(root.text), root.plain(root.hint)].filter(Boolean).join("\n")
            HoverHandler {
                id: popupHover
                onHoveredChanged: root.update()
            }
            Flickable {
                id: scroll
                anchors.fill: parent
                anchors.margins: root.theme.tooltipPadding
                clip: true
                contentWidth: width
                contentHeight: content.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick
                ScrollBar.vertical: ScrollBar {
                    id: verticalBar
                    width: 6
                    policy: scroll.contentHeight > scroll.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                    focusPolicy: Qt.NoFocus
                    contentItem: Rectangle {
                        implicitWidth: 4
                        radius: 2
                        color: verticalBar.pressed ? root.theme.accent : root.theme.controlBorder
                    }
                    background: Item {}
                }
                Column {
                    id: content
                    width: Math.max(1, scroll.width - (verticalBar.policy === ScrollBar.AlwaysOn ? 10 : 0))
                    spacing: 5
                    Text {
                        width: parent.width
                        visible: text.length > 0
                        text: root.plain(root.title)
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        color: root.theme.accent
                        font.family: root.theme.fontFamily
                        font.pixelSize: Math.max(13, root.theme.textSize)
                        font.weight: Font.DemiBold
                    }
                    Text {
                        width: parent.width
                        visible: text.length > 0
                        text: root.plain(root.text)
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        color: root.theme.textPrimary
                        font.family: root.theme.fontFamily
                        font.pixelSize: Math.max(13, root.theme.textSize)
                    }
                    Text {
                        width: parent.width
                        visible: text.length > 0
                        text: root.plain(root.hint)
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        color: root.theme.textMuted
                        font.family: root.theme.fontFamily
                        font.pixelSize: Math.max(12, root.theme.textSize - 1)
                    }
                }
            }
        }
    }
}
