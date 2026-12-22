import QtQuick
import ".."

Item {
    id: row
    required property var theme
    property string label: ""
    property string iconName: ""
    property bool checked: false
    signal toggled()

    implicitHeight: 48
    activeFocusOnTab: true

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            row.toggled()
            event.accepted = true
        }
    }

    StatusIcon {
        x: Design.spacingMd
        anchors.verticalCenter: parent.verticalCenter
        name: row.iconName
        iconSize: Design.iconSm
        color: row.theme.colors.foreground
    }

    Text {
        x: 40
        anchors.verticalCenter: parent.verticalCenter
        text: row.label
        color: row.theme.colors.foreground
        font.family: Design.fontFamily
        font.pixelSize: Design.fontSizeSm
        font.weight: Design.fontWeightMedium
    }

    Rectangle {
        id: track
        anchors.right: parent.right
        anchors.rightMargin: Design.spacingMd
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 22
        radius: height / 2
        color: row.checked ? row.theme.colors.accent : row.theme.colors.surfaceElevated
        border.width: row.activeFocus ? 1 : 0
        border.color: row.theme.colors.outline

        Behavior on color { ColorAnimation { duration: Design.animationFast; easing.type: Design.easingMorph } }

        Rectangle {
            x: row.checked ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            radius: 8
            color: row.checked ? row.theme.colors.background : row.theme.colors.mutedForeground

            Behavior on x { NumberAnimation { duration: Design.animationFast; easing.type: Design.easingMorph } }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            row.forceActiveFocus(Qt.MouseFocusReason)
            row.toggled()
        }
    }
}
