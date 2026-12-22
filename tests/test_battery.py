import importlib.util
import os
from pathlib import Path
import tempfile
import unittest
from unittest import mock


ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location("hyprism_state_daemon", ROOT / "scripts/system/state-daemon.py")
DAEMON = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(DAEMON)


class BatteryTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.supplies = Path(temporary.name)
        patcher = mock.patch.dict(os.environ, {"HYPRISM_POWER_SUPPLY_DIR": str(self.supplies)})
        patcher.start()
        self.addCleanup(patcher.stop)

    def supply(self, name, **attributes):
        directory = self.supplies / name
        directory.mkdir(parents=True, exist_ok=True)
        for key, value in attributes.items():
            (directory / key).write_text(value + "\n")

    def test_machine_without_supplies_has_no_battery(self):
        self.assertEqual(DAEMON.battery(), {"available": False, "percent": 0, "status": ""})

    def test_mains_adapter_alone_is_not_a_battery(self):
        self.supply("AC", type="Mains", online="1")
        self.assertFalse(DAEMON.battery()["available"])

    def test_peripheral_batteries_do_not_count(self):
        self.supply("hidpp_battery_0", type="Battery", scope="Device", capacity="80", status="Discharging")
        self.assertFalse(DAEMON.battery()["available"])

    def test_system_battery_is_reported(self):
        self.supply("hidpp_battery_0", type="Battery", scope="Device", capacity="80", status="Discharging")
        self.supply("BAT0", type="Battery", scope="System", capacity="57", status="Charging")
        self.assertEqual(DAEMON.battery(), {"available": True, "percent": 57, "status": "Charging"})

    def test_battery_without_a_scope_file_is_reported(self):
        self.supply("BAT1", type="Battery", capacity="91", status="Full")
        self.assertEqual(DAEMON.battery(), {"available": True, "percent": 91, "status": "Full"})


if __name__ == "__main__":
    unittest.main()
