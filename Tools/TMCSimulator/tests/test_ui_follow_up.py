"""Verify the three FIX08 regressions without changing the existing 14-case run."""
import json
import sys
import unittest
import zipfile
import test_simulator as fixture

sys.path.insert(0, str(fixture.RUNNER))
from run import COMPLETION, FOLLOW_UP, UI_CHECKS, verify_ui
from ui_report import ARCHIVE, FILES


class FollowUpUI(unittest.TestCase):
    invoke = fixture.SimulatorOnly.invoke

    def setUp(self):
        fixture.SimulatorOnly.setUp(self)
        self.summary = dict(result="Passed", passedTests=3, failedTests=0, skippedTests=0)
        self.cases = [dict(nodeType="Test Case", result="Passed", nodeIdentifier=name.split("/", 1)[1] + "()")
                      for name in reversed(FOLLOW_UP)]
        self.tree = dict(testNodes=[dict(nodeType="Unit test bundle", children=self.cases)])
        (self.root / "summary").write_text(json.dumps(self.summary))
        (self.root / "tests").write_text(json.dumps(self.tree))

    def test_exact_three_tests_and_simulator_only(self):
        self.assertEqual(len(FOLLOW_UP), 3)
        self.assertEqual(set(FOLLOW_UP), {
            "filmfreaksUITests/ClubHomeMovieNightLifecycleUITests/testCapturedCardActionIsRejectedAfterItsExclusiveFocusEnd",
            "filmfreaksUITests/ClubRatingDraftPresentationUITests/testNewDraftSurvivesResumeAndRelaunchThenExplicitSubmissionUpdatesHome",
            "filmfreaksUITests/AcceptanceCompletionRatingUITests/testExplicitFilmChoiceReachesBegunHomeFocusCompletionAndSaveAndContinue",
        })
        self.assertTrue(set(FOLLOW_UP) < set(UI_CHECKS))
        self.invoke("--mode", "ui3", "--destination", fixture.PHONE, status=1)
        self.assertFalse(self.request.exists())
        self.assertFalse((self.root / "booted").exists())
        output = self.invoke("--mode", "ui3", "--destination", fixture.SIM)
        self.assertIn("Auswahl ui3 bestätigt", output)
        command = json.loads(self.request.read_text())
        self.assertEqual([x for x in command if x.startswith("-only-testing:")],
                         ["-only-testing:" + name for name in FOLLOW_UP])
        self.assertEqual(command[command.index("-destination") + 1], "platform=iOS Simulator,id=" + fixture.SIM)
        self.assertEqual(command[command.index("-parallel-testing-enabled") + 1], "NO")
        self.assertIn("-derivedDataPath", command)

    def test_result_cannot_be_confused_with_ui_or_other_three_cases(self):
        verify_ui(self.summary, self.tree, FOLLOW_UP)
        with self.assertRaises(ValueError):
            verify_ui(self.summary, self.tree)
        for change in (dict(nodeIdentifier=self.cases[1]["nodeIdentifier"]),
                       dict(nodeIdentifier=next(name for name in UI_CHECKS if name not in FOLLOW_UP)),
                       dict(result="Skipped"), dict(result="Failed")):
            with self.assertRaises(ValueError):
                verify_ui(self.summary, dict(testNodes=[*self.cases[1:], dict(self.cases[0], **change)]), FOLLOW_UP)

    def test_reports_keep_failure_exit_and_each_result_folder(self):
        for status in (0, 65):
            self.invoke("--mode", "ui3", "--destination", fixture.SIM, EXIT_CODE=str(status), status=status)
        packages = list(self.results.glob("*-ui3-*/" + ARCHIVE))
        self.assertEqual(len(packages), 2)
        for path in packages:
            self.assertTrue((path.parent / "Tests.xcresult").is_dir())
            with zipfile.ZipFile(path) as archive:
                self.assertEqual(set(archive.namelist()), set(FILES) | {"diagnose.json"})
                self.assertTrue(json.loads(archive.read("diagnose.json"))["scope"].endswith(" · ui3"))
                self.assertEqual(json.loads(archive.read("tests.json")), self.tree)

    def test_incomplete_three_case_result_is_retained_and_rejected(self):
        self.cases.pop()
        (self.root / "tests").write_text(json.dumps(self.tree))
        self.invoke("--mode", "ui3", "--destination", fixture.SIM, status=1)
        self.assertEqual(len(list(self.results.glob("*-ui3-*/" + ARCHIVE))), 1)

    def test_only_completion_on_a_simulator_with_its_own_result(self):
        expected = ("filmfreaksUITests/AcceptanceCompletionRatingUITests/"
                    "testExplicitFilmChoiceReachesBegunHomeFocusCompletionAndSaveAndContinue")
        self.assertEqual(COMPLETION, (expected,))
        self.invoke("--mode", "ui1", "--destination", fixture.PHONE, status=1)
        self.assertFalse((self.root / "booted").exists())
        self.assertFalse(self.request.exists())
        self.cases[:] = [case for case in self.cases if case["nodeIdentifier"].startswith("AcceptanceCompletion")]
        (self.root / "tests").write_text(json.dumps(self.tree))
        (self.root / "summary").write_text(json.dumps(dict(self.summary, passedTests=1)))
        output = self.invoke("--mode", "ui1", "--destination", fixture.SIM)
        self.assertIn("Auswahl ui1 bestätigt · 1 UI-Test bestanden.", output)
        command = json.loads(self.request.read_text())
        self.assertEqual([x for x in command if x.startswith("-only-testing:")], ["-only-testing:" + expected])
        self.assertIn("platform=iOS Simulator,id=" + fixture.SIM, command)
        self.assertIn("-derivedDataPath", command)
        path, = self.results.glob("*-ui1-*/" + ARCHIVE)
        with zipfile.ZipFile(path) as archive:
            self.assertTrue(json.loads(archive.read("diagnose.json"))["scope"].endswith(" · ui1"))
            self.assertEqual(json.loads(archive.read("tests.json")), self.tree)

    def test_ui1_rejects_a_passed_neighbour_and_keeps_failures(self):
        wrong = next(c for c in self.cases if not c["nodeIdentifier"].startswith("AcceptanceCompletion"))
        (self.root / "tests").write_text(json.dumps(dict(testNodes=[wrong])))
        (self.root / "summary").write_text(json.dumps(dict(self.summary, passedTests=1)))
        self.invoke("--mode", "ui1", "--destination", fixture.SIM, status=1)
        self.invoke("--mode", "ui1", "--destination", fixture.SIM, EXIT_CODE="65", status=65)
        self.assertEqual(len(list(self.results.glob("*-ui1-*/" + ARCHIVE))), 2)
