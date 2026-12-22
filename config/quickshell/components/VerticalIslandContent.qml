import QtQuick
import ".."

Item {
    id: bar
    required property var shellScreen
    required property var controller
    required property var theme
    required property var notifications
    readonly property var items: controller.barItems
    readonly property int sidePadding: Design.spacingSm
    readonly property int rowWidth: width - sidePadding * 2
    readonly property int itemSpacing: Design.compactItemSpacing

    Column {
        anchors.top: parent.top
        anchors.topMargin: Design.spacingMd
        anchors.horizontalCenter: parent.horizontalCenter
        width: bar.rowWidth
        spacing: bar.itemSpacing

        WorkspaceStrip {
            visible: bar.items.workspaces
            x: Math.round((parent.width - width) / 2)
            shellScreen: bar.shellScreen
            theme: bar.theme
            vertical: true
        }

        CompactBarItem {
            visible: bar.items.media && bar.controller.mediaPlaying()
            width: parent.width
            theme: bar.theme
            iconName: "media"
            iconOnly: true
            filled: false
            horizontalPadding: Design.compactPlainPadding
        }
    }

    Column {
        anchors.centerIn: parent
        width: bar.rowWidth
        spacing: bar.itemSpacing

        Item {
            visible: bar.controller.recording
            width: parent.width
            height: Design.compactItemHeight

            Rectangle {
                anchors.centerIn: parent
                width: Design.recordingDotCompactSize
                height: Design.recordingDotCompactSize
                radius: width / 2
                color: bar.theme.colors.error
            }
        }

        DndIndicator {
            width: parent.width
            theme: bar.theme
            notifications: bar.notifications
        }

        Column {
            visible: bar.items.clock
            width: parent.width
            spacing: 0

            Text {
                width: parent.width
                text: bar.controller.formattedDate("HH")
                color: bar.theme.colors.foreground
                font.family: Design.fontFamily
                font.pixelSize: Design.compactTextSize
                font.weight: Design.fontWeightSemibold
                horizontalAlignment: Text.AlignHCenter
            }

            Text {
                width: parent.width
                text: bar.controller.formattedDate("mm")
                color: bar.theme.colors.foreground
                font.family: Design.fontFamily
                font.pixelSize: Design.compactTextSize
                font.weight: Design.fontWeightSemibold
                horizontalAlignment: Text.AlignHCenter
            }
        }

        CompactBarItem {
            visible: bar.items.weather && bar.controller.weather.temperature !== null
            width: parent.width
            theme: bar.theme
            iconName: bar.controller.weatherIconName(bar.controller.weather.weatherCode)
            iconOnly: true
            filled: false
            horizontalPadding: Design.compactPlainPadding
        }
    }

    Column {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Design.spacingMd
        anchors.horizontalCenter: parent.horizontalCenter
        width: bar.rowWidth
        spacing: bar.itemSpacing

        CompactBarItem {
            visible: bar.items.network
            width: parent.width
            theme: bar.theme
            iconName: bar.controller.networkIconName()
            iconSize: Design.compactConnectivityIconSize
            iconOnly: true
            filled: false
            horizontalPadding: Design.compactPlainPadding
        }

        CompactBarItem {
            visible: bar.items.bluetooth && bar.controller.system.bluetooth.available
            width: parent.width
            theme: bar.theme
            iconName: bar.controller.bluetoothIconName()
            iconSize: Design.compactConnectivityIconSize
            iconOnly: true
            filled: false
            horizontalPadding: Design.compactPlainPadding
        }

        BatteryStatus {
            visible: bar.items.battery && bar.controller.system.battery.available
            width: parent.width
            theme: bar.theme
            controller: bar.controller
            showPercentage: false
            filled: false
            horizontalPadding: Design.compactPlainPadding
        }
    }
}
