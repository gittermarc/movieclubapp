"""Simulated runner and result integrity checks. No system tool or UI process is launched."""
import io
import json
import os
from subprocess import CompletedProcess
from unittest.mock import patch, MagicMock

import review_fixture as f
import review_xcode as xcode
import messen


class ReviewXcodeTests(f.SyntheticCase):
    def test_explicit_debug_simulator_and_exact_method(self):
        for bad in ("iphone", "platform=iOS", "id=" + f.SIM, "booted", "00008130-1234567890ABCDEF"):
            with self.assertRaises(ValueError):
                xcode.command(self.folder, self.folder, bad)
        args = xcode.command(self.folder, self.folder, f.SIM)
        self.assertIn("platform=iOS Simulator,id=" + f.SIM, args)
        self.assertEqual(args[args.index("-configuration") + 1], "Debug")
        self.assertEqual(args[args.index("-parallel-testing-enabled") + 1], "NO")
        self.assertEqual([x for x in args if x.startswith("-only-testing:")],
                         ["-only-testing:filmfreaksUITests/YearReviewPerformanceUITests/testYearReviewMeasurement"])

    def test_unknown_simulator_stops_before_boot(self):
        with patch.object(xcode, "choices", return_value=({f.RUN: "Synthetic"}, False)), patch.object(
                xcode, "configure"), patch("subprocess.run") as boot, patch("subprocess.Popen") as start:
            with self.assertRaises(ValueError):
                xcode.execute(self.folder, self.folder, f.SIM, "quick", f.RUN, {})
            boot.assert_not_called()
            start.assert_not_called()

    def test_missing_initial_language_refuses_launch(self):
        status = {}
        with patch.object(xcode, "choices", return_value=({f.SIM: "Synthetic"}, False)), patch.object(
                xcode, "configure"), patch("subprocess.run"), patch("subprocess.Popen") as start, patch.object(
                xcode, "languages", return_value=None):
            xcode.execute(self.folder, self.folder, f.SIM, "quick", f.RUN, status)
            start.assert_not_called()
            self.assertEqual(status["observationExit"], 3)

    def test_complete_run_uses_single_launch_and_clean_environment(self):
        for mode, count in (("quick", 1), ("full", 15)):
            dst = self.folder / mode
            dst.mkdir()
            child = MagicMock()
            child.__enter__.return_value = child
            child.stdout = io.BytesIO(b"TMC-YearReview-Complete\n" * count + b"** TEST SUCCEEDED **\n")
            child.wait.return_value = 0

            def export(args, **kwargs):
                summary, tree = f.evidence()
                if "export" in args:
                    f.attachments(dst, f.rows(mode))
                    return CompletedProcess(args, 0)
                data = summary if "summary" in args else tree
                return CompletedProcess(args, 0, stdout=json.dumps(data).encode())

            def start(*args, **kwargs):
                (dst / "Measurement.xcresult").mkdir()
                return child

            with patch.object(xcode, "choices", return_value=({f.SIM: "Synthetic"}, False)), patch.object(
                    xcode, "configure"), patch.object(xcode, "languages", return_value=["de", "en"]), patch.dict(
                    os.environ, TMC_DISCOVERY_MODE="full", TEST_RUNNER_TMC_OLD="PRIVATE"), patch(
                    "subprocess.Popen", side_effect=start) as launch, patch("subprocess.run", side_effect=export):
                rc = messen.measure(self.folder, dst, dict(f.ENV, mode=mode), f.SIM, f.RUN)
                self.assertEqual(rc, 0)
                launch.assert_called_once()
                env = launch.call_args.kwargs["env"]
                self.assertNotIn("TMC_DISCOVERY_MODE", env)
                self.assertNotIn("TEST_RUNNER_TMC_OLD", env)
                self.assertEqual(env["TEST_RUNNER_TMC_YEAR_REVIEW_RUN_ID"], f.RUN)
                self.assertEqual(env["TEST_RUNNER_TMC_YEAR_REVIEW_SIMULATOR"], f.SIM)
                status = json.loads((dst / "status.json").read_bytes())
                self.assertTrue(status["valid"])
                self.assertEqual(status["samples"], count)
                self.assertNotIn(f.PRIVATE, (dst / "environment.json").read_text())

    def test_valid_payload_alone_does_not_make_a_valid_run(self):
        def execute(root, dst, uid, mode, run, status):
            status.update(xcodebuildExit=0, observationExit=0)

        for why in ("missing", "extra", "launch", "export", "tree", "diagnostics"):
            dst = self.folder / why
            dst.mkdir()
            rows = f.rows("full")
            if why == "missing":
                rows.pop()
            if why == "extra":
                rows.append(rows[1])
            f.attachments(dst, rows)
            with patch.object(xcode, "execute", side_effect=OSError("test") if why == "launch" else execute), patch.object(
                    xcode, "export", return_value=["tests.json"] if why == "export" else []), patch.object(
                    xcode, "verify_tree", return_value={} if why == "tree" else {"architecture": "arm64"}), patch.object(
                    xcode, "diagnostics", return_value=why != "diagnostics"):
                rc = messen.measure(self.folder, dst, dict(f.ENV, mode="full"), f.SIM, f.RUN)
                self.assertEqual(rc, 1)
                status = json.loads((dst / "status.json").read_bytes())
                self.assertFalse(status["valid"])
                if why == "extra":
                    self.assertEqual(status["matrix"], "invalid")
                if why == "missing":
                    self.assertEqual(status["matrix"], "incomplete")

    def test_complete_tree_required_on_same_device(self):
        for reason in ("device", "physical", "another", "hidden", "duplicate", "run", "warning", "skipped"):
            summary, tree = f.evidence()
            suite = tree["testNodes"][0]["children"][0]["children"][0]
            case = suite["children"][0]
            if reason == "device":
                tree["devices"][0]["deviceId"] = f.RUN
            elif reason == "physical":
                summary["devicesAndConfigurations"][0]["device"]["platform"] = "iOS"
            elif reason == "another":
                case["nodeIdentifier"] = "ShellPerformanceUITests/testCollectionScrollMetrics()"
            elif reason == "hidden":
                suite["result"] = "Failed"
            elif reason == "duplicate":
                suite["children"].append(case)
            elif reason == "run":
                case["children"] = [dict(nodeType="Test Case Run", result="Passed")] * 2
            elif reason == "warning":
                summary["runtimeWarnings"] = ["problem"]
            else:
                summary["skippedTests"] = 1
            (self.folder / "summary.json").write_text(json.dumps(summary))
            (self.folder / "tests.json").write_text(json.dumps(tree))
            with self.assertRaises(ValueError):
                xcode.verify_tree(self.folder, f.SIM)

    def test_diagnostics_detect_language_prefs_restarts_and_diagnostics_72(self):
        for after, line in ((["de", "fr"], ""), (None, ""), (["de", "en"], "CFPrefsPlistSource Path not accessible"),
                            (["de", "en"], "Restarting after unexpected exit, crash, or test timeout"),
                            (["de", "en"], "Failure collecting diagnostics from simulator: Process exited with error 72"),
                            (["de", "en"], "** TEST SUCCEEDED **"), (["de", "en"], "** TEST FAILED **")):
            (self.folder / "xcodebuild.log").write_text("** TEST SUCCEEDED **\n" + line)
            xcode.record(self.folder, ["de", "en"], after)
            status = {}
            self.assertFalse(xcode.diagnostics(self.folder, status))
            self.assertIn("preferencesErrorLines", status["observation"])
            self.assertIn("languageOrderChanged", status["observation"])
