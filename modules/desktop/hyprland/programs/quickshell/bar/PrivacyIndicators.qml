import QtQuick
import QtQuick.Controls.Basic
import "../components" as Components

Row {
    id: root
    required property var status
    required property var themeModel
    spacing: 4
    visible: !status.available || status.screens.length > 0 || status.microphones.length > 0 || status.screenUnknown || status.micUnknown

    component Badge: Rectangle {
        id: badge
        required property string glyph
        required property string accessibleName
        required property string details
        implicitWidth: Math.max(root.themeModel.controlHeight, caption.implicitWidth + root.themeModel.spacing * 2)
        implicitHeight: root.themeModel.controlHeight
        radius: root.themeModel.cornerRadius
        color: root.themeModel.surface
        border.width: root.themeModel.lineWidth
        border.color: root.themeModel.border
        Accessible.role: Accessible.StaticText
        Accessible.name: badge.accessibleName
        Accessible.description: badge.details
        Components.HoverTip {
            theme: root.themeModel
            target: badge
            hovered: hover.hovered
            title: badge.accessibleName
            text: badge.details
        }
        HoverHandler {
            id: hover
        }
        Components.Label {
            id: caption
            anchors.centerIn: parent
            theme: root.themeModel
            text: badge.glyph
            color: root.themeModel.textPrimary
        }
    }

    Badge {
        visible: root.status.screens.length > 0
        glyph: "󰍹"
        accessibleName: "Screen sharing active"
        details: "Screen sharing:\n" + root.status.screens.join("\n")
    }
    Badge {
        visible: root.status.microphones.length > 0
        glyph: "󰍬"
        accessibleName: "Microphone capture active"
        details: "Microphone in use:\n" + root.status.microphones.join("\n")
    }
    Badge {
        visible: !root.status.available || root.status.screenUnknown || root.status.micUnknown
        glyph: "⚠"
        accessibleName: "Privacy status uncertain"
        details: !root.status.available ? "Privacy monitoring unavailable" : [root.status.screenUnknown ? "An active video capture source could not be identified" : "", root.status.micUnknown ? "An active audio capture source could not be identified" : ""].filter(Boolean).join("\n")
    }
}
