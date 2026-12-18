import QtQuick

Text {
    required property var theme
    textFormat: Text.PlainText
    color: theme.textPrimary
    font.family: theme.fontFamily
    font.pixelSize: theme.textSize
    lineHeight: 1.2
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    Accessible.role: Accessible.StaticText
    Accessible.name: text
}
