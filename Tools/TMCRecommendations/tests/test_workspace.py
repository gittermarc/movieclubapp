"""Exercise copy boundaries and guarded output without starting any process."""
from datetime import datetime, timezone
from hashlib import sha256
import json
from pathlib import Path
from unittest.mock import patch

import synthetic as s
import discovery_workspace as workspace
from project import PROJECT, SCHEME, PLAN, SOURCES, UI
from simulators import choose


class WorkspaceTests(s.SyntheticCase):
    def setUp(self):
        super().setUp()
        self.source = self.folder / "Synthetic Project"
        for name in SOURCES:
            (self.source / name).mkdir(parents=True)
        for file in ("project.pbxproj", f"xcshareddata/xcschemes/{SCHEME}.xcscheme"):
            rel = Path(PROJECT) / file
            target = self.source / rel
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes((workspace.ROOT / rel).read_bytes())
        self.plan = self.source / (PLAN + ".xctestplan")
        self.plan.write_bytes((workspace.ROOT / self.plan.name).read_bytes())
        self.swift = [f"{SCHEME}/Movie.swift", "filmfreaksTests/Example.swift",
                      f"{UI}/RecommendationPerformanceUITests.swift", f"{UI}/ShellPerformanceUITests.swift"]
        for file in self.swift:
            body = "func testDiscoveryPerformance() {}" if "Recommendation" in file else "// SYNTHETIC"
            (self.source / file).write_text(body)

    def test_scoped_plan_and_sha256_leave_original_unchanged(self):
        original = self.plan.read_bytes()
        expected = sha256()
        for file in self.swift:
            expected.update(file.encode() + b"\0" + sha256((self.source / file).read_bytes()).digest())
        for mode in ("full", "quick"):
            with workspace.isolated_copy(self.source, mode) as (scratch, digest):
                self.assertEqual(self.plan.read_bytes(), original)
                self.assertNotEqual(self.source, scratch)
                self.assertEqual(digest, expected.hexdigest())
                config = json.loads((scratch / self.plan.name).read_bytes())
                cfg, = config["configurations"]
                self.assertEqual(cfg["options"]["environmentVariableEntries"],
                                 [{"key": "TMC_DISCOVERY_MODE", "value": mode}])
                self.assertEqual(config["defaultOptions"]["userAttachmentLifetime"], "keepAlways")
                self.assertNotIn("testTimeoutsEnabled", config["defaultOptions"])
                self.assertEqual([x["target"]["name"] for x in config["testTargets"]], [UI])
            self.assertFalse(scratch.exists())
            self.assertEqual(self.plan.read_bytes(), original)

    def test_reject_links_or_modified_language(self):
        link = self.source / UI / "Link.swift"
        link.symlink_to(self.source / self.swift[0])
        with self.assertRaises(ValueError), workspace.isolated_copy(self.source, "quick"):
            self.fail("Verlinkte Quellen akzeptiert")
        link.unlink()
        doc = json.loads(self.plan.read_bytes())
        doc["defaultOptions"]["language"] = "de"
        self.plan.write_text(json.dumps(doc))
        with self.assertRaises(ValueError), workspace.isolated_copy(self.source, "full"):
            self.fail("Sprachvorgabe akzeptiert")

    def test_preserve_existing_results_and_reject_indirection(self):
        start = datetime(2026, 12, 18, tzinfo=timezone.utc)
        base = self.folder / "Output"
        first = workspace.destination_folder(base, start, "quick", "0123456789ab")
        record = first / "SUMMARY.md"
        record.write_text("SYNTHETIC")
        with self.assertRaises(FileExistsError):
            workspace.destination_folder(base, start, "quick", "0123456789ab")
        self.assertEqual(record.read_text(), "SYNTHETIC")
        link = self.folder / "Link"
        link.symlink_to(base)
        for target in (link, workspace.ROOT):
            with self.assertRaises(ValueError):
                workspace.destination_folder(target, start, "full", "0123456789ab")

    def test_only_simulator_inventory_ids_can_be_selected(self):
        available = {s.SIMULATOR: "Synthetic"}
        with patch("simulators.choices", return_value=(available, False)):
            self.assertIsNone(choose(self.source, None, True))
            self.assertEqual(choose(self.source, s.SIMULATOR.lower(), False), s.SIMULATOR)
            for wrong in ("name=iPhone", "platform=iOS", "10000000-0000-0000-0000-000000000001"):
                with self.assertRaises(ValueError):
                    choose(self.source, wrong, False)
