import QtQuick
import ".."

Rectangle {
    id: card
    required property var theme
    property string title: ""
    default property alias content: body.data

    implicitHeight: body.implicitHeight + (header.visible ? header.height : 0) + Design.spacingSm * 2
    radius: Design.radiusSm
    color: theme.colors.surfaceVariant

    Text {
        id: header
        visible: card.title.length > 0
        x: Design.spacingMd
        y: Design.spacingSm
        height: 28
        text: card.title
        color: card.theme.colors.mutedForeground
        font.family: Design.fontFamily
        font.pixelSize: Design.fontSizeXs
        font.weight: Design.fontWeightSemibold
        font.capitalization: Font.AllUppercase
        font.letterSpacing: .6
        verticalAlignment: Text.AlignVCenter
    }

    Column {
        id: body
        x: 0
        y: (header.visible ? header.height : 0) + Design.spacingSm
        width: parent.width
        spacing: 0
    }
}
