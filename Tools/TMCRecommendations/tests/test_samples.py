"""SYNTHETIC readings. Verify rejection and statistics independently of Xcode."""
import csv
import json
from zipfile import ZipFile

import synthetic as s
from discovery_report import report
from discovery_samples import collect, validate


class SampleTests(s.SyntheticCase):
    def test_complete_full_matrix_and_manual_robust_statistics(self):
        rows = list(s.fixture("full"))
        s.write_samples(self.folder, reversed(rows))
        samples, status = collect(self.folder, "full")
        self.assertEqual(status, "complete")
        self.assertEqual((len(samples), len({r["sessionID"] for r in samples})), (45, 15))
        env = dict(synthetic=True, xcode="Synthetic", host="Synthetic", startedUTC="test",
                   mode="full", swiftSHA256="0" * 64)
        run = dict(valid=True, samples=45, expected=45)
        (self.folder / "xcodebuild.log").write_text("PRIVATE")
        (self.folder / "observation.json").write_text("{}")
        report(self.folder, env, run, samples)
        with ZipFile(self.folder / "PR11-Messwerte.zip") as archive:
            self.assertEqual(set(archive.namelist()), {"SUMMARY.md", "summary.csv", "samples.jsonl",
                                                      "environment.json", "status.json", "observation.json"})
            self.assertIn("SYNTHETISCH", archive.read("SUMMARY.md").decode())
            self.assertEqual([json.loads(r) for r in archive.read("samples.jsonl").splitlines()], rows)
            self.assertEqual(json.loads(archive.read("environment.json"))["windowWidth"], 320)
            results = list(csv.DictReader(archive.read("summary.csv").decode().splitlines()))
            opening = [r for r in results if r["metric"] == "openMS"]
            self.assertEqual(len(opening), 9)
            for entry in opening:
                self.assertEqual([entry[k] for k in ("unit", "n", "median", "MAD", "min", "max")],
                                 ["ms", "5", "10", "3", "4", "42"])
            self.assertFalse(any(r["cache"] == "ram" and r["metric"] == "profileMS" for r in results))
        with self.assertRaises(FileExistsError):
            report(self.folder, env, run, samples)

    def test_plain_json_and_missing_sample_are_distinct(self):
        target = s.write_samples(self.folder, s.fixture(), with_manifest=False)
        self.assertEqual(collect(self.folder, "quick")[1], "complete")
        (target / "result-1.json").unlink()
        samples, status = collect(self.folder, "quick")
        self.assertEqual((status, len(samples)), ("incomplete", 2))

    def test_reject_wrong_state_or_synthesized_timing(self):
        for cache, key, wrong in [
            ("empty", "profileMS", 0), ("disk", "filterMS", -1), ("empty", "openMS", float("nan")),
            ("disk", "hittableMS", float("inf")), ("empty", "sourceCalls", 0), ("disk", "diskHits", False),
            ("disk", "sourceCalls", 1), ("ram", "rankRuns", 1), ("ram", "replenished", 0),
            ("ram", "localSourceCalls", 1), ("ram", "localRankRuns", 1), ("ram", "hideMS", None),
            ("ram", "windowWidth", 0), ("empty", "watched", 79), ("empty", "visible", 11)
        ]:
            with self.subTest(key=key):
                row = s.row(cache)
                row["metrics"][key] = wrong
                with self.assertRaises(ValueError):
                    validate(row, "quick")
        row = s.row("empty")
        del row["metrics"]["rankMS"]
        with self.assertRaises(ValueError):
            validate(row, "quick")

    def test_reject_mode_version_configuration_and_personal_fields(self):
        for key, wrong in [("mode", "full"), ("responseVersion", 2), ("dataVersion", True),
                           ("simulator", False), ("buildConfiguration", "Release"),
                           ("iteration", 2), ("count", 5000), ("title", "not in protocol")]:
            with self.subTest(key=key):
                row = s.row("ram")
                row[key] = wrong
                with self.assertRaises(ValueError):
                    validate(row, "quick")

    def test_reject_duplicate_and_unpaired_sessions_or_changed_environment(self):
        for reason in ("duplicate", "mismatch", "reused", "device", "os", "window"):
            with self.subTest(reason=reason):
                folder = self.folder / reason
                folder.mkdir()
                rows = list(s.fixture("full"))
                if reason == "duplicate":
                    rows.append(rows[1])
                elif reason == "mismatch":
                    rows[1]["sessionID"] = rows[3]["sessionID"]
                elif reason == "reused":
                    for row in rows[3:6]:
                        row["sessionID"] = rows[0]["sessionID"]
                elif reason == "window":
                    rows[4]["metrics"]["windowWidth"] = 1024
                else:
                    rows[10][reason] = "changed"
                s.write_samples(folder, rows)
                self.assertEqual(collect(folder, "full")[1], "invalid")

    def test_reject_unsafe_and_duplicate_attachments(self):
        target = s.write_samples(self.folder, s.fixture())
        manifest = target / "manifest.json"
        doc = json.loads(manifest.read_bytes())
        items = doc[0]["attachments"]
        for unsafe in ("../outside", "/absolute", "sub/file", "result-1.dat"):
            items[0]["exportedFileName"] = unsafe
            manifest.write_text(json.dumps(doc))
            self.assertEqual(collect(self.folder, "quick")[1], "invalid")
        items[0]["exportedFileName"] = "result-0.dat"
        manifest.write_text(json.dumps(doc))
        path = target / "result-0.dat"
        saved = self.folder / "saved"
        path.rename(saved)
        path.symlink_to(saved)
        self.assertEqual(collect(self.folder, "quick")[1], "invalid")
        path.unlink()
        path.write_text('{"value":1, "value":2}')
        self.assertEqual(collect(self.folder, "quick")[1], "invalid")
