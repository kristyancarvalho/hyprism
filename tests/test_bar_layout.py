from pathlib import Path
import re
import unittest


QML_ROOT = Path(__file__).resolve().parents[1] / "config/quickshell"


class BarLayoutTests(unittest.TestCase):
    def read(self, relative):
        return (QML_ROOT / relative).read_text(encoding="utf-8")

    def test_reserved_space_follows_the_configured_edge(self):
        island = self.read("panels/Island.qml")
        for edge in ("top", "bottom", "left", "right"):
            self.assertIn(f'anchors.{edge}: edge === "{edge}"', island)
        self.assertIn("Design.barThickness(controller.config.shell)", island)

    def test_floating_windows_use_bar_insets(self):
        for relative in ("osd/OsdWindow.qml", "panels/NotificationPopup.qml", "widgets/DesktopWidgets.qml"):
            with self.subTest(relative=relative):
                source = self.read(relative)
                self.assertIn("Design.barInsets(", source)
                self.assertNotIn("compactReservedHeight", source)

    def test_morph_surface_is_positioned_without_conditional_anchors(self):
        overlay = self.read("panels/MorphOverlay.qml")
        surface = overlay[overlay.index("id: morphSurface"):overlay.index("z: 1")]
        self.assertNotRegex(surface, r"anchors\.(top|bottom|left|right)\b")
        self.assertIn("x: window.glassLeft", surface)
        self.assertIn("y: window.glassTop", surface)

    def test_panel_shadow_mirrors_the_overlay_window(self):
        shadow = self.read("panels/PanelShadow.qml")
        for name in ("anchorTop", "anchorBottom", "anchorLeft", "anchorRight"):
            self.assertIn(f"overlay.{name}", shadow)
        self.assertIn("overlay.surfaceItem.x", shadow)

    def test_full_width_bar_has_square_corners_and_no_margin(self):
        design = self.read("Design.qml")
        self.assertRegex(design, r"function barRadius\(shellConfig\) \{\s*return barConfig\(shellConfig\)\.fill \? 0 :")
        self.assertRegex(design, r"function barMargin\(shellConfig\) \{\s*return barConfig\(shellConfig\)\.fill \? 0 :")

    def test_vertical_bar_uses_an_icon_column_that_expands_with_labels_on_hover(self):
        overlay = self.read("panels/MorphOverlay.qml")
        self.assertIn("window.vertical ? verticalExpanded : expanded", overlay)
        self.assertIn("window.vertical ? verticalCompact : compactContent", overlay)
        self.assertIn("width = Design.barExpandedThickness", overlay)
        content = self.read("components/VerticalIslandContent.qml")
        self.assertNotIn("label:", content)
        self.assertEqual(content.count("iconOnly: true"), 4)
        details = self.read("components/VerticalIslandDetails.qml")
        for label in ("networkLabel()", "bluetoothExpandedText()", "showPercentage: true", "formattedDate(\"ddd, dd MMM\")"):
            self.assertIn(label, details)

    def test_menus_have_transposed_variants_for_side_bars(self):
        overlay = self.read("panels/MorphOverlay.qml")
        for panel in ("PowerMenu", "WindowSwitcher", "RecordingSelector"):
            self.assertIn(f"{panel} {{ controller: window.controller; theme: window.theme; vertical: window.vertical }}", overlay)
            self.assertIn("property bool vertical: false", self.read(f"panels/{panel}.qml"))
        self.assertIn("orientation: panel.vertical ? ListView.Vertical : ListView.Horizontal", self.read("panels/WindowSwitcher.qml"))
        self.assertIn("columns: panel.vertical ? 1 : 2", self.read("panels/RecordingSelector.qml"))
        self.assertIn("readonly property int columns: vertical ? 1 : 3", self.read("panels/PowerMenu.qml"))

    def test_every_bar_element_can_be_hidden_in_every_bar_variant(self):
        names = ("workspaces", "media", "clock", "weather", "network", "bluetooth", "battery")
        design = self.read("Design.qml")
        for name in names:
            self.assertIn(f'"{name}"', design)
        for relative, prefix in (
            ("components/CompactIslandContent.qml", "compact.items."),
            ("components/VerticalIslandContent.qml", "bar.items."),
            ("components/VerticalIslandDetails.qml", "items."),
            ("panels/MorphOverlay.qml", "window.barItems."),
        ):
            source = self.read(relative)
            for name in names:
                if relative.endswith("MorphOverlay.qml") and name in ("media", "clock"):
                    continue
                if relative.endswith("VerticalIslandDetails.qml") and name == "media":
                    continue
                with self.subTest(relative=relative, name=name):
                    self.assertIn(prefix + name, source)
        overlay = self.read("panels/MorphOverlay.qml")
        self.assertIn("barItems.media && controller.mediaAvailable()", overlay)
        self.assertIn("visible: window.barItems.clock", overlay)

    def test_lock_prompt_follows_the_bar_and_lands_on_it(self):
        lock = self.read("lockscreen/LockPanel.qml")
        for name in ("controller.barEdge", "controller.barAlign", "controller.barFill", "controller.barVertical", "Design.barThickness(shellConfig)", "Design.barLength(shellConfig"):
            self.assertIn(name, lock)
        self.assertNotIn("anchors.top", lock.split("ListModel")[0])
        self.assertIn("width: restWidth + (finalWidth - restWidth) * progress", lock)
        self.assertIn("height: restHeight + (finalHeight - restHeight) * progress", lock)
        surface = self.read("lockscreen/LockSurface.qml")
        self.assertIn("screenHeight: root.height", surface)
        self.assertEqual(surface.count("surface.insets."), 5)
        config = self.read("lockscreen.qml")
        self.assertIn("bar: controller.barFromShell(incoming)", config)
        self.assertIn("Design.barLengths = barLengths", config)

    def test_settings_panel_offers_every_bar_element_and_desktop_widget(self):
        panel = self.read("panels/SettingsPanel.qml")
        for name in ("workspaces", "media", "clock", "weather", "network", "bluetooth", "battery"):
            self.assertIn(f'{{ name: "{name}", label: I18n.tr("settings.item', panel)
        for name in ("clock", "weather", "media", "system", "network", "storage", "sensors", "uptime", "services", "tasks", "processes"):
            self.assertRegex(panel, rf'\{{ name: "{name}", label: I18n\.tr\("(settings\.widget|widgets\.)')
        for call in ("setBarEdge", "setBarAlign", "setBarFill", "setBarLength", "setBarThickness", "setBarItem", "setWidgetEnabled", "setAllWidgets"):
            self.assertIn(f"controller.{call}(", panel)
        self.assertEqual(panel.count("controller.resetAllSettings()"), 1)
        self.assertNotIn("resetThemeSettings", panel)
        self.assertNotIn("resetBar", panel)
        self.assertLess(panel.index("resetAllSettings"), panel.index("settings.sectionTheme"))
        controller = self.read("ShellController.qml")
        self.assertIn('"settings", "reset"', controller)
        self.assertIn("readonly property bool allWidgetsEnabled: widgetNames.every(name => widgetEnabled(name))", controller)
        self.assertIn('"widgets", enabled ? "enable" : "disable", "--all"', controller)

    def test_settings_controls_use_distinct_icons_within_each_card(self):
        panel = self.read("panels/SettingsPanel.qml")
        cards = panel.split("SettingCard {")[1:]
        self.assertEqual(len(cards), 4)
        for card in cards[1:]:
            icons = re.findall(r'iconName: "([A-Za-z0-9]+)"', card)
            with self.subTest(card=card[:80]):
                self.assertEqual(len(icons), len(set(icons)), icons)
        for name in ("barItemEntries", "widgetEntries"):
            block = panel[panel.index(f"readonly property var {name}"):]
            block = block[:block.index("\n    ]")]
            icons = re.findall(r'icon: "([A-Za-z0-9]+)"', block)
            self.assertEqual(len(icons), len(set(icons)), (name, icons))

    def test_full_width_hover_spreads_content_to_both_ends(self):
        overlay = self.read("panels/MorphOverlay.qml")
        self.assertIn("Layout.fillWidth: window.fill", overlay)
        self.assertIn("Layout.preferredWidth: window.fill ? 410 : -1", overlay)
        self.assertIn("anchors.right: parent.right", overlay[overlay.index("id: rightGroup"):overlay.index("id: rightGroup") + 120])
        self.assertIn("height = fill ? compactHeight : Math.min(compactHeight, detailsHeight())", overlay)
        details = self.read("components/VerticalIslandDetails.qml")
        self.assertIn("readonly property bool zoned: controller.barFill", details)
        self.assertEqual(details.count("Layout.fillHeight: true"), 4)

    def test_side_bar_media_shows_only_while_playing(self):
        for relative in ("components/VerticalIslandContent.qml", "components/VerticalIslandDetails.qml"):
            with self.subTest(relative=relative):
                self.assertIn("controller.mediaPlaying()", self.read(relative))
        self.assertIn("mediaPlayer.isPlaying === true", self.read("ShellController.qml"))
        self.assertIn("Math.min(compactHeight, detailsHeight())", self.read("panels/MorphOverlay.qml"))

if __name__ == "__main__":
    unittest.main()
