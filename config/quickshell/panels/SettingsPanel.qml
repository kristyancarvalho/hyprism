import QtQuick
import QtQuick.Layouts
import "../components"
import ".."

FocusScope {
    id: panel
    required property var controller
    required property var theme
    property string feedback: ""
    readonly property var schedule: controller.config.appearance.schedule || ({})
    readonly property int appearanceIndex: schedule.enabled ? 0 : controller.lightTheme ? 1 : 2
    readonly property bool vertical: controller.barVertical
    readonly property var barItemEntries: [
        { name: "workspaces", label: I18n.tr("settings.itemWorkspaces"), icon: "layout" },
        { name: "media", label: I18n.tr("settings.itemMedia"), icon: "media" },
        { name: "clock", label: I18n.tr("settings.itemClock"), icon: "calendar" },
        { name: "weather", label: I18n.tr("settings.itemWeather"), icon: "weatherClear" },
        { name: "network", label: I18n.tr("settings.itemNetwork"), icon: "wifiStrong" },
        { name: "bluetooth", label: I18n.tr("settings.itemBluetooth"), icon: "bluetooth" },
        { name: "battery", label: I18n.tr("settings.itemBattery"), icon: "battery4" }
    ]
    readonly property var widgetEntries: [
        { name: "clock", label: I18n.tr("settings.widgetClock"), icon: "calendar" },
        { name: "weather", label: I18n.tr("settings.widgetWeather"), icon: "weatherClear" },
        { name: "media", label: I18n.tr("settings.widgetMedia"), icon: "media" },
        { name: "system", label: I18n.tr("widgets.system"), icon: "performance" },
        { name: "network", label: I18n.tr("widgets.network"), icon: "networkSpeed" },
        { name: "storage", label: I18n.tr("widgets.storage"), icon: "storage" },
        { name: "sensors", label: I18n.tr("widgets.sensors"), icon: "temperature" },
        { name: "uptime", label: I18n.tr("widgets.uptime"), icon: "uptime" },
        { name: "services", label: I18n.tr("widgets.services"), icon: "services" },
        { name: "tasks", label: I18n.tr("widgets.tasks"), icon: "tasks" },
        { name: "processes", label: I18n.tr("widgets.processes"), icon: "processes" }
    ]

    function validTime(value) {
        const match = /^(\d{2}):(\d{2})$/.exec(value)
        return match && Number(match[1]) < 24 && Number(match[2]) < 60
    }

    function saveSchedule() {
        feedback = ""
        if (!validTime(lightStart.text) || !validTime(darkStart.text)) {
            feedback = I18n.tr("settings.invalidTime")
            return
        }
        if (lightStart.text === darkStart.text) {
            feedback = I18n.tr("settings.sameTime")
            return
        }
        controller.setThemeSchedule(lightStart.text, darkStart.text, true)
        feedback = I18n.tr("settings.saved")
    }

    function takeInitialFocus() {
        appearance.forceActiveFocus(Qt.ShortcutFocusReason)
    }

    function initialFocusReady() {
        return appearance.activeFocus || palette.activeFocus || temperature.activeFocus || opacity.activeFocus || corners.activeFocus || blur.activeFocus || layout.activeFocus || resetButton.activeFocus || barEdge.activeFocus || barAlign.activeFocus || barWidth.activeFocus || barHeight.activeFocus || barFill.activeFocus || barResetButton.activeFocus || allWidgets.activeFocus || lightStart.inputActiveFocus || darkStart.inputActiveFocus
    }

    focus: true
    Keys.onEscapePressed: event => {
        controller.close()
        event.accepted = true
    }

    Flickable {
        id: scroller
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.implicitHeight + Design.spacingLg * 2
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ColumnLayout {
            id: content
            x: Design.spacingLg
            y: Design.spacingLg
            width: scroller.width - Design.spacingLg * 2
            spacing: Design.spacingSm

            RowLayout {
                Layout.fillWidth: true
                spacing: Design.spacingSm

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Design.spacingXs

                    Text {
                        Layout.fillWidth: true
                        text: I18n.tr("settings.title")
                        color: panel.theme.colors.foreground
                        font.family: Design.fontFamily
                        font.pixelSize: Design.fontSizeLg
                        font.weight: Design.fontWeightSemibold
                    }

                    Text {
                        Layout.fillWidth: true
                        text: I18n.tr("settings.description")
                        color: panel.theme.colors.mutedForeground
                        font.family: Design.fontFamily
                        font.pixelSize: Design.fontSizeSm
                    }
                }

                ShellButton {
                    theme: panel.theme
                    iconName: "close"
                    compact: true
                    onClicked: panel.controller.close()
                }
            }

            Text {
                Layout.fillWidth: true
                text: I18n.tr("settings.sectionTheme")
                color: panel.theme.colors.foreground
                font.family: Design.fontFamily
                font.pixelSize: Design.fontSizeMd
                font.weight: Design.fontWeightSemibold
            }

            AppearanceChoice {
                id: appearance
                Layout.fillWidth: true
                theme: panel.theme
                label: I18n.tr("settings.appearance")
                iconName: "lightTheme"
                options: [I18n.tr("settings.auto"), I18n.tr("settings.light"), I18n.tr("settings.dark")]
                value: panel.appearanceIndex
                onChanged: value => panel.controller.setAppearanceMode(["auto", "light", "dark"][value])
            }

            RowLayout {
                Layout.fillWidth: true
                visible: panel.schedule.enabled === true
                enabled: visible
                spacing: Design.spacingSm

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Design.spacingXs

                    Text {
                        text: I18n.tr("settings.lightStart")
                        color: panel.theme.colors.mutedForeground
                        font.family: Design.fontFamily
                        font.pixelSize: Design.fontSizeXs
                    }

                    SearchField {
                        id: lightStart
                        Layout.fillWidth: true
                        theme: panel.theme
                        text: Design.safeText(panel.schedule.lightStart, "07:00")
                        iconName: "lightTheme"
                        placeholderText: "07:00"
                        clearButtonEnabled: false
                        tabTarget: darkStart
                        backtabTarget: appearance
                        onKeyPressed: event => {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                panel.saveSchedule()
                                event.accepted = true
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Design.spacingXs

                    Text {
                        text: I18n.tr("settings.darkStart")
                        color: panel.theme.colors.mutedForeground
                        font.family: Design.fontFamily
                        font.pixelSize: Design.fontSizeXs
                    }

                    SearchField {
                        id: darkStart
                        Layout.fillWidth: true
                        theme: panel.theme
                        text: Design.safeText(panel.schedule.darkStart, "18:00")
                        iconName: "night"
                        placeholderText: "18:00"
                        clearButtonEnabled: false
                        tabTarget: saveButton
                        backtabTarget: lightStart
                        onKeyPressed: event => {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                panel.saveSchedule()
                                event.accepted = true
                            }
                        }
                    }
                }

                ShellButton {
                    id: saveButton
                    Layout.alignment: Qt.AlignBottom
                    theme: panel.theme
                    text: I18n.tr("settings.save")
                    compact: true
                    iconName: "check"
                    onClicked: panel.saveSchedule()
                }
            }

            Text {
                Layout.fillWidth: true
                visible: panel.schedule.enabled && panel.feedback.length > 0
                text: panel.feedback
                color: panel.feedback === I18n.tr("settings.saved") ? panel.theme.colors.accent : panel.theme.colors.error
                font.family: Design.fontFamily
                font.pixelSize: Design.fontSizeXs
                elide: Text.ElideRight
            }

            PaletteChoice {
                id: palette
                Layout.fillWidth: true
                theme: panel.theme
                label: I18n.tr("settings.palette")
                status: panel.controller.appliedThemePalette !== panel.controller.themePalette ? I18n.tr("settings.applying") : ""
                options: panel.controller.themePalettes
                catalog: panel.controller.paletteCatalog
                variant: panel.controller.lightTheme ? "light" : "dark"
                value: panel.controller.themePalette
                onChanged: value => panel.controller.setThemePalette(value)
            }

            DiscreteLevelPill {
                id: temperature
                Layout.fillWidth: true
                enabled: panel.controller.themePalette === "wallpaper"
                opacity: enabled ? 1 : .45
                theme: panel.theme
                label: I18n.tr("settings.whiteTemperature")
                iconName: "whiteTemperature"
                options: [I18n.tr("settings.temperatureNeutral"), I18n.tr("settings.temperatureSoft"), I18n.tr("settings.temperatureWarm"), I18n.tr("settings.temperatureAmber")]
                value: panel.controller.whiteTemperature
                onChanged: value => panel.controller.setWhiteTemperature(value)
            }

            DiscreteLevelPill {
                id: opacity
                Layout.fillWidth: true
                theme: panel.theme
                label: I18n.tr("settings.surfaceOpacity")
                iconName: "brightness"
                options: [I18n.tr("settings.opacitySolid"), I18n.tr("settings.opacitySoft"), I18n.tr("settings.opacityGlass"), I18n.tr("settings.opacityAiry")]
                value: panel.controller.surfaceOpacityIndex
                onChanged: value => panel.controller.setSurfaceOpacityPreset(value)
            }

            DiscreteLevelPill {
                id: corners
                Layout.fillWidth: true
                theme: panel.theme
                label: I18n.tr("settings.cornerRadius")
                iconName: "settings"
                options: [I18n.tr("settings.radiusSharp"), I18n.tr("settings.radiusDefault"), I18n.tr("settings.radiusSoft"), I18n.tr("settings.radiusRound")]
                value: panel.controller.cornerRadiusPreset
                onChanged: value => panel.controller.setCornerRadiusPreset(value)
            }

            DiscreteLevelPill {
                id: blur
                Layout.fillWidth: true
                theme: panel.theme
                label: I18n.tr("settings.blur")
                iconName: "brightness"
                options: [I18n.tr("settings.blurOff"), I18n.tr("settings.blurSoft"), I18n.tr("settings.blurDefault"), I18n.tr("settings.blurStrong")]
                value: panel.controller.blurPreset
                onChanged: value => panel.controller.setBlurPreset(value)
            }

            AppearanceChoice {
                id: layout
                Layout.fillWidth: true
                theme: panel.theme
                label: I18n.tr("settings.layout")
                iconName: "layout"
                options: [I18n.tr("settings.layoutScrolling"), I18n.tr("settings.layoutDwindle")]
                value: Math.max(0, panel.controller.normalLayouts.indexOf(panel.controller.normalLayout))
                onChanged: value => panel.controller.setNormalLayout(panel.controller.normalLayouts[value])
            }

            ShellButton {
                id: resetButton
                Layout.fillWidth: true
                theme: panel.theme
                text: I18n.tr("settings.reset")
                iconName: "refresh"
                onClicked: panel.controller.resetThemeSettings()
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: Design.spacingMd
                text: I18n.tr("settings.sectionBar")
                color: panel.theme.colors.foreground
                font.family: Design.fontFamily
                font.pixelSize: Design.fontSizeMd
                font.weight: Design.fontWeightSemibold
            }

            AppearanceChoice {
                id: barEdge
                Layout.fillWidth: true
                theme: panel.theme
                label: I18n.tr("settings.barPosition")
                iconName: "layout"
                options: [I18n.tr("settings.edgeTop"), I18n.tr("settings.edgeBottom"), I18n.tr("settings.edgeLeft"), I18n.tr("settings.edgeRight")]
                value: Math.max(0, Design.barEdges.indexOf(panel.controller.barEdge))
                onChanged: value => panel.controller.setBarEdge(Design.barEdges[value])
            }

            AppearanceChoice {
                id: barAlign
                Layout.fillWidth: true
                theme: panel.theme
                label: I18n.tr("settings.barAlignment")
                iconName: "layout"
                options: [I18n.tr("settings.alignStart"), I18n.tr("settings.alignCenter"), I18n.tr("settings.alignEnd")]
                value: Math.max(0, Design.barAlignments.indexOf(panel.controller.barAlign))
                onChanged: value => panel.controller.setBarAlign(Design.barAlignments[value])
            }

            DiscreteLevelPill {
                id: barWidth
                Layout.fillWidth: true
                enabled: panel.vertical || !panel.controller.barFill
                opacity: enabled ? 1 : .45
                theme: panel.theme
                label: I18n.tr("settings.barWidth")
                iconName: "layout"
                options: panel.vertical ? [I18n.tr("settings.thicknessSlim"), I18n.tr("settings.thicknessDefault"), I18n.tr("settings.thicknessTall"), I18n.tr("settings.thicknessTallest")] : [I18n.tr("settings.lengthShort"), I18n.tr("settings.lengthDefault"), I18n.tr("settings.lengthLong"), I18n.tr("settings.lengthLongest")]
                value: panel.vertical ? panel.controller.bar.thicknessPreset : panel.controller.bar.lengthPreset
                onChanged: value => panel.vertical ? panel.controller.setBarThickness(value) : panel.controller.setBarLength(value)
            }

            DiscreteLevelPill {
                id: barHeight
                Layout.fillWidth: true
                enabled: !panel.vertical || !panel.controller.barFill
                opacity: enabled ? 1 : .45
                theme: panel.theme
                label: I18n.tr("settings.barHeight")
                iconName: "layout"
                options: panel.vertical ? [I18n.tr("settings.lengthShort"), I18n.tr("settings.lengthDefault"), I18n.tr("settings.lengthLong"), I18n.tr("settings.lengthLongest")] : [I18n.tr("settings.thicknessSlim"), I18n.tr("settings.thicknessDefault"), I18n.tr("settings.thicknessTall"), I18n.tr("settings.thicknessTallest")]
                value: panel.vertical ? panel.controller.bar.lengthPreset : panel.controller.bar.thicknessPreset
                onChanged: value => panel.vertical ? panel.controller.setBarLength(value) : panel.controller.setBarThickness(value)
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Design.spacingSm
                rowSpacing: Design.spacingSm

                ActionButton {
                    id: barFill
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    theme: panel.theme
                    label: I18n.tr("settings.barFill")
                    iconName: "layout"
                    active: panel.controller.barFill
                    onClicked: panel.controller.setBarFill(!panel.controller.barFill)
                }

                Repeater {
                    model: panel.barItemEntries

                    ActionButton {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 56
                        theme: panel.theme
                        label: modelData.label
                        iconName: modelData.icon
                        active: panel.controller.barItems[modelData.name]
                        available: modelData.name !== "battery" || panel.controller.system.battery.available
                        onClicked: panel.controller.setBarItem(modelData.name, !panel.controller.barItems[modelData.name])
                    }
                }
            }

            ShellButton {
                id: barResetButton
                Layout.fillWidth: true
                theme: panel.theme
                text: I18n.tr("settings.barReset")
                iconName: "refresh"
                onClicked: panel.controller.resetBar()
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: Design.spacingMd
                text: I18n.tr("settings.sectionWidgets")
                color: panel.theme.colors.foreground
                font.family: Design.fontFamily
                font.pixelSize: Design.fontSizeMd
                font.weight: Design.fontWeightSemibold
            }

            ActionButton {
                id: allWidgets
                Layout.fillWidth: true
                Layout.preferredHeight: 56
                theme: panel.theme
                label: I18n.tr("settings.widgetsAll")
                iconName: "layout"
                active: panel.controller.allWidgetsEnabled
                onClicked: panel.controller.setAllWidgets(!panel.controller.allWidgetsEnabled)
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Design.spacingSm
                rowSpacing: Design.spacingSm

                Repeater {
                    model: panel.widgetEntries

                    ActionButton {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 56
                        theme: panel.theme
                        label: modelData.label
                        iconName: modelData.icon
                        active: panel.controller.widgetEnabled(modelData.name)
                        onClicked: panel.controller.setWidgetEnabled(modelData.name, !panel.controller.widgetEnabled(modelData.name))
                    }
                }
            }
        }
    }
}
