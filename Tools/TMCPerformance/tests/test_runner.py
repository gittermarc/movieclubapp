"""Rehearse the CLI with local command doubles, never with an installed Xcode."""
import csv
import json
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import unittest
from zipfile import ZipFile

from support import DEVICE, DEVICES, RUNNER, project_at
from project import build_copy, temporary_workspace
from xcode import parse_destinations


STUB = """#!/usr/bin/env python3
import json, os, sys
from pathlib import Path
sys.dont_write_bytecode = True
sys.path.insert(0, os.environ["TMC_STUB"])
from support import attach, DEVICES, records
argv = sys.argv
if "-showdestinations" in argv:
    assert Path("TMC-Deutsch.xctestplan").is_file()
    print(DEVICES)
elif "-version" in argv:
    print("Xcode SIMULATED")
elif "-resultBundlePath" in argv:
    plan = json.loads(Path("TMC-Deutsch.xctestplan").read_text())
    config = plan["configurations"][0]
    assert plan["defaultOptions"]["userAttachmentLifetime"] == "keepAlways"
    if os.environ["MODE"] == "full":
        assert plan["defaultOptions"]["testTimeoutsEnabled"] is False
    else:
        assert "testTimeoutsEnabled" not in plan["defaultOptions"]
    assert config["options"]["environmentVariableEntries"][0]["value"] == os.environ["TEST_RUNNER_TMC_PERFORMANCE_MODE"]
    assert sum(arg.startswith("-only-testing:filmfreaksUITests/ShellPerformanceUITests/") for arg in argv) == 2
    bundle = Path(argv[argv.index("-resultBundlePath") + 1])
    bundle.mkdir()
    (bundle / "scratch.txt").write_text(str(Path.cwd()))
    print("TMC-Sample-Complete")
    sys.exit(65 if os.getenv("FAILURE") else 0)
elif "attachments" in argv:
    attach(Path(argv[argv.index("--output-path") + 1]), records(os.environ["MODE"]))
elif "summary" in argv:
    print(json.dumps(dict(result="Passed", passedTests=2, failedTests=0, skippedTests=0)))
elif "metrics" in argv:
    rows = [{"displayName":"Clock", "unitOfMeasurement":"s", "measurements":[1,2,6]}]
    if "--test-id" in argv:
        rows.append({"metric":{"name":"Memory", "unit":{"symbol":"MB"}}, "values":[{"value":73.2}]})
    print(json.dumps(rows))
else:
    sys.exit(29)
"""


class Runner(unittest.TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.source = Path(tmp.name).resolve()
        project_at(self.source)
        self.results = self.source / "Ergebnisse & Prüfungen"

    def run_stub(self, mode, fail=False):
        for name in ("xcodebuild", "xcrun"):
            path = self.source / name
            path.write_text(STUB)
            path.chmod(0o700)
        env = dict(os.environ, PATH=str(self.source) + os.pathsep + os.environ["PATH"],
                   TMC_STUB=str(RUNNER / "tests"), MODE=mode, FAILURE="yes" if fail else "")
        args = ["bash", str(RUNNER / "MEASURE.command"), "--destination", DEVICE, "--mode",
                mode, "--project", str(self.source), "--output", str(self.results)]
        result = subprocess.run(args, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        self.assertEqual(result.returncode, 65 if fail else 0, result.stdout)
        self.assertIn("Stichprobe 1/", result.stdout)
        self.assertEqual((self.source / "TMC-Deutsch.xctestplan").read_text(), "Lokal")

    def test_roundtrip_short_full_unique_and_private(self):
        for mode in ("quick", "full"):
            self.run_stub(mode)
        self.assertEqual(len(list(self.results.iterdir())), 2)
        for folder in self.results.iterdir():
            native = folder / "Measurement.xcresult/scratch.txt"
            self.assertFalse(Path(native.read_text()).exists())
            with ZipFile(folder / "PR5-Messwerte.zip") as archive:
                status = json.loads(archive.read("status.json"))
                self.assertTrue(status["valid"])
                self.assertEqual(status["samples"], 6 if "-quick-" in folder.name else 60)
                self.assertEqual(status["nativeSeries"], 2)
                self.assertEqual(status["nativeSource"], "XCScroll.json")
                self.assertTrue((folder / "XCMetrics.json").is_file())
                self.assertFalse((folder / "XCScrollTarget.json").is_file())
                for member in archive.namelist():
                    self.assertNotIn(DEVICE.encode(), archive.read(member))
                self.assertIn("1.50 ± 0.00", archive.read("SUMMARY.md").decode())
                self.assertEqual(json.loads(archive.read("scroll.json"))[0]["median"], 2.0)
                rows = list(csv.DictReader(archive.read("summary.csv").decode().splitlines()))
                self.assertEqual(next(row["unit"] for row in rows if row["metric"] == "scrollHeightPoints"), "pt")
                metric = next(item for item in rows if item["metric"] == "storeMS")
                self.assertEqual(float(metric["MAD"]), 1.0)
                self.assertEqual(float(metric["median"]), 2.0 if "-quick-" in folder.name else 3.0)

    def test_failed_xcode_keeps_bundle_but_marks_invalid(self):
        self.run_stub("quick", fail=True)
        folder = next(self.results.iterdir())
        self.assertTrue((folder / "Measurement.xcresult").is_dir())
        self.assertFalse(json.loads((folder / "status.json").read_text())["valid"])

    def test_eligible_destinations(self):
        self.assertEqual(list(parse_destinations(DEVICES)), [DEVICE, "00008101-0123456789ABCDEF"])
        with self.assertRaises(ValueError):
            parse_destinations("Ineligible destinations only")

    def test_missing_plan_is_supplied_in_copy(self):
        original = self.source / "TMC-Deutsch.xctestplan"
        original.unlink()
        with temporary_workspace() as scratch:
            build_copy(self.source, scratch, "quick")
            self.assertTrue((scratch / original.name).is_file())
        self.assertFalse(original.exists())

    def test_marked_cleanup_rejects_replaced_marker(self):
        import shutil
        with self.assertRaises(ValueError):
            with temporary_workspace() as folder:
                self.addCleanup(shutil.rmtree, folder)
                (folder / ".tmc-pr4-workspace").write_text("wrong")
        self.assertTrue(folder.is_dir())

    def test_links_refused(self):
        (self.source / "filmfreaks/linked").symlink_to(self.source)
        with temporary_workspace() as scratch, self.assertRaises(ValueError):
            build_copy(self.source, scratch, "quick")
