"""Reproduce the two PR 01 regressions with local command and result doubles."""
import json
import re
import sys
import unittest
import zipfile

import test_simulator as fixture

sys.path.insert(0, str(fixture.RUNNER))
from run import FIX01, verify_ui
from ui_report import ARCHIVE, FILES


YEAR = "DisplaySettingsRelaunchUITests/testHiddenMovieYearSurvivesRelaunchWithStalePreferences"
CALENDAR = "MovieNightAdaptiveUITests/testCalendarKeepsDayEventsContextAndEventOpeningAcrossGridAgendaAndTextChanges"
ARGS = ("--mode", "fix01", "--destination", fixture.SIM)


class FocusedFix(unittest.TestCase):
    invoke = fixture.SimulatorOnly.invoke

    def setUp(self):
        fixture.SimulatorOnly.setUp(self)
        self.summary = dict(result="Passed", passedTests=2, failedTests=0, skippedTests=0)
        self.rows = [dict(nodeType="Test Case", result="Passed", nodeIdentifier=name + "()")
                     for name in (CALENDAR, YEAR)]
        self.tree = dict(testNodes=[dict(nodeType="UI test bundle", children=self.rows)])
        (self.root / "summary").write_text(json.dumps(self.summary))
        (self.root / "tests").write_text(json.dumps(self.tree))

    def test_exact_methods_and_artifact(self):
        expected = tuple("filmfreaksUITests/" + case for case in (YEAR, CALENDAR))
        self.assertEqual(FIX01, expected)
        for name in (YEAR, CALENDAR):
            suite, method = name.split("/")
            source = fixture.RUNNER.parents[1] / "filmfreaksUITests" / (suite + ".swift")
            self.assertRegex(source.read_text(), r"func\s+" + re.escape(method) + r"\(\)")
        self.invoke(*ARGS[:-1], fixture.PHONE, status=1)
        self.assertFalse((self.root / "booted").exists())
        self.assertFalse(self.request.exists())
        output = self.invoke(*ARGS, FIX01_LOG="1")
        self.assertIn("Auswahl fix01 bestätigt · 2 UI-Tests bestanden.", output)
        command = json.loads(self.request.read_text())
        self.assertEqual([arg for arg in command if arg.startswith("-only-testing:")],
                         ["-only-testing:" + case for case in expected])
        self.assertIn("platform=iOS Simulator,id=" + fixture.SIM, command)
        self.assertEqual(command[command.index("-parallel-testing-enabled") + 1], "NO")
        path, = self.results.glob("*-fix01-*/" + ARCHIVE)
        self.assertEqual(command[command.index("-derivedDataPath") + 1], str(path.parent / "DerivedData"))
        with zipfile.ZipFile(path) as archive:
            self.assertEqual(set(archive.namelist()), set(FILES) | {"diagnose.json"})
            self.assertIn(b"TMC-FIX01", archive.read("xcodebuild.log"))
            self.assertTrue(json.loads(archive.read("diagnose.json"))["scope"].endswith(" · fix01"))
            self.assertEqual(json.loads(archive.read("tests.json")), self.tree)

    def test_neighbour_duplicate_skip_and_failure_cannot_pass(self):
        for edit in (dict(nodeIdentifier=CALENDAR), dict(result="Failed"), dict(result="Skipped"),
                     dict(nodeIdentifier="DisplaySettingsRelaunchUITests/testOther")):
            with self.assertRaises(ValueError):
                verify_ui(self.summary, dict(testNodes=[self.rows[0], dict(self.rows[1], **edit)]), FIX01)
        self.rows.pop()
        (self.root / "tests").write_text(json.dumps(self.tree))
        self.invoke(*ARGS, status=1)
        self.assertEqual(len(list(self.results.glob("*-fix01-*/" + ARCHIVE))), 1)

    def test_diagnostics_do_not_replace_xcode_failure_evidence(self):
        self.rows[0]["result"] = "Failed"
        self.summary.update(result="Failed", failedTests=1, passedTests=1)
        (self.root / "tests").write_text(json.dumps(self.tree))
        (self.root / "summary").write_text(json.dumps(self.summary))
        self.invoke(*ARGS, DIAGNOSTICS_72="1", EXIT_CODE="65", status=65)
        path, = self.results.glob("*-fix01-*/" + ARCHIVE)
        with zipfile.ZipFile(path) as archive:
            report = json.loads(archive.read("diagnose.json"))
            self.assertIn("simctl", report["diagnosticIssue"])
            self.assertEqual(report["logMarkers"]["appCrashErrors"], 0)
            self.assertEqual(report["logMarkers"]["diagnosticsExit72"], 1)
            self.assertEqual(json.loads(archive.read("tests.json")), self.tree)
            self.assertEqual(json.loads(archive.read("summary.json")), self.summary)

    def test_quick_reports_diagnostic_issue_separately(self):
        output = self.invoke("--mode", "quick", "--destination", fixture.SIM,
                             DIAGNOSTICS_72="1", EXIT_CODE="65", status=65)
        self.assertIn("Fehler 72", output)
        self.assertIn("simctl nicht finden", output)
        self.assertFalse(list(self.results.glob("*/" + ARCHIVE)))

    def test_mac_default_is_pinned_through_boot_test_and_result_export(self):
        self.invoke(*ARGS)
        developer = str(self.root / "Mac Default.app/Contents/Developer")
        calls = [json.loads(line) for line in (self.root / "tool-paths").read_text().splitlines()]
        commands = [(dev, path, args) for dev, path, args in calls if args[0] != "--find"
                    and args[:2] != ["simctl", "list"]]
        self.assertEqual([args[0] for _, _, args in commands],
                         ["xcodebuild", "simctl", "simctl", "xcodebuild", "simctl", "xcresulttool", "xcresulttool"])
        self.assertEqual({(dev, path) for dev, path, _ in commands}, {(developer, developer + "/usr/bin")})

    def test_mixed_and_unconfirmed_tools_stop_before_boot(self):
        for options in (dict(FOREIGN_TOOL="xcresulttool"), dict(PIN_FAIL="1")):
            self.invoke(*ARGS, status=1, **options)
            self.assertFalse((self.root / "booted").exists())
            self.assertFalse(self.request.exists())
            self.assertFalse(self.results.exists())
