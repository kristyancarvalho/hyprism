import QtQuick
import QtQuick.Layouts
import "../components"
import ".."

Item {
    id: panel
    required property var controller
    required property var theme
    property bool vertical: false
    focus: true

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            controller.close()
            event.accepted = true
        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
            navigation.useKeyboard()
            controller.switcher(-1)
            event.accepted = true
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
            navigation.useKeyboard()
            controller.switcher(event.modifiers & Qt.ShiftModifier ? -1 : 1)
            event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            controller.commitSwitcher()
            event.accepted = true
        }
    }

    Navigation { id: navigation; keyboardNavigation: true }

    Column {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 10

        RowLayout {
            width: parent.width
            spacing: Design.spacingMd

            Text {
                Layout.fillWidth: true
                text: I18n.tr("switcher.title")
                color: panel.theme.colors.foreground
                font.family: Design.fontFamily
                font.pixelSize: Design.fontSizeMd
                font.weight: Design.fontWeightSemibold
            }

            Text {
                id: hint
                Layout.preferredWidth: implicitWidth
                text: I18n.tr("switcher.hint")
                color: panel.theme.colors.mutedForeground
                font.family: Design.fontFamily
                font.pixelSize: Design.fontSizeXs
            }
        }

        ListView {
            id: windows
            width: parent.width
            height: parent.height - 30
            orientation: panel.vertical ? ListView.Vertical : ListView.Horizontal
            spacing: 10
            clip: true
            model: controller.switcherWindows
            currentIndex: controller.switcherIndex
            preferredHighlightBegin: (panel.vertical ? height : width) * .34
            preferredHighlightEnd: (panel.vertical ? height : width) * .66
            highlightRangeMode: ListView.ApplyRange
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

            SelectionHighlight {
                parent: windows.contentItem
                theme: panel.theme
                target: windows.currentItem
                active: navigation.keyboardNavigation && windows.count > 0
            }

            delegate: Item {
                id: windowDelegate
                required property int index
                required property string icon
                required property string applicationName
                required property string title
                required property bool minimized
                property bool selected: controller.switcherIndex === index
                width: panel.vertical ? ListView.view.width : Math.max(148, Math.min(180, (ListView.view.width - 30) / Math.min(4, Math.max(1, ListView.view.count))))
                height: panel.vertical ? 64 : ListView.view.height
                z: 2

                DelegateSurface {
                    host: windows.contentItem
                    target: windowDelegate
                    theme: panel.theme
                    hovered: pointer.containsMouse && !navigation.keyboardNavigation
                    cornerRadius: Design.radiusMd
                }

                GridLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    columns: panel.vertical ? 2 : 1
                    rowSpacing: 7
                    columnSpacing: 12

                    ShellIcon {
                        Layout.alignment: panel.vertical ? Qt.AlignVCenter : Qt.AlignHCenter
                        name: icon
                        fallback: "application-x-executable"
                        iconSize: 38
                        framed: true
                        frameColor: panel.theme.colors.surface
                    }

                    Column {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 4

                        Text {
                            width: parent.width
                            text: applicationName
                            color: panel.theme.colors.foreground
                            font.family: Design.fontFamily
                            font.pixelSize: Design.fontSizeSm
                            font.weight: Design.fontWeightSemibold
                            horizontalAlignment: panel.vertical ? Text.AlignLeft : Text.AlignHCenter
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: Design.safeText(title, minimized ? I18n.tr("common.minimizedWindow") : I18n.tr("common.unknownTitle"))
                            color: panel.theme.colors.mutedForeground
                            font.family: Design.fontFamily
                            font.pixelSize: Design.fontSizeXs
                            horizontalAlignment: panel.vertical ? Text.AlignLeft : Text.AlignHCenter
                            elide: Text.ElideRight
                            maximumLineCount: panel.vertical ? 1 : 2
                            wrapMode: panel.vertical ? Text.NoWrap : Text.Wrap
                        }
                    }
                }

                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: {
                        navigation.usePointer()
                        controller.switcherIndex = index
                    }
                    onClicked: controller.commitSwitcher()
                }
            }
        }
    }
}
