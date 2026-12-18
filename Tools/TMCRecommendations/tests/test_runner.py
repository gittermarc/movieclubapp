"""SYNTHETIC output from mocked Apple tools. No simulator or test process starts."""
import json
from pathlib import Path
from subprocess import CompletedProcess
from unittest.mock import patch, MagicMock

import synthetic as s
import discovery_xcode as xcode
import messen


class RunnerTests(s.SyntheticCase):
    def test_only_one_specific_debug_simulator_test(self):
        with self.assertRaises(ValueError):
            xcode.command(self.folder, self.folder, "platform=iOS,name=iPhone")
        args = xcode.command(self.folder, self.folder, s.SIMULATOR)
        self.assertIn("platform=iOS Simulator,id=" + s.SIMULATOR, args)
        self.assertEqual(args[args.index("-configuration") + 1], "Debug")
        self.assertEqual(args[args.index("-parallel-testing-enabled") + 1], "NO")
        self.assertEqual([x for x in args if x.startswith("-only-testing:")],
                         ["-only-testing:filmfreaksUITests/RecommendationPerformanceUITests/testDiscoveryPerformance"])

    def test_wrong_device_or_test_tree_rejected(self):
        for change in ("device", "tree", "skipped", "failed", "total"):
            with self.subTest(change=change):
                summary, tree = s.summary(), s.test_tree()
                if change == "device":
                    summary["devicesAndConfigurations"][0]["device"]["deviceId"] = "other"
                elif change == "tree":
                    tree["testNodes"][0]["children"][0]["nodeIdentifier"] = "ShellPerformanceUITests/testOther()"
                elif change == "total":
                    summary["totalTestCount"] = 2
                else:
                    summary[change + "Tests"] = 1
                (self.folder / "summary.json").write_text(json.dumps(summary))
                (self.folder / "tests.json").write_text(json.dumps(tree))
                self.assertFalse(xcode.successful_test(self.folder, s.SIMULATOR))

    def test_unreadable_language_prevents_launch(self):
        status = {}
        with patch("subprocess.run"), patch("subprocess.Popen") as launch, patch.object(
                xcode, "languages", return_value=None):
            xcode.execute(self.folder, self.folder, s.SIMULATOR, "quick", status)
        launch.assert_not_called()
        self.assertEqual(status["observationExit"], 3)
        self.assertEqual(xcode.export(self.folder), ["Measurement.xcresult"])

    def test_mocked_end_to_end_and_independent_failure_gates(self):
        for issue in ("none", "language", "preferences", "missing", "tree", "xcode", "export"):
            with self.subTest(issue=issue):
                folder = self.folder / issue
                args = self.simulate(folder, issue)
                result, = folder.iterdir()
                status = json.loads((result / "status.json").read_bytes())
                good = issue == "none"
                self.assertEqual((args, status["valid"]), (0 if good else 1, good))
                self.assertEqual(status["samples"], 2 if issue == "missing" else 3)
                self.assertEqual(status["testPassed"], issue not in ("tree", "export"))
                self.assertEqual(status["observationExit"], 2 if issue in ("language", "preferences") else 0)
                self.assertEqual(status["xcodebuildExit"], 65 if issue == "xcode" else 0)
                self.assertTrue((result / "PR11-Messwerte.zip").is_file())
                if not good:
                    self.assertIn("UNGÜLTIG", (result / "SUMMARY.md").read_text())

    def simulate(self, folder, issue):
        def fake_tool(argv, **kwargs):
            if argv[1] == "simctl":
                self.assertEqual(argv[2:], ["bootstatus", s.SIMULATOR, "-b"])
                return CompletedProcess(argv, 0)
            self.assertEqual(argv[1], "xcresulttool")
            if argv[2] == "export":
                dest = Path(argv[argv.index("--output-path") + 1])
                samples = list(s.fixture())
                s.write_samples(dest.parent, samples[:2] if issue == "missing" else samples)
                return CompletedProcess(argv, 0)
            if argv[4] == "summary":
                return CompletedProcess(argv, 0, stdout=json.dumps(s.summary()).encode())
            tree = s.test_tree() if issue != "tree" else {}
            return CompletedProcess(argv, int(issue == "export"), stdout=json.dumps(tree).encode())

        def fake_launch(argv, **kwargs):
            self.assertEqual(kwargs["env"]["TEST_RUNNER_TMC_DISCOVERY_MODE"], "quick")
            self.assertNotIn("TEST_RUNNER_TMC_PERFORMANCE_MODE", kwargs["env"])
            self.assertNotIn("TMC_PERFORMANCE_MODE", kwargs["env"])
            Path(argv[argv.index("-resultBundlePath") + 1]).mkdir()
            child = MagicMock()
            child.__enter__.return_value = child
            child.wait.return_value = 65 if issue == "xcode" else 0
            child.stdout = [b"TMC-Discovery-Complete\n"] * 3
            if issue == "preferences":
                child.stdout.append(b"CFPrefsPlistSource Path not accessible\n")
            return child

        stale = {"TEST_RUNNER_TMC_PERFORMANCE_MODE": "full", "TMC_PERFORMANCE_MODE": "full"}
        langs = [["de"], ["en"] if issue == "language" else ["de"]]
        with patch.dict("os.environ", stale), patch("subprocess.run", side_effect=fake_tool), \
                patch("subprocess.check_output", return_value="SYNTHETIC"), \
                patch("subprocess.Popen", side_effect=fake_launch), \
                patch("platform.mac_ver", return_value=("Synthetic", (), "")), \
                patch.object(xcode, "languages", side_effect=langs):
            return messen.measure(self.folder, "0" * 64, s.SIMULATOR, "quick", folder)

    def test_interrupt_returns_130_and_keeps_incomplete_evidence(self):
        base = self.folder / "interrupt"
        with patch("subprocess.check_output", return_value="SYNTHETIC"), \
                patch("platform.mac_ver", return_value=("Synthetic", (), "")), \
                patch.object(xcode, "execute", side_effect=KeyboardInterrupt):
            self.assertEqual(messen.measure(self.folder, "0" * 64, s.SIMULATOR, "full", base), 130)
        result, = base.iterdir()
        status = json.loads((result / "status.json").read_bytes())
        self.assertFalse(status["valid"])
        self.assertEqual(status["expected"], 45)
        self.assertEqual(status["runIssue"], "KeyboardInterrupt")
        self.assertEqual((result / "samples.jsonl").read_bytes(), b"")
