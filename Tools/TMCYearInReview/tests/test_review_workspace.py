"""Filesystem, tool metadata, opt-in and cleanup checks. All test data belongs to this process."""
from datetime import datetime, timezone
from hashlib import sha256
import json
from pathlib import Path
import shutil
import sys
from unittest.mock import patch

import review_fixture as f
import messen
import review_workspace as workspace
from project import temporary_workspace
from simulators import choose


class ReviewWorkspaceTests(f.SyntheticCase):
    def setUp(self):
        super().setUp()
        self.source = self.folder / "Projekt mit Leerzeichen"
        for name in workspace.PINS:
            dst = self.source / name
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(workspace.ROOT / name, dst)
        for name in ("filmfreaksTests/Unit.swift", "filmfreaksUITests/ShellPerformanceUITests.swift"):
            dst = self.source / name
            dst.parent.mkdir(parents=True, exist_ok=True)
            dst.write_text("// Synthetic source tree for the workspace test")
        self.plan = self.source / workspace.PLAN_FILE

    def test_scoped_plan_and_template_only_in_disposable_target(self):
        original = self.plan.read_bytes()
        source_tree = {p.relative_to(self.source): p.read_bytes() for p in self.source.rglob("*") if p.is_file()}
        for mode in ("full", "quick"):
            with workspace.isolated_copy(self.source) as (root, digest, template):
                variables = workspace.environment(mode, f.RUN, f.SIM)
                workspace.configure(root, variables)
                self.assertEqual(self.plan.read_bytes(), original)
                path = root / workspace.UI / (workspace.SUITE + ".swift")
                self.assertEqual(sha256(path.read_bytes()).hexdigest(), template)
                self.assertFalse((self.source / path.relative_to(root)).exists())
                doc = json.loads((root / workspace.PLAN_FILE).read_bytes())
                cfg, = doc["configurations"]
                self.assertEqual({x["key"]: x["value"] for x in cfg["options"]["environmentVariableEntries"]},
                                 {"TMC_YEAR_REVIEW_MODE": mode, "TMC_YEAR_REVIEW_RUN_ID": f.RUN,
                                  "TMC_YEAR_REVIEW_SIMULATOR": f.SIM})
                self.assertEqual(doc["defaultOptions"]["userAttachmentLifetime"], "keepAlways")
                self.assertNotIn("testTimeoutsEnabled", doc["defaultOptions"])
                target, = doc["testTargets"]
                self.assertFalse(target["parallelizable"])
                self.assertEqual(target["target"]["name"], "filmfreaksUITests")
                computed = sha256()
                for name in sorted(p for p in source_tree if p.suffix == ".swift"):
                    computed.update(str(name).encode() + b"\0" + sha256(source_tree[name]).digest())
                self.assertEqual(digest, computed.hexdigest())
            self.assertFalse(root.exists())
            self.assertEqual(source_tree, {p.relative_to(self.source): p.read_bytes()
                                           for p in self.source.rglob("*") if p.is_file()})

    def test_changed_plan_recipe_and_duplicate_measurement_refused(self):
        for name in workspace.PINS:
            path = self.source / name
            saved = path.read_bytes()
            path.write_bytes(saved + b" ")
            with self.assertRaises(ValueError):
                workspace.verify_inputs(self.source, True)
            path.write_bytes(saved)
        duplicate = self.source / workspace.UI / "Extra.swift"
        duplicate.write_text("final class YearReviewPerformanceUITests: XCTestCase {}")
        with self.assertRaises(ValueError), workspace.isolated_copy(self.source):
            self.fail("Doppelter Test akzeptiert")

    def test_indirect_source_and_input_rejected(self):
        source = self.folder / "link"
        source.symlink_to(self.source, target_is_directory=True)
        with self.assertRaises(ValueError), workspace.isolated_copy(source):
            self.fail("Verlinktes Projekt akzeptiert")
        (self.source / workspace.UI / "Link.swift").symlink_to(self.plan)
        with self.assertRaises(ValueError), workspace.isolated_copy(self.source):
            self.fail("Verlinkte Quelle akzeptiert")

    def test_lost_ownership_keeps_disposable_copy(self):
        with patch("tempfile.tempdir", str(self.folder)), self.assertRaises(ValueError):
            with temporary_workspace() as root:
                marker, = root.glob(".tmc-*-workspace")
                marker.write_text("changed")
        self.assertTrue(root.exists())
        self.assertTrue(marker.exists())

    def test_existing_results_preserved_and_no_output_in_original(self):
        start = datetime(2026, 12, 20, tzinfo=timezone.utc)
        base = self.folder / "Results"
        first = workspace.results(base, start, "quick", f.RUN)
        record = first / "SUMMARY.md"
        record.write_text("Keep")
        with self.assertRaises(FileExistsError):
            workspace.results(base, start, "quick", f.RUN)
        self.assertEqual(record.read_text(), "Keep")
        redirect = self.folder / "Indirection"
        redirect.symlink_to(first, target_is_directory=True)
        for path in (redirect, workspace.ROOT):
            with self.assertRaises(ValueError):
                workspace.results(path, start, "full", f.RUN)

    def test_check_runs_without_xcode_in_both_modes(self):
        for mode in ("quick", "full"):
            with patch.object(messen, "ROOT", self.source), patch.object(sys, "argv",
                    ["messen.py", "--mode", mode, "--check"]), patch("subprocess.run") as run, patch(
                    "subprocess.Popen") as launch:
                self.assertEqual(messen.main(), 0)
                run.assert_not_called()
                launch.assert_not_called()

    def test_only_simulator_inventory_and_known_modes(self):
        with patch("simulators.choices", return_value=({f.SIM: "Synthetic"}, False)):
            self.assertIsNone(choose(self.source, None, True))
            self.assertEqual(choose(self.source, f.SIM.lower(), False), f.SIM)
            for wrong in ("name=iPhone", "platform=iOS", f.RUN):
                with self.assertRaises(ValueError):
                    choose(self.source, wrong, False)
        for bad in ("discovery", "shell", "", "ui"):
            with self.assertRaises(ValueError):
                workspace.environment(bad, f.RUN, f.SIM)

    def test_versions_environment_without_host_or_path(self):
        with patch("subprocess.check_output", return_value="Xcode 27.1\nBuild version 18B63\n"), patch(
                "platform.mac_ver", return_value=("26.7.3", (), "arm64")):
            env = messen.metadata(self.folder, "1" * 64, "2" * 64, f.RUN, "full", datetime.now(timezone.utc))
        self.assertEqual(env["xcode"], "27.1")
        self.assertEqual(env["xcodeBuild"], "18B63")
        self.assertNotIn(f.RUN, json.dumps(env))
        self.assertNotIn(str(self.folder), json.dumps(env))
