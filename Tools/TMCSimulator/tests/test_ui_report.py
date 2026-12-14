"""Use only synthetic crash reports and the throwaway simulator runner."""
import json
import os
import sys
import unittest
import zipfile
from unittest.mock import patch
import test_simulator as fixture

sys.path.insert(0, str(fixture.RUNNER))
from crash_report import APP, collect
from ui_report import ARCHIVE, FILES, finish_ui, package


class SimulatorReport(unittest.TestCase):
    setUp = fixture.SimulatorOnly.setUp
    invoke = fixture.SimulatorOnly.invoke

    def report(self, suffix, **updates):
        directory = self.root / "Library/Logs/DiagnosticReports"
        directory.mkdir(parents=True, exist_ok=True)
        path = directory / f"filmfreaks-2026-12-13-{suffix}.ips"
        body = dict(procName="filmfreaks", bundleInfo=dict(CFBundleIdentifier=APP),
                    procPath=f"/Users/demo/CoreSimulator/Devices/{fixture.SIM}/data/filmfreaks",
                    exception=dict(type="EXC_BAD_ACCESS", signal="SIGSEGV"),
                    usedImages=[dict(name="SwiftUI"), dict(name="filmfreaks.debug.dylib")],
                    faultingThread=1, threads=[{}, dict(frames=[dict(imageIndex=0, symbol="update")] * 40
                        + [dict(imageIndex=1, symbol="mount", imageOffset=121)])],
                    lastExceptionBacktrace=[dict(imageIndex=0, symbol="prepare")])
        body.update(updates)
        path.write_text('{"incident":"private"}\n' + json.dumps(body))
        return path

    def test_scoped_report_filters_process_device_time_and_paths(self):
        self.report(10, procName="other")
        self.report(11, bundleInfo=dict(CFBundleIdentifier="other"))
        self.report(12, procPath="/CoreSimulator/Devices/" + self.other + "/data/filmfreaks")
        self.report(13, procPath="/Applications/filmfreaks")
        self.report(14).write_text("unavailable")
        os.utime(self.report(15), (2, 2))
        current = self.report(16)
        (current.parent / "filmfreaks-2026-12-13-17.ips").symlink_to(current)
        timestamp = current.stat().st_mtime_ns
        reports = collect(current.parent, fixture.SIM.lower(), 3_000_000_000, timestamp)
        self.assertEqual(len(reports), 1)
        self.assertEqual(reports[0]["frameCount"], 41)
        self.assertEqual(reports[0]["stack"][-1]["symbol"], "mount")
        self.assertEqual(reports[0]["lastException"][0]["symbol"], "prepare")
        self.assertNotIn("private", json.dumps(reports))
        self.assertNotIn("Users", json.dumps(reports))
        self.assertEqual(collect(current.parent, fixture.SIM, timestamp + 1, timestamp + 100), [])

    def test_bundle_includes_limited_stack_only_on_matching_marker(self):
        self.report(20, procPath="", coalitionName="com.apple.CoreSimulator.SimDevice." + fixture.SIM)
        with patch("ui_report.Path.home", return_value=self.root):
            for triggered in (False, True):
                folder = self.root / str(triggered)
                folder.mkdir()
                (folder / "xcodebuild.log").write_text(f"error: test : {APP} crashed" if triggered else "")
                (folder / "tests.json").symlink_to(self.plan)
                (folder / "private.txt").write_text("excluded")
                package(folder, fixture.SIM, 0)
                with zipfile.ZipFile(folder / ARCHIVE) as archive:
                    self.assertEqual(set(archive.namelist()), {"xcodebuild.log", "diagnose.json"})
                    data = json.loads(archive.read("diagnose.json"))
                    self.assertEqual(len(data["reports"]), int(triggered))
                    self.assertEqual(data["logMarkers"]["appCrashErrors"], int(triggered))
                    self.assertIn("tests.json", data["missingFiles"])

    def test_runner_restarts_and_diagnostics_are_distinct_from_app_crashes(self):
        log = ("Restarting after unexpected exit, crash, or test timeout\n" * 2
               + "Failure collecting diagnostics from simulator: Process exited with error 72\n")
        (self.root / "xcodebuild.log").write_text(log)
        with patch("ui_report.collect", return_value=[]):
            package(self.root, fixture.SIM, 0)
        with zipfile.ZipFile(self.root / ARCHIVE) as archive:
            data = json.loads(archive.read("diagnose.json"))
        self.assertEqual(data["logMarkers"], dict(appCrashErrors=0, eventLoopWarnings=0,
                                                  restarts=2, diagnosticsExit72=1))
        self.assertIn("2 Neustartmeldungen", data["status"])
        self.assertIn("kein expliziter App-Absturz", data["status"])
        self.assertIn("Fehler 72", data["status"])
        self.assertEqual(data["reports"], [])

    def test_failure_retains_exit_code_and_separate_build_folder(self):
        for _ in range(2):
            self.invoke("--mode", "ui", "--destination", fixture.SIM, EXIT_CODE="65", status=65)
            command = json.loads(self.request.read_text())
            directory = command[command.index("-resultBundlePath") + 1].rsplit("/", 1)[0]
            self.assertEqual(command[command.index("-derivedDataPath") + 1], directory + "/DerivedData")
        archives = list(self.results.glob("*-ui-*/" + ARCHIVE))
        self.assertEqual(len(archives), 2)
        for name in archives:
            with zipfile.ZipFile(name) as archive:
                self.assertEqual(set(archive.namelist()), set(FILES) | {"diagnose.json"})
                self.assertIsNone(archive.testzip())

    def test_existing_archive_not_overwritten(self):
        (self.root / ARCHIVE).write_bytes(b"keep")
        finish_ui(self.root, fixture.SIM, 0)
        self.assertEqual((self.root / ARCHIVE).read_bytes(), b"keep")

    def test_quick_stays_unchanged(self):
        self.invoke("--mode", "quick", "--destination", fixture.SIM)
        self.assertNotIn("-derivedDataPath", json.loads(self.request.read_text()))
        self.assertFalse(list(self.results.glob("*/" + ARCHIVE)))
