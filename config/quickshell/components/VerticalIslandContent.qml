import QtQuick
import ".."

Item {
    id: bar
    required property var shellScreen
    required property var controller
    required property var theme
    required property var notifications
    property bool expanded: false
    readonly property var items: controller.barItems
    readonly property int sidePadding: Design.spacingSm
    readonly property int rowWidth: width - sidePadding * 2
    readonly property int itemSpacing: Design.compactItemSpacing

    Column {
        id: topGroup
        anchors.top: parent.top
        anchors.topMargin: Design.spacingMd
        anchors.horizontalCenter: parent.horizontalCenter
        width: bar.rowWidth
        spacing: bar.itemSpacing

        WorkspaceStrip {
            visible: bar.items.workspaces
            x: bar.expanded ? Design.compactPlainPadding : Math.round((parent.width - width) / 2)
            shellScreen: bar.shellScreen
            theme: bar.theme
            vertical: !bar.expanded
        }

        CompactBarItem {
            visible: bar.items.media && bar.controller.mediaAvailable()
            width: parent.width
            theme: bar.theme
            iconName: "media"
            label: bar.controller.mediaArtist() + " — " + bar.controller.mediaTitle()
            iconOnly: !bar.expanded
            leading: bar.expanded
            labelMaximumWidth: Math.max(0, width - Design.compactIconSize - Design.compactItemSpacing - horizontalPadding * 2)
            filled: false
            horizontalPadding: Design.compactPlainPadding
        }
    }

    Column {
        id: centerGroup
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
                text: bar.expanded ? bar.controller.formattedDate("HH:mm") : bar.controller.formattedDate("HH")
                color: bar.theme.colors.foreground
                font.family: Design.fontFamily
                font.pixelSize: bar.expanded ? Design.fontSizeLg : Design.compactTextSize
                font.weight: Design.fontWeightSemibold
                horizontalAlignment: bar.expanded ? Text.AlignLeft : Text.AlignHCenter
                leftPadding: bar.expanded ? Design.compactPlainPadding : 0
            }

            Text {
                width: parent.width
                text: bar.expanded ? bar.controller.formattedDate("ddd, dd MMM") : bar.controller.formattedDate("mm")
                color: bar.expanded ? bar.theme.colors.mutedForeground : bar.theme.colors.foreground
                font.family: Design.fontFamily
                font.pixelSize: bar.expanded ? Design.fontSizeXs : Design.compactTextSize
                font.weight: bar.expanded ? Design.fontWeightMedium : Design.fontWeightSemibold
                horizontalAlignment: bar.expanded ? Text.AlignLeft : Text.AlignHCenter
                leftPadding: bar.expanded ? Design.compactPlainPadding : 0
            }
        }

        CompactBarItem {
            visible: bar.items.weather && bar.controller.weather.temperature !== null
            width: parent.width
            theme: bar.theme
            iconName: bar.controller.weatherIconName(bar.controller.weather.weatherCode)
            label: Math.round(Design.safeNumber(bar.controller.weather.temperature, 0)) + "°"
            iconOnly: !bar.expanded
            leading: bar.expanded
            filled: false
            horizontalPadding: Design.compactPlainPadding
        }
    }

    Column {
        id: bottomGroup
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
            labelSize: Design.compactConnectivityTextSize
            label: bar.controller.networkLabel()
            iconOnly: !bar.expanded
            leading: bar.expanded
            labelMaximumWidth: Math.max(0, width - Design.compactConnectivityIconSize - Design.compactItemSpacing - horizontalPadding * 2)
            filled: false
            horizontalPadding: Design.compactPlainPadding
        }

        CompactBarItem {
            visible: bar.items.bluetooth && bar.controller.system.bluetooth.available
            width: parent.width
            theme: bar.theme
            iconName: bar.controller.bluetoothIconName()
            iconSize: Design.compactConnectivityIconSize
            labelSize: Design.compactConnectivityTextSize
            label: bar.controller.bluetoothExpandedText()
            iconOnly: !bar.expanded
            leading: bar.expanded
            labelMaximumWidth: Math.max(0, width - Design.compactConnectivityIconSize - Design.compactItemSpacing - horizontalPadding * 2)
            filled: false
            horizontalPadding: Design.compactPlainPadding
        }

        BatteryStatus {
            visible: bar.items.battery && bar.controller.system.battery.available
            width: parent.width
            theme: bar.theme
            controller: bar.controller
            showPercentage: bar.expanded
            leading: bar.expanded
            filled: false
            horizontalPadding: Design.compactPlainPadding
        }
    }
}
