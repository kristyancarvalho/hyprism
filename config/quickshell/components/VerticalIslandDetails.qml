import QtQuick
import QtQuick.Layouts
import ".."

Item {
    id: details
    required property var shellScreen
    required property var controller
    required property var theme
    required property var notifications
    readonly property var items: controller.barItems
    readonly property bool zoned: controller.barFill
    readonly property bool mediaShown: items.media && controller.mediaPlaying()
    readonly property bool weatherShown: items.weather && controller.weather.temperature !== null
    readonly property bool hasTime: items.clock || weatherShown
    readonly property bool hasTop: items.workspaces || mediaShown
    readonly property bool hasStatus: items.network || items.bluetooth && controller.system.bluetooth.available || items.battery && controller.system.battery.available

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Design.spacingMd
        anchors.rightMargin: Design.spacingMd
        anchors.topMargin: Design.spacingLg
        anchors.bottomMargin: Design.spacingLg
        spacing: Design.spacingSm

        Item {
            Layout.fillHeight: true
            visible: !details.zoned
        }

        WorkspaceStrip {
            visible: details.items.workspaces
            Layout.alignment: Qt.AlignLeft
            shellScreen: details.shellScreen
            theme: details.theme
        }

        CompactBarItem {
            visible: details.mediaShown
            Layout.fillWidth: true
            theme: details.theme
            iconName: "media"
            label: details.controller.mediaArtist() + " — " + details.controller.mediaTitle()
            leading: true
            labelMaximumWidth: Math.max(0, width - Design.compactIconSize - Design.compactItemSpacing)
            filled: false
            horizontalPadding: 0
        }

        Rectangle {
            visible: !details.zoned && details.hasTop && (details.hasTime || details.hasStatus || details.controller.recording)
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: details.theme.colors.mutedForeground
            opacity: .25
        }

        Item {
            Layout.fillHeight: true
            visible: details.zoned
        }

        Row {
            visible: details.controller.recording
            Layout.preferredHeight: Design.compactItemHeight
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
            Layout.fillWidth: true
            theme: details.theme
            notifications: details.notifications
        }

        Item {
            visible: details.hasTime
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(timeColumn.visible ? timeColumn.height : 0, Design.compactItemHeight)

            Column {
                id: timeColumn
                visible: details.items.clock
                anchors.verticalCenter: parent.verticalCenter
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
                visible: details.weatherShown
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                theme: details.theme
                iconName: details.controller.weatherIconName(details.controller.weather.weatherCode)
                label: Math.round(Design.safeNumber(details.controller.weather.temperature, 0)) + "°"
                filled: false
                horizontalPadding: 0
            }
        }

        Item {
            Layout.fillHeight: true
            visible: details.zoned
        }

        Rectangle {
            visible: !details.zoned && details.hasStatus && (details.hasTop || details.hasTime || details.controller.recording)
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: details.theme.colors.mutedForeground
            opacity: .25
        }

        CompactBarItem {
            visible: details.items.network
            Layout.fillWidth: true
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
            Layout.fillWidth: true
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
            Layout.fillWidth: true
            theme: details.theme
            controller: details.controller
            showPercentage: true
            leading: true
            filled: false
            horizontalPadding: 0
        }

        Item {
            Layout.fillHeight: true
            visible: !details.zoned
        }
    }
}
