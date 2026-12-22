import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../components"
import ".."

PanelWindow {
    id: window
    required property var shellScreen
    required property var controller
    required property var theme
    required property var apps
    required property var clipboard
    required property var notifications
    readonly property bool targetScreen: !!shellScreen && controller.targetScreenName === shellScreen.name
    readonly property string localMode: controller.mode === "compact" || !targetScreen ? "compact" : controller.mode
    readonly property bool interactive: localMode !== "compact" && localMode !== "hover"
    readonly property bool fullscreenActive: HyprlandService.monitorHasFullscreen(shellScreen)
    readonly property int availableWidth: shellScreen ? shellScreen.width : 1024
    readonly property int availableHeight: shellScreen ? shellScreen.height : 768
    readonly property string edge: controller.barEdge
    readonly property var barItems: controller.barItems
    readonly property bool mediaShown: barItems.media && controller.mediaAvailable()
    readonly property string align: controller.barAlign
    readonly property bool fill: controller.barFill
    readonly property bool vertical: controller.barVertical
    readonly property int edgeMargin: Design.barMargin(controller.config.shell)
    readonly property int alongMargin: fill ? 0 : edgeMargin
    readonly property int barThickness: Design.barThickness(controller.config.shell)
    readonly property int barLength: Design.barLength(controller.config.shell, vertical ? availableHeight : availableWidth)
    readonly property int safeWidth: vertical ? Math.max(320, availableWidth - edgeMargin - 16) : Math.max(320, availableWidth - 32)
    readonly property int safeHeight: vertical ? Math.max(120, availableHeight - 32) : Math.max(barThickness, availableHeight - edgeMargin - 16)
    readonly property int minimumWidth: vertical ? barThickness : 320
    readonly property int minimumHeight: vertical ? 120 : barThickness
    readonly property int compactWidth: vertical ? barThickness : barLength
    readonly property int compactHeight: vertical ? barLength : barThickness
    readonly property real compactRadius: Design.barRadius(controller.config.shell)
    readonly property bool anchorTop: edge === "top" || vertical && (fill || align === "start")
    readonly property bool anchorBottom: edge === "bottom" || vertical && (fill || align === "end")
    readonly property bool anchorLeft: edge === "left" || !vertical && (fill || align === "start")
    readonly property bool anchorRight: edge === "right" || !vertical && (fill || align === "end")
    readonly property bool glassTop: edge === "top" || vertical && align === "start"
    readonly property bool glassBottom: edge === "bottom" || vertical && align === "end"
    readonly property bool glassLeft: edge === "left" || !vertical && align === "start"
    readonly property bool glassRight: edge === "right" || !vertical && align === "end"
    readonly property int morphDuration: Design.reducedMotion ? 1 : Math.max(1, Math.round(Design.safeNumber(controller.config.shell.animationNormal, Design.animationMorph)))
    readonly property int morphWidthRounded: Math.round(morphWidth)
    readonly property int morphHeightRounded: Math.round(morphHeight)
    readonly property int shadowInset: Math.min(Design.surfaceShadowExtent, edgeMargin)
    readonly property int alongInset: Math.min(Design.surfaceShadowExtent, alongMargin)
    readonly property var desiredGeometry: geometryForMode(localMode)
    property var morphFrom: ({ width: compactWidth, height: compactHeight, radius: compactRadius })
    property var morphTarget: ({ width: compactWidth, height: compactHeight, radius: compactRadius })
    property real morphProgress: 1
    property bool acceptsFocusDismissal: false
    readonly property real morphWidth: Design.clamp(morphFrom.width + (morphTarget.width - morphFrom.width) * morphProgress, minimumWidth, implicitWidth)
    readonly property real morphHeight: Design.clamp(morphFrom.height + (morphTarget.height - morphFrom.height) * morphProgress, minimumHeight, implicitHeight)
    readonly property alias surfaceItem: morphSurface
    readonly property real morphRadius: morphFrom.radius + (morphTarget.radius - morphFrom.radius) * morphProgress

    function detailsHeight() {
        const items = barItems
        const weather = items.weather && controller.weather.temperature !== null
        const hasTime = items.clock || weather
        const media = items.media && controller.mediaPlaying()
        const status = items.network || items.bluetooth && controller.system.bluetooth.available || items.battery && controller.system.battery.available
        const rows = []
        if (items.workspaces) rows.push(Design.workspaceCellSize)
        if (items.workspaces && (hasTime || media || status)) rows.push(1)
        if (controller.recording) rows.push(Design.compactItemHeight)
        if (notifications.doNotDisturb) rows.push(Design.compactItemHeight)
        if (hasTime) rows.push(items.clock ? 40 : Design.compactItemHeight)
        if (media) rows.push(Design.compactItemHeight)
        if (status && (hasTime || media || items.workspaces)) rows.push(1)
        if (items.network) rows.push(Design.compactItemHeight)
        if (items.bluetooth && controller.system.bluetooth.available) rows.push(Design.compactItemHeight)
        if (items.battery && controller.system.battery.available) rows.push(Design.compactItemHeight)
        const content = rows.reduce((sum, row) => sum + row, 0) + Math.max(0, rows.length - 1) * Design.spacingSm
        return Math.max(minimumHeight, Math.round(content + Design.spacingLg * 2))
    }

    function geometryForMode(mode) {
        let width = compactWidth
        let height = compactHeight
        if (mode === "compact") {
            return { width: compactWidth, height: compactHeight, radius: compactRadius }
        } else if (mode === "hover" && vertical) {
            width = Design.barExpandedThickness
            height = fill ? compactHeight : Math.min(compactHeight, detailsHeight())
        } else if (mode === "hover") {
            width = fill ? compactWidth : Math.min(safeWidth, 860)
            height = mediaShown ? 88 : 64
        } else if (mode === "launcher") {
            width = Math.min(safeWidth, vertical ? 440 : 720)
            height = Design.launcherHeight(controller.launcherResultCount)
        } else if (mode === "wallpaper") {
            width = Math.min(safeWidth, vertical ? 520 : 880)
            const columns = width >= 796 ? 4 : width >= 536 ? 3 : 2
            const rows = Math.max(1, Math.ceil(controller.wallpaperResultCount / columns))
            const cellHeight = Math.max(112, Math.min(142, (width - Design.spacingLg * 2) / columns * .66))
            height = Math.min(vertical ? 700 : 560, 132 + rows * cellHeight)
        } else if (mode === "clipboard") {
            width = Math.min(safeWidth, vertical ? 460 : 700)
            height = Math.min(vertical ? 640 : 500, 120 + Math.max(58, controller.clipboardResultHeight))
        } else if (mode === "control") {
            width = Math.min(safeWidth, 600)
            height = 700
        } else if (mode === "network") {
            width = Math.min(safeWidth, 560)
            height = controller.networkResultCount ? Math.min(492, 76 + controller.networkPromptHeight + Design.listContentHeight(controller.networkResultCount, 56, 6, 58)) : 170
        } else if (mode === "bluetooth") {
            width = Math.min(safeWidth, 560)
            height = controller.system.bluetooth.available && controller.system.bluetooth.devices.length ? Math.min(460, 76 + Design.listContentHeight(controller.system.bluetooth.devices.length, 58, 6, 58)) : 170
        } else if (mode === "settings") {
            width = Math.min(safeWidth, 560)
            height = Design.morphSurfaceMaxHeight
        } else if (mode === "power") {
            width = Math.min(safeWidth, vertical ? 280 : 640)
            height = vertical ? 470 : 300
        } else if (mode === "emoji") {
            width = Math.min(safeWidth, vertical ? 400 : Design.emojiPickerWidth)
            const columns = Design.gridColumnCount(width - 2 * Design.spacingLg, Design.emojiCellSize)
            height = Math.min(vertical ? 560 : 360, 90 + Design.gridContentHeight(controller.emojiResultCount, columns, Design.emojiCellSize, Design.emojiCellSize))
        } else if (mode === "switcher") {
            width = Math.min(safeWidth, vertical ? 340 : 920)
            height = vertical ? 88 + Math.min(6, Math.max(1, controller.switcherWindows.count)) * 74 : 220
        } else if (mode === "recordingSelector") {
            width = Math.min(safeWidth, vertical ? 260 : 480)
            height = vertical ? 300 : 184
        }
        const stretched = mode === "hover" && fill
        return {
            width: Math.round(Design.clamp(width, minimumWidth, stretched && !vertical ? availableWidth : Math.min(safeWidth, Design.morphSurfaceMaxWidth))),
            height: Math.round(Design.clamp(height, minimumHeight, stretched && vertical ? availableHeight : Math.min(safeHeight, Design.morphSurfaceMaxHeight))),
            radius: Design.radiusIslandExpanded
        }
    }

    function startMorph(nextGeometry) {
        if (morphAnimation.running && Math.abs(morphTarget.width - nextGeometry.width) < .5 && Math.abs(morphTarget.height - nextGeometry.height) < .5 && Math.abs(morphTarget.radius - nextGeometry.radius) < .1) return
        const currentGeometry = { width: morphWidth, height: morphHeight, radius: morphRadius }
        if (Math.abs(currentGeometry.width - nextGeometry.width) < .5 && Math.abs(currentGeometry.height - nextGeometry.height) < .5 && Math.abs(currentGeometry.radius - nextGeometry.radius) < .1) {
            morphFrom = nextGeometry
            morphTarget = nextGeometry
            morphProgress = 1
            return
        }
        morphAnimation.stop()
        morphFrom = currentGeometry
        morphTarget = nextGeometry
        morphProgress = 0
        morphAnimation.start()
    }

    function focusPanel() {
        if (!interactive || !content.item) return
        if (content.item.takeInitialFocus) content.item.takeInitialFocus()
        else content.item.forceActiveFocus()
        controller.panelFocusReady = content.item.initialFocusReady ? content.item.initialFocusReady() : content.item.activeFocus
    }

    screen: shellScreen
    visible: shellScreen !== null && controller.barVisible && (!fullscreenActive || interactive)
    anchors.top: anchorTop
    anchors.bottom: anchorBottom
    anchors.left: anchorLeft
    anchors.right: anchorRight
    margins.top: anchorTop ? (edge === "top" ? edgeMargin - shadowInset : alongMargin - alongInset) : 0
    margins.bottom: anchorBottom ? (edge === "bottom" ? edgeMargin - shadowInset : alongMargin - alongInset) : 0
    margins.left: anchorLeft ? (edge === "left" ? edgeMargin - shadowInset : alongMargin - alongInset) : 0
    margins.right: anchorRight ? (edge === "right" ? edgeMargin - shadowInset : alongMargin - alongInset) : 0
    implicitWidth: fill && !vertical ? availableWidth : Math.min(safeWidth, Design.morphSurfaceMaxWidth + Design.morphOvershootMargin) + Design.surfaceShadowExtent * 2
    implicitHeight: fill && vertical ? availableHeight : Math.min(safeHeight, Design.morphSurfaceMaxHeight + Design.morphOvershootMargin) + Design.surfaceShadowExtent * 2
    color: "transparent"
    surfaceFormat.opaque: false
    exclusionMode: ExclusionMode.Ignore
    mask: Region { item: morphSurface }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onDesiredGeometryChanged: startMorph(desiredGeometry)

    HyprlandFocusGrab {
        id: focusGrab
        windows: [window]
        onCleared: {
            if (!window.interactive) return
            if (window.acceptsFocusDismissal) controller.close()
            else focusActivation.restart()
        }
    }

    Glass {
        id: morphSurface
        x: window.glassLeft ? (window.edge === "left" ? window.shadowInset : window.alongInset) : window.glassRight ? parent.width - width - (window.edge === "right" ? window.shadowInset : window.alongInset) : Math.round((parent.width - width) / 2)
        y: window.glassTop ? (window.edge === "top" ? window.shadowInset : window.alongInset) : window.glassBottom ? parent.height - height - (window.edge === "bottom" ? window.shadowInset : window.alongInset) : Math.round((parent.height - height) / 2)
        width: Math.round(window.morphWidth)
        height: Math.round(window.morphHeight)
        radius: window.morphRadius
        theme: window.theme
        surfaceOpacity: controller.config.shell.surfaceOpacity
        outlined: false
        z: 1
        clip: true

        HoverHandler {
            id: shellHover
            onHoveredChanged: {
                if (hovered) {
                    hoverClose.stop()
                    if (controller.mode === "compact") hoverOpen.restart()
                } else {
                    hoverOpen.stop()
                    if (window.localMode === "hover") hoverClose.restart()
                }
            }
        }

        TapHandler {
            enabled: window.localMode === "compact" || window.localMode === "hover"
            onPressedChanged: if (pressed) hoverOpen.stop()
            onTapped: controller.openHub(window.shellScreen.name)
        }

        Loader {
            id: content
            anchors.fill: parent
            opacity: 1
            sourceComponent: window.localMode === "launcher" ? launcher : window.localMode === "wallpaper" ? wallpaper : window.localMode === "clipboard" ? clipboardPanel : window.localMode === "control" ? control : window.localMode === "network" ? network : window.localMode === "bluetooth" ? bluetooth : window.localMode === "settings" ? settingsPanel : window.localMode === "power" ? power : window.localMode === "emoji" ? emoji : window.localMode === "switcher" ? switcher : window.localMode === "recordingSelector" ? recordingSelector : window.localMode === "hover" ? (window.vertical ? verticalExpanded : expanded) : (window.vertical ? verticalCompact : compactContent)
            onLoaded: focusTimer.restart()
        }
    }

    NumberAnimation {
        id: morphAnimation
        target: window
        property: "morphProgress"
        from: 0
        to: 1
        duration: window.morphDuration
        easing.type: Design.easingPanelMorph
        easing.overshoot: Design.panelMorphOvershoot
    }

    Timer {
        id: hoverOpen
        interval: Design.animationFast
        onTriggered: if (shellHover.hovered && controller.mode === "compact" && !window.fullscreenActive) controller.openPanel("hover", window.shellScreen.name)
    }

    Timer {
        id: hoverClose
        interval: 240
        onTriggered: if (window.localMode === "hover") controller.close()
    }

    Timer {
        id: focusTimer
        interval: 0
        onTriggered: window.focusPanel()
    }

    Timer {
        id: focusActivation
        interval: 40
        onTriggered: {
            if (!window.interactive) return
            focusGrab.active = true
            window.focusPanel()
        }
    }

    Timer {
        id: focusDismissalReady
        interval: 240
        onTriggered: if (window.interactive) window.acceptsFocusDismissal = true
    }

    Timer {
        id: recordingSurfaceRelease
        interval: 0
        onTriggered: {
            if (!window.interactive && window.targetScreen && controller.recordingSelecting)
                controller.confirmRecordingSurfaceReleased()
        }
    }

    Component.onCompleted: {
        morphFrom = desiredGeometry
        morphTarget = desiredGeometry
        morphProgress = 1
    }

    onFullscreenActiveChanged: if (fullscreenActive && localMode === "hover") controller.close()
    onInteractiveChanged: {
        if (interactive) {
            acceptsFocusDismissal = false
            focusActivation.restart()
            focusDismissalReady.restart()
        } else {
            acceptsFocusDismissal = false
            focusActivation.stop()
            focusDismissalReady.stop()
            focusGrab.active = false
            if (targetScreen && controller.recordingSelecting) recordingSurfaceRelease.restart()
        }
    }

    Component {
        id: compactContent

        CompactIslandContent {
            shellScreen: window.shellScreen
            controller: window.controller
            theme: window.theme
            notifications: window.notifications
        }
    }

    Component {
        id: verticalCompact

        VerticalIslandContent {
            shellScreen: window.shellScreen
            controller: window.controller
            theme: window.theme
            notifications: window.notifications
        }
    }

    Component {
        id: verticalExpanded

        VerticalIslandDetails {
            shellScreen: window.shellScreen
            controller: window.controller
            theme: window.theme
            notifications: window.notifications
        }
    }

    Component {
        id: expanded

        Item {
            anchors.fill: parent

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Design.spacingLg
                anchors.rightMargin: Design.spacingLg
                spacing: Design.spacingSm

            Item {
                Layout.fillWidth: window.fill
                Layout.preferredWidth: window.fill ? 1 : leftWorkspaces.width
                Layout.preferredHeight: 60

                WorkspaceStrip {
                    id: leftWorkspaces
                    visible: window.barItems.workspaces
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    shellScreen: window.shellScreen
                    theme: window.theme
                }
            }

            Item {
                Layout.fillWidth: !window.fill
                Layout.preferredWidth: window.fill ? 410 : -1
                Layout.minimumWidth: 80
                Layout.maximumWidth: 410
                Layout.preferredHeight: 60
                clip: true

                MediaStrip {
                    visible: window.mediaShown && !controller.recording
                    anchors {
                        left: mediaDnd.right
                        right: parent.right
                        top: parent.top
                        bottom: parent.bottom
                        leftMargin: mediaDnd.visible ? Design.compactItemSpacing : 0
                    }
                    controller: window.controller
                    theme: window.theme
                }

                DndIndicator {
                    id: mediaDnd
                    visible: window.mediaShown && !controller.recording && (active || opacity > 0)
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    theme: window.theme
                    notifications: window.notifications
                }

                Row {
                    visible: !window.mediaShown && !controller.recording
                    anchors.centerIn: parent
                    spacing: Design.compactItemSpacing

                    DndIndicator {
                        anchors.verticalCenter: parent.verticalCenter
                        theme: window.theme
                        notifications: window.notifications
                    }

                    Column {
                        visible: window.barItems.clock

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: controller.formattedDate("HH:mm")
                            color: theme.colors.foreground
                            font.family: Design.fontFamily
                            font.pixelSize: Design.fontSizeLg
                            font.weight: Design.fontWeightSemibold
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: controller.formattedDate("ddd, dd MMM")
                            color: theme.colors.mutedForeground
                            font.family: Design.fontFamily
                            font.pixelSize: Design.fontSizeXs
                        }
                    }
                }

                Row {
                    visible: controller.recording
                    anchors.centerIn: parent
                    spacing: Design.spacingSm

                    DndIndicator {
                        anchors.verticalCenter: parent.verticalCenter
                        theme: window.theme
                        notifications: window.notifications
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        color: theme.colors.error
                        width: 7
                        height: 7
                        radius: 3.5
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: controller.recordingElapsedText()
                        color: theme.colors.foreground
                        font.family: Design.fontFamily
                        font.pixelSize: Design.fontSizeSm
                        font.weight: Design.fontWeightSemibold
                    }

                    ShellButton {
                        theme: window.theme
                        text: I18n.tr("common.stop")
                        iconName: "close"
                        compact: true
                        warning: true
                        onClicked: controller.stopRecording()
                    }
                }
            }

            Item {
                Layout.fillWidth: window.fill
                Layout.preferredWidth: window.fill ? 1 : rightGroup.implicitWidth
                Layout.preferredHeight: 60

            RowLayout {
                id: rightGroup
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Design.compactItemSpacing

                CompactBarItem {
                    visible: window.barItems.weather && controller.weather.temperature !== null
                    theme: window.theme
                    iconName: controller.weatherIconName(controller.weather.weatherCode)
                    label: Math.round(Design.safeNumber(controller.weather.temperature, 0)) + "°"
                    iconOnly: window.morphWidth < 720
                    labelMaximumWidth: 48
                    filled: false
                }

                CompactBarItem {
                    visible: window.barItems.network
                    theme: window.theme
                    iconName: controller.networkIconName()
                    iconSize: Design.compactConnectivityIconSize
                    labelSize: Design.compactConnectivityTextSize
                    label: controller.networkLabel()
                    iconOnly: window.morphWidth < 760
                    labelMaximumWidth: 110
                    filled: false
                }

                CompactBarItem {
                    visible: window.barItems.bluetooth && controller.system.bluetooth.available
                    theme: window.theme
                    iconName: controller.bluetoothIconName()
                    iconSize: Design.compactConnectivityIconSize
                    labelSize: Design.compactConnectivityTextSize
                    label: controller.bluetoothExpandedText()
                    iconOnly: window.morphWidth < 840
                    labelMaximumWidth: 130
                    filled: false
                }

                BatteryStatus {
                    visible: window.barItems.battery && controller.system.battery.available
                    theme: window.theme
                    controller: window.controller
                    showPercentage: window.morphWidth >= 800
                    labelMaximumWidth: 105
                    filled: false
                }
            }
            }
            }
        }
    }

    Component { id: launcher; Launcher { controller: window.controller; theme: window.theme } }
    Component { id: wallpaper; WallpaperPicker { controller: window.controller; theme: window.theme; appService: window.apps } }
    Component { id: clipboardPanel; Clipboard { controller: window.controller; theme: window.theme; clipboard: window.clipboard } }
    Component { id: control; ControlCenter { controller: window.controller; theme: window.theme; notificationServer: window.notifications } }
    Component { id: network; NetworkPanel { controller: window.controller; theme: window.theme } }
    Component { id: bluetooth; BluetoothPanel { controller: window.controller; theme: window.theme } }
    Component { id: settingsPanel; SettingsPanel { controller: window.controller; theme: window.theme } }
    Component { id: power; PowerMenu { controller: window.controller; theme: window.theme; vertical: window.vertical } }
    Component { id: emoji; EmojiPicker { controller: window.controller; theme: window.theme } }
    Component { id: switcher; WindowSwitcher { controller: window.controller; theme: window.theme; vertical: window.vertical } }
    Component { id: recordingSelector; RecordingSelector { controller: window.controller; theme: window.theme; vertical: window.vertical } }
}
