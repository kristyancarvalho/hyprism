import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
CLI = ROOT / "scripts/hyprism-shell"


class PowerSaverTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.base = Path(temporary.name)
        self.cache = self.base / "cache"
        self.calls = self.base / "calls"
        self.profile = self.base / "profile"
        self.profile.write_text("performance\n")
        binaries = self.base / "bin"
        binaries.mkdir()
        self.fake(binaries / "powerprofilesctl", f'[ "$1" = get ] && cat "{self.profile}" || echo "$2" > "{self.profile}"')
        self.fake(binaries / "hyprctl", f'echo "$1" >> "{self.base}/hyprctl"; echo ok')
        self.supplies = self.base / "power_supply"
        self.supply("BAT1", type="Battery", status="Full")
        self.supply("ACAD", type="Mains", online="1")
        self.config = self.base / "user.json"
        self.configure()
        self.environment = dict(
            os.environ,
            PATH=str(binaries) + os.pathsep + os.environ["PATH"],
            HYPRISM_ROOT=str(ROOT),
            HYPRISM_CONFIG=str(self.config),
            HYPRISM_CACHE_DIR=str(self.cache),
            HYPRISM_POWER_SUPPLY_DIR=str(self.supplies),
            HYPRLAND_INSTANCE_SIGNATURE="test",
        )

    def fake(self, path, body):
        path.write_text(f"#!/bin/sh\n{body}\n")
        path.chmod(0o755)

    def supply(self, name, **attributes):
        directory = self.supplies / name
        directory.mkdir(parents=True, exist_ok=True)
        for key, value in attributes.items():
            (directory / key).write_text(value + "\n")

    def unplug(self):
        self.supply("ACAD", online="0")
        self.supply("BAT1", status="Discharging")

    def plug(self):
        self.supply("ACAD", online="1")
        self.supply("BAT1", status="Charging")

    def configure(self, **settings):
        values = {"onEnable": [f'echo enable >> "{self.calls}"'], "onDisable": [f'echo disable >> "{self.calls}"']}
        values.update(settings)
        self.config.write_text(json.dumps({"powerSaver": values}))

    def power_saver(self, action):
        result = subprocess.run([str(CLI), "power-saver", action], env=self.environment, text=True, capture_output=True, check=False)
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout.strip()

    def recorded(self):
        return self.calls.read_text().split() if self.calls.exists() else []

    def effects(self):
        return self.cache / "theme/power.lua"

    def test_transitions_run_commands_once_and_restore_the_profile(self):
        self.assertEqual(self.power_saver("status"), "off")
        self.assertEqual(self.power_saver("on"), "on")
        self.assertEqual(self.power_saver("on"), "on")
        self.assertEqual(self.recorded(), ["enable"])
        self.assertEqual(self.profile.read_text().strip(), "power-saver")
        self.assertIn("animations = { enabled = false }", self.effects().read_text())

        self.assertEqual(self.power_saver("toggle"), "off")
        self.assertEqual(self.recorded(), ["enable", "disable"])
        self.assertEqual(self.profile.read_text().strip(), "performance")
        self.assertFalse(self.effects().exists())
        self.assertEqual((self.base / "hyprctl").read_text().split()[-1], "reload")

    def test_sync_follows_power_source_changes_only(self):
        self.assertEqual(self.power_saver("sync"), "off")
        self.unplug()
        self.assertEqual(self.power_saver("sync"), "on")
        self.assertEqual(self.power_saver("off"), "off")
        self.assertEqual(self.power_saver("sync"), "off", "a manual choice survives until the source changes")
        self.plug()
        self.assertEqual(self.power_saver("sync"), "off")
        self.unplug()
        self.assertEqual(self.power_saver("sync"), "on")
        self.plug()
        self.assertEqual(self.power_saver("sync"), "off")
        self.assertEqual(self.recorded(), ["enable", "disable", "enable", "disable"])

    def test_automatic_activation_can_be_disabled(self):
        self.configure(autoOnBattery=False)
        self.unplug()
        self.assertEqual(self.power_saver("sync"), "off")
        self.assertEqual(self.recorded(), [])

    def test_peripheral_batteries_are_ignored(self):
        self.supply("hidpp", type="Battery", status="Discharging", scope="Device")
        self.supply("ACAD", online="0")
        self.assertEqual(self.power_saver("sync"), "off")

    def test_effects_can_be_kept_while_commands_still_run(self):
        self.configure(reduceEffects=False)
        self.assertEqual(self.power_saver("on"), "on")
        self.assertFalse(self.effects().exists())
        self.assertEqual(self.recorded(), ["enable"])

    def test_a_failing_command_does_not_stop_the_next_one(self):
        self.configure(onEnable=["echo broken; exit 3", f'echo second >> "{self.calls}"'])
        self.assertEqual(self.power_saver("on"), "on")
        self.assertEqual(self.recorded(), ["second"])
        self.assertIn("[failed: 3]", (self.cache / "state/power-saver.log").read_text())

    def test_invalid_command_lists_are_ignored(self):
        self.configure(onEnable="rm -rf nothing")
        self.assertEqual(self.power_saver("on"), "on")
        self.assertEqual(self.recorded(), [])


if __name__ == "__main__":
    unittest.main()
