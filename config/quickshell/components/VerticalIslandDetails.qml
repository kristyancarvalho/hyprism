import QtQuick
import ".."

Item {
    id: details
    required property var shellScreen
    required property var controller
    required property var theme
    required property var notifications
    readonly property var items: controller.barItems
    readonly property bool mediaShown: items.media && controller.mediaPlaying()
    readonly property bool hasTime: items.clock || items.weather && controller.weather.temperature !== null
    readonly property bool hasStatus: items.network || items.bluetooth && controller.system.bluetooth.available || items.battery && controller.system.battery.available
    readonly property int rowWidth: width - Design.spacingMd * 2

    Column {
        id: stack
        anchors.centerIn: parent
        width: details.rowWidth
        spacing: Design.spacingSm

        WorkspaceStrip {
            visible: details.items.workspaces
            shellScreen: details.shellScreen
            theme: details.theme
        }

        Rectangle {
            visible: details.items.workspaces && (details.hasTime || details.mediaShown || details.hasStatus)
            width: parent.width
            height: 1
            color: details.theme.colors.mutedForeground
            opacity: .25
        }

        Row {
            visible: details.controller.recording
            height: Design.compactItemHeight
            spacing: Design.spacingSm

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Design.recordingDotCompactSize
                height: Design.recordingDotCompactSize
                radius: width / 2
                color: details.theme.colors.error
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: details.controller.recordingElapsedText()
                color: details.theme.colors.foreground
                font.family: Design.fontFamily
                font.pixelSize: Design.fontSizeSm
                font.weight: Design.fontWeightSemibold
            }
        }

        DndIndicator {
            width: parent.width
            theme: details.theme
            notifications: details.notifications
        }

        Item {
            visible: details.hasTime
            width: parent.width
            height: timeColumn.height

            Column {
                id: timeColumn
                visible: details.items.clock
                spacing: 0

                Text {
                    text: details.controller.formattedDate("HH:mm")
                    color: details.theme.colors.foreground
                    font.family: Design.fontFamily
                    font.pixelSize: Design.fontSizeLg
                    font.weight: Design.fontWeightSemibold
                }

                Text {
                    text: details.controller.formattedDate("ddd, dd MMM")
                    color: details.theme.colors.mutedForeground
                    font.family: Design.fontFamily
                    font.pixelSize: Design.fontSizeXs
                    font.weight: Design.fontWeightMedium
                }
            }

            CompactBarItem {
                visible: details.items.weather && details.controller.weather.temperature !== null
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                theme: details.theme
                iconName: details.controller.weatherIconName(details.controller.weather.weatherCode)
                label: Math.round(Design.safeNumber(details.controller.weather.temperature, 0)) + "°"
                filled: false
                horizontalPadding: 0
            }
        }

        CompactBarItem {
            visible: details.mediaShown
            width: parent.width
            theme: details.theme
            iconName: "media"
            label: details.controller.mediaArtist() + " — " + details.controller.mediaTitle()
            leading: true
            labelMaximumWidth: Math.max(0, width - Design.compactIconSize - Design.compactItemSpacing)
            filled: false
            horizontalPadding: 0
        }

        Rectangle {
            visible: details.hasStatus && (details.hasTime || details.mediaShown || details.items.workspaces)
            width: parent.width
            height: 1
            color: details.theme.colors.mutedForeground
            opacity: .25
        }

        CompactBarItem {
            visible: details.items.network
            width: parent.width
            theme: details.theme
            iconName: details.controller.networkIconName()
            iconSize: Design.compactConnectivityIconSize
            labelSize: Design.compactConnectivityTextSize
            label: details.controller.networkLabel()
            leading: true
            labelMaximumWidth: Math.max(0, width - Design.compactConnectivityIconSize - Design.compactItemSpacing)
            filled: false
            horizontalPadding: 0
        }

        CompactBarItem {
            visible: details.items.bluetooth && details.controller.system.bluetooth.available
            width: parent.width
            theme: details.theme
            iconName: details.controller.bluetoothIconName()
            iconSize: Design.compactConnectivityIconSize
            labelSize: Design.compactConnectivityTextSize
            label: details.controller.bluetoothExpandedText()
            leading: true
            labelMaximumWidth: Math.max(0, width - Design.compactConnectivityIconSize - Design.compactItemSpacing)
            filled: false
            horizontalPadding: 0
        }

        BatteryStatus {
            visible: details.items.battery && details.controller.system.battery.available
            width: parent.width
            theme: details.theme
            controller: details.controller
            showPercentage: true
            leading: true
            filled: false
            horizontalPadding: 0
        }
    }
}
