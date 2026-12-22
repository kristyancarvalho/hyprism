import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import ".."

Item {
    id: panel
    required property var controller
    required property var theme
    required property var notificationServer
    property int selectedAction: 0
    property int pendingBrightnessValue: 0
    readonly property int availablePillCount: (volumeControl.available ? 1 : 0) + (microphoneControl.available ? 1 : 0) + (brightnessControl.available ? 1 : 0)
    readonly property int quickActionCount: 6

    function command(text) {
        controller.run(["sh", "-lc", text])
    }

    function setVolume(value) {
        command("wpctl set-volume @DEFAULT_AUDIO_SINK@ " + value / 100)
        controller.showOsd("Volume", value + "%")
    }

    function setBrightness(value) {
        pendingBrightnessValue = Math.round(Design.clamp(value, 0, 100))
        brightnessDebounce.restart()
    }

    function controls() {
        const items = [networkAction, bluetoothAction, nightAction, saverAction, dndAction, themeAction]
        if (volumeControl.available) items.push(volumeControl)
        if (microphoneControl.available) items.push(microphoneControl)
        if (brightnessControl.available) items.push(brightnessControl)
        return items
    }

    function focusAction(index, keyboard) {
        const items = controls()
        selectedAction = navigation.clamp(index, items.length)
        const target = items[selectedAction]
        if (!target) return
        if (target.takeFocus) target.takeFocus(keyboard === true)
        else {
            if (target.keyboardFocusVisible !== undefined) target.keyboardFocusVisible = keyboard === true
            target.forceActiveFocus()
        }
    }

    function takeInitialFocus() {
        const items = controls()
        for (let i = 0; i < items.length; i++) {
            if (items[i].available !== false) {
                focusAction(i)
                return
            }
        }
        forceActiveFocus()
    }

    function initialFocusReady() {
        const items = controls()
        for (let index = 0; index < items.length; index++) {
            if (items[index].activeFocus || items[index].controlFocused) return true
        }
        return activeFocus
    }

    focus: true
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            controller.close()
            event.accepted = true
        } else if (event.key === Qt.Key_Left && selectedAction < quickActionCount) {
            focusAction(navigation.grid(selectedAction, -1, 0, 2, quickActionCount), true)
            event.accepted = true
        } else if (event.key === Qt.Key_Right && selectedAction < quickActionCount) {
            focusAction(navigation.grid(selectedAction, 1, 0, 2, quickActionCount), true)
            event.accepted = true
        } else if (event.key === Qt.Key_Up) {
            focusAction(selectedAction < quickActionCount ? navigation.grid(selectedAction, 0, -1, 2, quickActionCount) : selectedAction - 1, true)
            event.accepted = true
        } else if (event.key === Qt.Key_Down) {
            focusAction(selectedAction < quickActionCount - 2 ? selectedAction + 2 : selectedAction < quickActionCount ? quickActionCount : selectedAction + 1, true)
            event.accepted = true
        }
    }

    Navigation { id: navigation }

    Timer {
        id: brightnessDebounce
        interval: 240
        onTriggered: controller.run([panel.controller.rootDir + "/scripts/system/action", "brightness-set", String(panel.pendingBrightnessValue)])
    }

    Flickable {
        id: viewport
        anchors.fill: parent
        anchors.margins: 18
        contentHeight: body.implicitHeight
        clip: true

        Column {
            id: body
            width: parent.width
            spacing: 12

            RowLayout {
                width: parent.width
                spacing: Design.spacingMd

                Text {
                    text: controller.formattedDate("HH:mm")
                    color: panel.theme.colors.foreground
                    font.family: Design.fontFamily
                    font.pixelSize: Design.fontSizeLg
                    font.weight: Design.fontWeightSemibold
                }

                Text {
                    Layout.fillWidth: true
                    text: controller.formattedDate("dddd · dd MMMM")
                    color: panel.theme.colors.mutedForeground
                    font.family: Design.fontFamily
                    font.pixelSize: Design.fontSizeSm
                    font.weight: Design.fontWeightMedium
                    elide: Text.ElideRight
                }

                BatteryStatus {
                    Layout.preferredWidth: implicitWidth
                    theme: panel.theme
                    controller: panel.controller
                    showPercentage: true
                    filled: true
                }

                CompactBarItem {
                    id: settingsButton
                    Layout.preferredWidth: Math.max(36, implicitWidth)
                    theme: panel.theme
                    iconName: "settings"
                    iconOnly: true
                    clickable: true
                    activeFocusOnTab: true
                    Accessible.name: I18n.tr("hub.settings")
                    onClicked: controller.openSettings(controller.targetScreenName)
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            settingsButton.clicked()
                            event.accepted = true
                        }
                    }
                }

                CompactBarItem {
                    id: power
                    Layout.preferredWidth: Math.max(36, implicitWidth)
                    theme: panel.theme
                    iconName: "power"
                    iconOnly: true
                    clickable: true
                    activeFocusOnTab: true
                    Accessible.name: I18n.tr("hub.power")
                    onClicked: controller.openPowerMenu(controller.targetScreenName)
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            power.clicked()
                            event.accepted = true
                        }
                    }
                }
            }

            Grid {
                width: parent.width
                columns: 2
                spacing: 8

                SplitActionButton {
                    id: networkAction
                    width: (parent.width - 8) / 2
                    theme: panel.theme
                    label: controller.networkLabel()
                    iconName: controller.networkIconName()
                    active: controller.system.network.wifiEnabled
                    available: controller.system.network.available
                    toggleAvailable: controller.system.network.wifiAvailable
                    pending: controller.pendingWifi
                    onFocusEntered: panel.selectedAction = 0
                    onPrimaryClicked: controller.toggleWifi()
                    onDetailClicked: controller.openNetwork(controller.targetScreenName)
                }

                SplitActionButton {
                    id: bluetoothAction
                    width: (parent.width - 8) / 2
                    theme: panel.theme
                    label: !controller.system.bluetooth.available ? I18n.tr("bluetooth.unavailable") : controller.system.bluetooth.connected ? I18n.tr("bluetooth.connected") : controller.system.bluetooth.powered ? I18n.tr("bluetooth.on") : I18n.tr("bluetooth.off")
                    iconName: controller.bluetoothIconName()
                    active: controller.system.bluetooth.powered
                    available: controller.system.bluetooth.available
                    pending: controller.pendingBluetooth
                    onFocusEntered: panel.selectedAction = 1
                    onPrimaryClicked: controller.toggleBluetooth()
                    onDetailClicked: controller.openBluetooth(controller.targetScreenName)
                }

                ActionButton {
                    id: nightAction
                    width: (parent.width - 8) / 2
                    theme: panel.theme
                    label: controller.system.nightMode.available ? I18n.tr("hub.nightMode") : I18n.tr("hub.nightModeUnavailable")
                    iconName: "night"
                    active: controller.nightMode
                    available: controller.system.nightMode.available
                    pending: controller.pendingNightMode
                    onActiveFocusChanged: if (activeFocus) panel.selectedAction = 2
                    onClicked: controller.toggleNightMode()
                }

                ActionButton {
                    id: saverAction
                    width: (parent.width - 8) / 2
                    theme: panel.theme
                    label: I18n.tr("hub.powerSaver")
                    iconName: "powerSaver"
                    active: controller.powerSaver
                    onActiveFocusChanged: if (activeFocus) panel.selectedAction = 3
                    onClicked: controller.togglePowerSaver()
                }

                ActionButton {
                    id: dndAction
                    width: (parent.width - 8) / 2
                    theme: panel.theme
                    label: I18n.tr("hub.doNotDisturb")
                    iconName: panel.notificationServer.doNotDisturb ? "notificationOff" : "notification"
                    active: panel.notificationServer.doNotDisturb
                    onActiveFocusChanged: if (activeFocus) panel.selectedAction = 4
                    onClicked: panel.notificationServer.toggleDoNotDisturb()
                }

                SplitActionButton {
                    id: themeAction
                    width: (parent.width - 8) / 2
                    theme: panel.theme
                    label: I18n.tr("hub.lightTheme")
                    iconName: "lightTheme"
                    active: controller.lightTheme
                    onFocusEntered: panel.selectedAction = 5
                    onPrimaryClicked: controller.toggleLightTheme()
                    onDetailClicked: controller.openSettings(controller.targetScreenName)
                }
            }

            Row {
                width: parent.width
                height: panel.availablePillCount > 0 ? 52 + Design.hubPillSectionSpacing : 0
                visible: panel.availablePillCount > 0
                spacing: Design.spacingSm

                LevelPill {
                    id: volumeControl
                    width: (parent.width - Math.max(0, panel.availablePillCount - 1) * parent.spacing) / Math.max(1, panel.availablePillCount)
                    theme: panel.theme
                    label: I18n.tr("hub.volume")
                    iconName: controller.volumeIconName()
                    value: controller.system.audio.percent
                    available: controller.system.audio.available
                    muted: controller.system.audio.muted
                    muteable: true
                    onFocusEntered: panel.selectedAction = panel.controls().indexOf(volumeControl)
                    onChanged: value => panel.setVolume(value)
                    onMuteClicked: panel.command("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
                }

                LevelPill {
                    id: microphoneControl
                    width: (parent.width - Math.max(0, panel.availablePillCount - 1) * parent.spacing) / Math.max(1, panel.availablePillCount)
                    theme: panel.theme
                    label: I18n.tr("hub.microphone")
                    iconName: controller.microphoneIconName()
                    value: controller.system.microphone.percent
                    available: controller.system.microphone.available
                    muted: controller.system.microphone.muted
                    muteable: true
                    onFocusEntered: panel.selectedAction = panel.controls().indexOf(microphoneControl)
                    onChanged: value => panel.command("wpctl set-volume @DEFAULT_AUDIO_SOURCE@ " + value / 100)
                    onMuteClicked: panel.command("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle")
                }

                LevelPill {
                    id: brightnessControl
                    width: (parent.width - Math.max(0, panel.availablePillCount - 1) * parent.spacing) / Math.max(1, panel.availablePillCount)
                    theme: panel.theme
                    label: I18n.tr("hub.brightness")
                    iconName: "brightness"
                    value: controller.system.brightness.percent
                    available: controller.system.brightness.available
                    onFocusEntered: panel.selectedAction = panel.controls().indexOf(brightnessControl)
                    onChanged: value => panel.setBrightness(value)
                }
            }

            Rectangle {
                width: parent.width
                height: controller.recording ? 54 : 0
                visible: controller.recording
                radius: Design.radiusSm
                color: panel.theme.colors.surfaceVariant

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Design.spacingSm
                    spacing: Design.spacingSm

                    Rectangle {
                        Layout.preferredWidth: 7
                        Layout.preferredHeight: 7
                        radius: 3.5
                        color: panel.theme.colors.error
                    }

                    Text {
                        Layout.fillWidth: true
                        text: controller.recordingElapsedText()
                        color: panel.theme.colors.foreground
                        font.family: Design.fontFamily
                        font.pixelSize: Design.fontSizeSm
                        font.weight: Design.fontWeightSemibold
                    }

                    ShellButton {
                        id: stopRecordingButton
                        theme: panel.theme
                        text: I18n.tr("common.stop")
                        iconName: "close"
                        compact: true
                        warning: true
                        onClicked: controller.stopRecording()
                    }
                }
            }

            MediaStrip {
                width: parent.width
                height: controller.mediaAvailable() ? 64 : 0
                visible: height > 0
                controller: panel.controller
                theme: panel.theme
            }

            Item {
                width: parent.width
                implicitHeight: notificationHeading.implicitHeight + Design.hubNotificationSectionSpacing

                Row {
                    id: notificationHeading
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    spacing: Design.spacingXs

                    StatusIcon { name: "notification"; iconSize: Design.iconSm; color: panel.theme.colors.accent }
                    Text {
                        text: I18n.tr("hub.notifications")
                        color: panel.theme.colors.foreground
                        font.family: Design.fontFamily
                        font.pixelSize: Design.fontSizeMd
                        font.weight: Design.fontWeightSemibold
                    }
                }
            }

            NotificationHistory {
                width: parent.width
                height: notifications.length === 0 ? Math.max(0, viewport.height - y) : implicitHeight
                controller: panel.controller
                theme: panel.theme
                server: panel.notificationServer
            }
        }
    }

    Component.onCompleted: takeInitialFocus()
}
