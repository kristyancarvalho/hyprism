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

    def test_lock_screen_keeps_its_own_island_geometry(self):
        lock = self.read("lockscreen/LockPanel.qml")
        self.assertNotIn("barInsets", lock)
        self.assertNotIn("barConfig", lock)


if __name__ == "__main__":
    unittest.main()
