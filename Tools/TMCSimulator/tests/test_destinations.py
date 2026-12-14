"""Reproduce the empty-intersection path with synthetic local Xcode tools."""
import json
import unittest
import test_simulator as fixture


class DestinationChecks(unittest.TestCase):
    invoke = fixture.SimulatorOnly.invoke

    def setUp(self):
        fixture.SimulatorOnly.setUp(self)
        self.listing = self.root / "destinations"
        self.settings = self.root / "settings"
        self.listing.write_text("Zielgeräte\n{ platform:iOS, id:" + fixture.PHONE + " }\n")
        self.build_settings()
        self.groups = {
            fixture.RUNTIME.replace("26-0", "26-5"): [
                dict(name="iPhone 17 Pro", udid=fixture.SIM, isAvailable=True)],
            fixture.RUNTIME.replace("26-0", "27-0"): [
                dict(name="iPhone 17", udid=self.other, isAvailable=True)],
            fixture.RUNTIME.replace("26-0", "18-5"): [
                dict(name="iPhone Alt", udid=self.ineligible, isAvailable=True)],
            fixture.RUNTIME.replace("iOS", "watchOS"): [
                dict(name="Watch", udid=self.watch, isAvailable=True)]}
        (self.root / "devices").write_text(json.dumps(dict(devices=self.groups)))

    def build_settings(self, platform="iphonesimulator", uid=fixture.SIM, target="filmfreaks"):
        settings = dict(PLATFORM_NAME=platform)
        if uid is not None:
            settings["TARGET_DEVICE_IDENTIFIER"] = uid
        self.settings.write_text(json.dumps([dict(target=target, buildSettings=settings)]))

    def calls(self):
        return [json.loads(row)[1] for row in (self.root / "calls").read_text().splitlines()]

    def assert_no_boot(self):
        self.assertFalse((self.root / "booted").exists())
        self.assertFalse(self.request.exists())
        self.assertFalse(self.results.exists())

    def test_formatted_or_reordered_sections(self):
        self.listing.write_text(f"""
Ineligible destinations for the "filmfreaks" scheme:
 {{ platform:iOS Simulator, id:{self.other} }}
Available   Destinations for the "filmfreaks" scheme:
 {{ platform:iOS Simulator,
    arch:arm64, id:{fixture.SIM.lower()}, OS:26.5, name:My iPhone, Max }}
 {{ platform:iOS Simulator, id:{self.other} }}
""")
        output = self.invoke("--list")
        self.assertIn("iPhone 17 Pro  iOS 26.5", output)
        self.assertNotIn(self.other, output)
        self.assertNotIn("gemeinsame IDs", output)
        self.assert_no_boot()

    def test_fallback_candidates_are_simulators_only(self):
        out = self.invoke("--list")
        self.assertIn("0 gemeinsame IDs", out)
        self.assertIn("iPhone 17 Pro  iOS 26.5", out)
        self.assertIn("iPhone 17  iOS 27.0", out)
        for value in (fixture.PHONE, self.watch, self.ineligible, "iPhone Alt"):
            self.assertNotIn(value, out)
        for uid in (fixture.PHONE, self.watch, self.ineligible, fixture.SIM + ",platform=iOS"):
            self.invoke("--destination", uid, status=1)
        self.assertFalse(any("-showBuildSettings" in args for args in self.calls()))
        self.assert_no_boot()

    def test_quick_direct_check_precedes_simulator_boot(self):
        out = self.invoke("--mode", "quick", "--destination", fixture.SIM.lower())
        self.assertIn("Simulatorziel für filmfreaks bestätigt", out)
        calls = self.calls()
        check, = [args for args in calls if "-showBuildSettings" in args]
        boot, = [args for args in calls if args[:2] == ["simctl", "bootstatus"]]
        self.assertLess(calls.index(check), calls.index(boot))
        request = json.loads(self.request.read_text())
        self.assertEqual(request[request.index("-destination") + 1],
                         check[check.index("-destination") + 1])
        self.assertEqual(len(list(self.results.glob("*/observation.json"))), 1)

    def test_missing_optional_device_key_keeps_explicit_uuid(self):
        self.build_settings(uid=None)
        self.invoke("--destination", fixture.SIM)
        self.assertIn("platform=iOS Simulator,id=" + fixture.SIM, json.loads(self.request.read_text()))

    def test_reject_ambiguous_failed_and_physical_settings(self):
        self.invoke("--destination", fixture.SIM, CHECK_EXIT="70", status=1)
        for opts in (dict(platform="iphoneos"), dict(uid=self.other), dict(target="AnotherApp")):
            self.build_settings(**opts)
            self.invoke("--destination", fixture.SIM, status=1)
        for raw in ("unreadable", "[]", "{}", '[{"target":"filmfreaks","buildSettings":{}}]'):
            self.settings.write_text(raw)
            self.invoke("--destination", fixture.SIM, status=1)
        self.assert_no_boot()

    def test_explicit_error_and_ineligible_never_retried(self):
        self.listing.write_text(f"""
Available destinations:
 {{ platform:iOS Simulator, id:{fixture.SIM}, error:unavailable }}
Ineligible destinations:
 {{ platform:iOS Simulator, id:{self.other} }}
""")
        output = self.invoke("--destination", fixture.SIM, status=1)
        self.assertIn("2 ausdrücklich ausgeschlossen", output)
        self.assertFalse(any("-showBuildSettings" in args for args in self.calls()))
        self.assert_no_boot()

    def catalog(self, groups):
        (self.root / "devices").write_text('{"devices":{}}')
        runtime = dict(identifier="runtime-key", platform="iOS", version="26.5", isAvailable=True)
        (self.root / "catalog").write_text(json.dumps(dict(devices=groups, runtimes=[runtime])))

    def test_full_catalog_can_recover_filtered_list(self):
        self.catalog({"runtime-key": [dict(udid=fixture.SIM, isAvailable=1, name="iPhone 17 Pro"),
                                      dict(udid=self.other, isAvailable=False, name="Disabled")]})
        output = self.invoke("--destination", fixture.SIM)
        self.assertIn("vollständige simctl-Liste", output)
        self.assertIn("iPhone 17 Pro  iOS 26.5", output)
        self.assertTrue(self.request.exists())

    def test_runtime_exists_without_available_simulator(self):
        self.catalog({})
        output = self.invoke("--list", status=1)
        self.assertIn("Device Hub", output)
        self.assertIn("26.5", output)
        self.assert_no_boot()

    def test_missing_availability_needs_filtered_membership_and_runtime(self):
        chosen = dict(udid=fixture.SIM, name="iPhone 17 Pro")
        others = [dict(udid=self.other, name="Other"), dict(udid=self.watch, isAvailable=False)]
        self.catalog({"runtime-key": [chosen] + others})
        filtered = {"devices": {"runtime-key": [chosen, others[1]]}}
        (self.root / "devices").write_text(json.dumps(filtered))
        out = self.invoke("--list")
        self.assertIn(fixture.SIM, out)
        self.assertNotIn(self.other, out)
        self.assertNotIn(self.watch, out)
        self.assert_no_boot()

    def test_german_heading_yields_normal_intersection(self):
        self.listing.write_text(f'Verfügbare Ziele für „filmfreaks“:\n'
                                f' {{ platform:iOS Simulator, id:{fixture.SIM}, OS:26.5 }}\n')
        out = self.invoke("--destination", fixture.SIM)
        self.assertIn("iPhone 17 Pro  iOS 26.5", out)
        self.assertFalse(any("-showBuildSettings" in args for args in self.calls()))
        self.assertTrue(self.request.exists())
