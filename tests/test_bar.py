import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
CLI = ROOT / "scripts/hyprism-shell"
ITEMS = ("workspaces", "media", "clock", "weather", "network", "bluetooth", "battery")


class BarConfigurationTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.config = Path(temporary.name) / "user.json"
        self.cache = Path(temporary.name) / "cache"
        self.write(json.loads((ROOT / "config/user.json").read_text(encoding="utf-8")))
        self.environment = dict(os.environ, HYPRISM_ROOT=str(ROOT), HYPRISM_CONFIG=str(self.config), HYPRISM_CACHE_DIR=str(self.cache))

    def write(self, value):
        self.config.write_text(json.dumps(value), encoding="utf-8")

    def read(self):
        return json.loads(self.config.read_text(encoding="utf-8"))

    def run_cli(self, *arguments):
        return subprocess.run([str(CLI), "bar", *arguments], env=self.environment, text=True, capture_output=True, check=False)

    def state(self):
        result = self.run_cli("get")
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_shipped_defaults_match_the_cli_defaults(self):
        shipped = json.loads((ROOT / "config/user.json").read_text(encoding="utf-8"))["shell"]["bar"]
        config = self.read()
        del config["shell"]["bar"]
        self.write(config)
        self.assertEqual(self.state(), shipped)

    def test_defaults_reproduce_the_current_top_island(self):
        state = self.state()
        self.assertEqual((state["edge"], state["align"], state["fill"]), ("top", "center", False))
        self.assertEqual((state["lengthPreset"], state["thicknessPreset"]), (1, 1))
        self.assertEqual(state["items"], {name: True for name in ITEMS})

    def test_presets_define_four_levels_with_the_current_size_as_default(self):
        presets = json.loads((ROOT / "config/theme/presets.json").read_text(encoding="utf-8"))
        self.assertEqual([entry["length"] for entry in presets["barLength"]], [520, 620, 740, 860])
        self.assertEqual([entry["thickness"] for entry in presets["barThickness"]], [36, 44, 52, 60])
        self.assertEqual(presets["barLength"][1]["length"], self.read()["shell"]["islandWidth"])
        self.assertEqual(presets["barThickness"][1]["thickness"], self.read()["shell"]["compactHeight"])

    def test_every_setting_is_persisted(self):
        cases = (
            (("edge", "set", "left"), "edge", "left"),
            (("edge", "set", "bottom"), "edge", "bottom"),
            (("align", "set", "end"), "align", "end"),
            (("align", "set", "start"), "align", "start"),
            (("fill", "set", "on"), "fill", True),
            (("fill", "set", "off"), "fill", False),
            (("length", "set", "3"), "lengthPreset", 3),
            (("thickness", "set", "0"), "thicknessPreset", 0),
        )
        for arguments, key, expected in cases:
            with self.subTest(arguments=arguments):
                result = self.run_cli(*arguments)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(self.read()["shell"]["bar"][key], expected)

    def test_getters_print_the_current_value(self):
        self.run_cli("edge", "set", "right")
        self.run_cli("fill", "set", "on")
        self.run_cli("length", "set", "2")
        self.assertEqual(self.run_cli("edge", "get").stdout.strip(), "right")
        self.assertEqual(self.run_cli("fill", "get").stdout.strip(), "on")
        self.assertEqual(self.run_cli("length", "get").stdout.strip(), "2")

    def test_items_can_be_hidden_and_shown_independently(self):
        for name in ITEMS:
            with self.subTest(name=name):
                self.assertEqual(self.run_cli("item", "set", name, "off").returncode, 0)
                items = self.read()["shell"]["bar"]["items"]
                self.assertFalse(items[name])
                self.assertEqual(sum(items.values()), len(ITEMS) - 1)
                self.assertEqual(self.run_cli("item", "set", name, "on").returncode, 0)
        listing = self.run_cli("item", "list").stdout.splitlines()
        self.assertEqual(listing, [f"{name}\ton" for name in ITEMS])

    def test_invalid_values_are_rejected_without_touching_the_file(self):
        before = self.config.read_text(encoding="utf-8")
        for arguments in (
            ("edge", "set", "middle"),
            ("align", "set", "stretch"),
            ("fill", "set", "maybe"),
            ("length", "set", "4"),
            ("length", "set", "-1"),
            ("thickness", "set", "x"),
            ("item", "set", "clock", "dim"),
            ("item", "set", "tray", "on"),
        ):
            with self.subTest(arguments=arguments):
                self.assertNotEqual(self.run_cli(*arguments).returncode, 0)
        self.assertEqual(self.config.read_text(encoding="utf-8"), before)

    def test_corrupt_stored_values_fall_back_to_defaults(self):
        config = self.read()
        config["shell"]["bar"] = {"edge": "diagonal", "align": 3, "fill": "yes", "lengthPreset": 9, "thicknessPreset": True, "items": {"clock": "no", "media": False}}
        self.write(config)
        state = self.state()
        self.assertEqual((state["edge"], state["align"], state["fill"]), ("top", "center", False))
        self.assertEqual((state["lengthPreset"], state["thicknessPreset"]), (1, 1))
        self.assertTrue(state["items"]["clock"])
        self.assertFalse(state["items"]["media"])

    def test_setting_one_value_preserves_the_others_and_unrelated_config(self):
        self.run_cli("item", "set", "weather", "off")
        self.run_cli("edge", "set", "bottom")
        config = self.read()
        self.assertEqual(config["shell"]["bar"]["edge"], "bottom")
        self.assertFalse(config["shell"]["bar"]["items"]["weather"])
        self.assertEqual(config["shell"]["surfaceOpacity"], 0.9)
        self.assertEqual(config["paths"]["wallpapers"], "~/Pictures/Wallpapers")

    def test_reset_restores_the_defaults(self):
        self.run_cli("edge", "set", "left")
        self.run_cli("fill", "set", "on")
        self.run_cli("item", "set", "battery", "off")
        self.assertEqual(self.run_cli("reset").returncode, 0)
        self.assertEqual(self.read()["shell"]["bar"], json.loads((ROOT / "config/user.json").read_text(encoding="utf-8"))["shell"]["bar"])

    def test_concurrent_changes_do_not_overwrite_each_other(self):
        commands = [
            [str(CLI), "bar", "item", "set", name, "off"] for name in ITEMS
        ] + [[str(CLI), "bar", "edge", "set", "right"], [str(CLI), "bar", "length", "set", "3"]]
        processes = [subprocess.Popen(command, env=self.environment, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) for command in commands]
        for process in processes:
            self.assertEqual(process.wait(), 0)
        state = self.state()
        self.assertEqual(state["items"], {name: False for name in ITEMS})
        self.assertEqual((state["edge"], state["lengthPreset"]), ("right", 3))

    def test_bar_and_widget_changes_share_one_lock(self):
        commands = [[str(CLI), "bar", "item", "set", name, "off"] for name in ITEMS[:4]]
        commands += [[str(CLI), "widgets", "disable", name] for name in ("clock", "weather", "media", "system")]
        processes = [subprocess.Popen(command, env=self.environment, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) for command in commands]
        for process in processes:
            self.assertEqual(process.wait(), 0)
        config = self.read()["shell"]
        self.assertEqual([config["bar"]["items"][name] for name in ITEMS[:4]], [False] * 4)
        self.assertEqual([config["widgets"][name]["enabled"] for name in ("clock", "weather", "media", "system")], [False] * 4)

    def test_bar_panel_is_reachable_from_the_cli(self):
        result = subprocess.run([str(CLI), "open", "--help"], env=self.environment, text=True, capture_output=True, check=False)
        self.assertIn("settings", result.stdout)


if __name__ == "__main__":
    unittest.main()
