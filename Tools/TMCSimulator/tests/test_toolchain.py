"""Reproduce the command-line lookup failure without invoking any Apple utility."""
import json
import os
import pty
import subprocess
import unittest
import test_simulator as fixture


class DeveloperSelection(unittest.TestCase):
    setUp = fixture.SimulatorOnly.setUp
    invoke = fixture.SimulatorOnly.invoke

    def calls(self):
        return [json.loads(line) for line in (self.root / "calls").read_text().splitlines()]

    def test_interactive_quick_retries_72_and_uses_chosen_simulator(self):
        dev = self.root / "Applications/Xcode.app/Contents/Developer"
        dev.mkdir(parents=True)
        env = dict(os.environ, HOME=str(self.root), DEVELOPER_DIR="", ALLOWED=str(dev),
                   FAIL_LIST="1", PATH=str(self.root) + os.pathsep + os.environ["PATH"])
        master, terminal = pty.openpty()
        try:
            os.write(master, b"quick\n1\n\n")
            run = subprocess.run(["bash", str(self.runner / "TEST.command")], stdin=terminal,
                                 env=env, text=True, capture_output=True, timeout=30)
        finally:
            os.close(terminal)
            os.close(master)
        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertIn("Debug · quick", run.stdout)
        self.assertIn(fixture.SIM, run.stdout)
        self.assertIn("platform=iOS Simulator,id=" + fixture.SIM, json.loads(self.request.read_text()))
        self.assertFalse(any(args[0] == "xcodebuild" and d != str(dev) for d, args in self.calls()))

    def test_command_line_tools_then_local_xcode_for_quick(self):
        dev = self.root / "Applications/Xcode 26.app/Contents/Developer"
        dev.mkdir(parents=True)
        output = self.invoke("--mode", "quick", "--destination", fixture.SIM,
                             DEVELOPER_DIR="/Library/Developer/CommandLineTools", ALLOWED=str(dev))
        self.assertIn(str(dev), output)
        self.assertIn("Alternative", output)
        commands = [(d, args) for d, args in self.calls() if args[0] != "--find"]
        self.assertEqual({d for d, args in commands}, {str(dev)})
        self.assertEqual([args[0] for d, args in commands],
                         ["simctl", "xcodebuild", "simctl", "simctl", "xcodebuild",
                          "simctl", "xcresulttool", "xcresulttool"])
        self.assertEqual(len(list(self.results.glob("*/summary.json"))), 1)

    def test_exit_72_during_list_retries_with_mac_selection(self):
        text = self.invoke("--list", DEVELOPER_DIR="/Missing.app", FAIL_LIST="1")
        listings = [d for d, args in self.calls() if args[:2] == ["simctl", "list"]]
        self.assertEqual(listings, ["/Missing.app", ""])
        self.assertIn(fixture.SIM, text)
        self.assertFalse((self.root / "booted").exists())

    def test_working_explicit_xcode_wins(self):
        app = "/Tools/My Xcode.app"
        self.invoke("--list", DEVELOPER_DIR=app, ALLOWED=app)
        self.assertEqual({d for d, args in self.calls()}, {app})

    def test_no_xcode_reports_remedy_before_boot(self):
        output = self.invoke("--destination", fixture.SIM, status=1, ALLOWED="missing")
        self.assertIn("Command Line Tools", output)
        self.assertIn("simctl", output)
        self.assertTrue(all(args[0] == "--find" for d, args in self.calls()))
        self.assertFalse(self.results.exists())

    def test_service_error_is_not_treated_as_missing_tool(self):
        output = self.invoke("--list", status=1, SERVICE_ERROR="1")
        self.assertIn("CoreSimulator unavailable", output)
        self.assertNotIn("Ersteinrichtung", output)
        self.assertFalse(self.results.exists())

    def test_no_available_device_is_not_a_toolchain_error(self):
        (self.root / "devices").write_text('{"devices":{}}')
        output = self.invoke("--list", status=1)
        self.assertIn("Components", output)
        self.assertNotIn("Ersteinrichtung", output)
        self.assertFalse((self.root / "booted").exists())
