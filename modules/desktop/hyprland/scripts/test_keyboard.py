import concurrent.futures
import json
import os
import tempfile
import unittest

from keyboard import Controller, KeyboardError

POLICY = {
    "defaultProfile": "eurkey",
    "capsOptions": "caps:backspace",
    "profiles": [
        {
            "id": "eurkey",
            "label": "EurKEY",
            "short": "EUR",
            "layout": "eu",
            "variant": "",
        },
        {
            "id": "colemak",
            "label": "Colemak-DH",
            "short": "DH",
            "layout": "us",
            "variant": "colemak_dh",
        },
        {
            "id": "us",
            "label": "US QWERTY",
            "short": "US",
            "layout": "us",
            "variant": "",
        },
        {
            "id": "ukrainian",
            "label": "Ukrainian",
            "short": "UKR",
            "layout": "ua",
            "variant": "",
        },
    ],
    "devices": {"urchin-keyboard": {"colemak": "colemak_dh_ortho"}},
}


class FakeHyprland:
    def __init__(self):
        self.keyboards = {"internal": 0, "urchin-keyboard": 0}
        self.failed = set()
        self.calls = []
        self.disconnected = False
        self.metadata_overrides = {}

    def devices(self):
        if self.disconnected:
            raise KeyboardError("disconnected")
        devices = []
        for name, index in self.keyboards.items():
            variant = (
                ",colemak_dh_ortho,," if name == "urchin-keyboard" else ",colemak_dh,,"
            )
            device = {
                "name": name,
                "active_keymap": f"layout-{index}",
                "active_layout_index": index,
                "layout": "eu, us, us, ua",
                "variant": variant,
                "options": "caps:backspace",
            }
            device.update(self.metadata_overrides.get(name, {}))
            devices.append(device)
        return devices

    def index(self, device):
        return device["active_layout_index"]

    def select(self, name, index):
        self.calls.append((name, index))
        if name in self.failed:
            raise KeyboardError("switch failed: " + name)
        self.keyboards[name] = index


class ControllerTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.state = os.path.join(self.directory.name, "state.json")
        self.hypr = FakeHyprland()
        self.controller = Controller(POLICY, self.hypr, self.state)

    def test_next_wraps_all_profiles(self):
        for profile, label, index in [
            ("colemak", "DH", 1),
            ("us", "US", 2),
            ("ukrainian", "UKR", 3),
            ("eurkey", "EUR", 0),
        ]:
            result = self.controller.command("next")
            self.assertEqual(
                (result["status"], result["activeProfile"], result["label"]),
                ("ready", profile, label),
            )
            self.assertEqual(set(self.hypr.keyboards.values()), {index})

    def test_select_is_idempotent_and_persisted_profile_restores(self):
        result = self.controller.command("select", "ukrainian")
        self.assertEqual(
            (result["activeProfile"], result["label"]), ("ukrainian", "UKR")
        )
        calls = list(self.hypr.calls)
        self.assertEqual(self.controller.command("select", "ukrainian"), result)
        self.assertEqual(self.hypr.calls, calls)
        with open(self.state, encoding="utf-8") as file:
            self.assertEqual(json.load(file), {"activeProfile": "ukrainian"})
        self.hypr.keyboards["internal"] = 0
        restored = Controller(POLICY, self.hypr, self.state)
        result = restored.reconcile()
        self.assertEqual(
            (result["status"], result["activeProfile"]), ("ready", "ukrainian")
        )
        self.assertEqual(set(self.hypr.keyboards.values()), {3})

    def test_concurrent_next_commands_are_serialized(self):
        with concurrent.futures.ThreadPoolExecutor(max_workers=12) as pool:
            results = list(
                pool.map(lambda _: self.controller.command("next"), range(40))
            )
        self.assertTrue(all(result["status"] == "ready" for result in results))
        for profile in ("eurkey", "colemak", "us", "ukrainian"):
            self.assertEqual(
                sum(result["activeProfile"] == profile for result in results), 10
            )
        self.assertEqual(self.controller.profile, "eurkey")
        self.assertEqual(set(self.hypr.keyboards.values()), {0})

    def test_partial_failure_is_visible_and_recovers(self):
        self.hypr.failed.add("internal")
        result = self.controller.command("select", "ukrainian")
        self.assertEqual(result["status"], "error")
        self.assertIn("internal", result["message"])
        self.assertEqual(
            {d["name"]: d["inSync"] for d in result["devices"]},
            {"internal": False, "urchin-keyboard": True},
        )
        self.hypr.failed.clear()
        result = self.controller.reconcile()
        self.assertEqual(result["status"], "ready")
        self.assertTrue(all(d["inSync"] for d in result["devices"]))

    def test_reconnect_and_external_change_reconcile(self):
        self.controller.command("select", "us")
        del self.hypr.keyboards["urchin-keyboard"]
        self.hypr.keyboards["internal"] = 3
        self.hypr.keyboards["urchin-keyboard"] = 0
        self.hypr.keyboards["new"] = 0
        result = self.controller.reconcile()
        self.assertEqual(result["status"], "ready")
        self.assertEqual(set(self.hypr.keyboards.values()), {2})
        self.assertTrue(all(device["inSync"] for device in result["devices"]))

    def test_disconnect_and_empty_devices_are_errors(self):
        self.hypr.disconnected = True
        result = self.controller.command("select", "ukrainian")
        self.assertEqual(result["status"], "error")
        self.assertIn("disconnected", result["message"])
        self.hypr.disconnected = False
        self.hypr.keyboards.clear()
        self.assertEqual(self.controller.reconcile()["status"], "error")
        self.hypr.keyboards["internal"] = 0
        self.assertEqual(self.controller.reconcile()["status"], "ready")
        self.assertEqual(self.hypr.keyboards["internal"], 3)

    def test_wrong_configuration_never_selects_or_reports_in_sync(self):
        self.hypr.metadata_overrides["internal"] = {"layout": "us,us,us,ua"}
        result = self.controller.reconcile()
        self.assertEqual(result["status"], "error")
        self.assertIn("layout mismatch", result["message"])
        self.assertFalse(result["devices"][0]["inSync"])
        result = self.controller.command("select", "ukrainian")
        self.assertEqual(result["status"], "error")
        self.assertEqual(self.hypr.keyboards["internal"], 0)
        self.assertNotIn(("internal", 3), self.hypr.calls)
        self.assertEqual(self.hypr.keyboards["urchin-keyboard"], 3)
        self.hypr.metadata_overrides["internal"] = {"options": "caps:escape"}
        self.assertIn("options mismatch", self.controller.reconcile()["message"])
        self.hypr.metadata_overrides["internal"] = {"variant": ",wrong,,"}
        self.assertIn("variant mismatch", self.controller.reconcile()["message"])
        self.hypr.metadata_overrides.clear()
        self.assertEqual(self.controller.reconcile()["status"], "ready")

    def test_invalid_profile_does_not_change_preference(self):
        self.assertEqual(
            self.controller.command("select", "missing")["status"], "error"
        )
        self.assertEqual(self.controller.command("status")["activeProfile"], "eurkey")


if __name__ == "__main__":
    unittest.main()
