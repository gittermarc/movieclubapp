"""Verify exact UI method selection, result validation and failed-run evidence."""
import json
import re
import sys
import unittest
import test_simulator as fixture

sys.path.insert(0, str(fixture.RUNNER))
from run import UI_CHECKS, verify_ui


class FocusedUI(unittest.TestCase):
    invoke = fixture.SimulatorOnly.invoke

    def setUp(self):
        fixture.SimulatorOnly.setUp(self)
        self.summary = dict(result="Passed", passedTests=14, failedTests=0, skippedTests=0)
        self.cases = [dict(nodeType="Test Case", result="Passed", nodeIdentifier=name.split("/", 1)[1] + "()")
                      for name in reversed(UI_CHECKS)]
        self.tree = dict(testNodes=[dict(name="filmfreaksUITests", nodeType="UI test bundle",
                                         children=self.cases)])
        (self.root / "summary").write_text(json.dumps(self.summary))
        (self.root / "tests").write_text(json.dumps(self.tree))

    def test_selected_methods_exist_and_are_unique(self):
        self.assertEqual(len(set(UI_CHECKS)), 14)
        root = fixture.RUNNER.parents[1] / "filmfreaksUITests"
        for check in UI_CHECKS:
            target, suite, method = check.split("/")
            self.assertEqual(target, "filmfreaksUITests")
            source, = root.rglob(suite + ".swift")
            self.assertRegex(source.read_text(), r"func\s+" + re.escape(method) + r"\(\)")
        self.assertIn("filmfreaksUITests/ShellPerformanceUITests/testCollectionScrollMetrics", UI_CHECKS)
        self.assertNotIn("filmfreaksUITests/ShellPerformanceUITests/testCollectionPerformance", UI_CHECKS)

    def test_exact_arguments_and_evidence(self):
        self.invoke("--mode", "ui", "--destination", fixture.SIM)
        command = json.loads(self.request.read_text())
        self.assertEqual([x for x in command if x.startswith("-only-testing:")],
                         ["-only-testing:" + case for case in UI_CHECKS])
        self.assertEqual(command[command.index("-destination") + 1], "platform=iOS Simulator,id=" + fixture.SIM)
        self.assertEqual(command[command.index("-parallel-testing-enabled") + 1], "NO")
        for filename in ("Tests.xcresult", "tests.json", "summary.json", "observation.json", "xcodebuild.log",
                         "diagnose.json", "TMC-UI-Ergebnis.zip"):
            self.assertEqual(len(list(self.results.glob("*-ui-*/" + filename))), 1)

    def test_missing_duplicate_wrong_suite_or_unpassed_case_is_rejected(self):
        for change in (dict(nodeIdentifier=self.cases[1]["nodeIdentifier"]), dict(result="Skipped"),
                       dict(result="Failed"), dict(nodeType="Test Suite"),
                       dict(nodeIdentifier="Other/" + self.cases[0]["nodeIdentifier"].split("/")[-1])):
            altered = dict(self.cases[0], **change)
            with self.assertRaises(ValueError):
                verify_ui(self.summary, {"testNodes": self.cases[1:] + [altered]})
        with self.assertRaises(ValueError):
            verify_ui(self.summary, {"testNodes": self.cases[:-1]})

    def test_skipped_summary_is_rejected(self):
        (self.root / "summary").write_text(json.dumps(dict(self.summary, skippedTests=1)))
        self.invoke("--mode", "ui", "--destination", fixture.SIM, status=1)
        self.assertEqual(len(list(self.results.glob("*/tests.json"))), 1)

    def test_failed_xcode_keeps_test_tree_even_if_summary_invalid(self):
        (self.root / "summary").write_text("unavailable")
        self.invoke("--mode", "ui", "--destination", fixture.SIM, EXIT_CODE="65", status=65)
        self.assertEqual(json.loads(next(self.results.glob("*/tests.json")).read_text()), self.tree)
