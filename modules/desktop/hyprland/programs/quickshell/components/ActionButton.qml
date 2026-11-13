import QtQuick
import QtQuick.Controls.Basic
import "." as Components

Button {
    id: control
    required property var theme
    property bool selected: false
    property string tooltipTitle: ""
    property string tooltipText: ""
    property string tooltipHint: ""
    implicitHeight: theme.controlHeight
    implicitWidth: Math.max(theme.controlHeight, caption.implicitWidth + leftPadding + rightPadding)
    leftPadding: theme.spacing
    rightPadding: theme.spacing
    topPadding: 0
    bottomPadding: 0
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    onActiveFocusChanged: if (activeFocus) {
        // Reveal keyboard-focused controls in either nested bar strip.
        for (let viewport = parent; viewport; viewport = viewport.parent) {
            if (!(viewport instanceof Flickable))
                continue;
            const point = control.mapToItem(viewport.contentItem, 0, 0);
            if (point.x < viewport.contentX)
                viewport.contentX = Math.max(0, point.x);
            else if (point.x + width > viewport.contentX + viewport.width)
                viewport.contentX = Math.max(0, Math.min(point.x + width - viewport.width, viewport.contentWidth - viewport.width));
            if (point.y < viewport.contentY)
                viewport.contentY = Math.max(0, point.y);
            else if (point.y + height > viewport.contentY + viewport.height)
                viewport.contentY = Math.max(0, Math.min(point.y + height - viewport.height, viewport.contentHeight - viewport.height));
        }
    }
    Accessible.name: text
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()
    Keys.onEscapePressed: event => {
        if (hoverTip.shown) {
            hoverTip.dismiss();
            event.accepted = true;
        } else {
            event.accepted = false;
        }
    }
    Components.HoverTip {
        id: hoverTip
        theme: control.theme
        target: control
        hovered: control.hovered
        focused: control.activeFocus
        title: control.tooltipTitle
        text: control.tooltipText
        hint: control.tooltipHint
    }
    contentItem: Components.Label {
        id: caption
        theme: control.theme
        text: control.text
        color: control.enabled ? (control.selected ? control.theme.accent : control.theme.textPrimary) : control.theme.textMuted
        font.weight: control.selected ? Font.DemiBold : Font.Normal
        horizontalAlignment: Text.AlignHCenter
    }
    background: Rectangle {
        radius: control.theme.cornerRadius
        color: !control.enabled ? control.theme.disabledSurface : control.down || control.selected ? control.theme.surfaceSelected : control.hovered ? control.theme.surfaceHover : "transparent"
        border.width: control.activeFocus ? control.theme.focusWidth : control.selected || control.hovered ? control.theme.lineWidth : 0
        border.color: control.activeFocus ? control.theme.focus : control.selected ? control.theme.accent : control.theme.controlBorder
        Behavior on color {
            ColorAnimation {
                duration: control.theme.transitionMs
            }
        }
    }
}
