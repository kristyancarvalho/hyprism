import QtQuick
import ".."

Rectangle {
    id: chip
    required property var theme
    property string label: ""
    property string iconName: ""
    property bool active: false
    property bool available: true
    property bool prominent: false
    signal clicked()

    implicitWidth: content.implicitWidth + Design.spacingMd * 2
    implicitHeight: 36
    radius: height / 2
    activeFocusOnTab: available
    opacity: available ? 1 : .45
    color: active ? (prominent ? theme.colors.accent : theme.colors.accentDim) : theme.colors.surfaceElevated
    border.width: activeFocus ? 1 : 0
    border.color: theme.colors.outline

    Behavior on color { ColorAnimation { duration: Design.animationFast; easing.type: Design.easingMorph } }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            chip.clicked()
            event.accepted = true
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: chip.theme.colors.foreground
        opacity: pointer.pressed ? .09 : pointer.containsMouse && chip.available ? .05 : 0
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: Design.spacingSm

        StatusIcon {
            visible: chip.iconName.length > 0
            anchors.verticalCenter: parent.verticalCenter
            name: chip.iconName
            iconSize: Design.iconXs
            color: chip.active && chip.prominent ? chip.theme.colors.background : chip.theme.colors.foreground
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: chip.label
            color: chip.active && chip.prominent ? chip.theme.colors.background : chip.theme.colors.foreground
            font.family: Design.fontFamily
            font.pixelSize: Design.fontSizeSm
            font.weight: chip.active ? Design.fontWeightSemibold : Design.fontWeightMedium
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: chip.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            chip.forceActiveFocus(Qt.MouseFocusReason)
            chip.clicked()
        }
    }
}
