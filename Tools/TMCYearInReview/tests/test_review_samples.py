"""Pure parser and report tests. No Xcode or application is used."""
import copy
import csv
import json
from zipfile import ZipFile

import review_fixture as f
from review_samples import collect, validate
from review_report import save


class ReviewSampleTests(f.SyntheticCase):
    def test_numeric_matrix_and_robust_summary_never_export_private_identifiers(self):
        samples = f.rows("full")
        f.attachments(self.folder, samples)
        rows = collect(self.folder, "full", f.RUN, f.SIM)
        self.assertEqual(len(rows), 15)
        self.assertEqual(len({r["sessionSHA256"] for r in rows}), 15)
        self.assertTrue(all(r["isolated"] and r["simulator"] for r in rows))
        (self.folder / "xcodebuild.log").write_text(f.PRIVATE)
        (self.folder / "observation.json").write_text(f.PRIVATE)
        status = dict(samples=15, expected=15, valid=True)
        env = dict(f.ENV, mode="full")
        with ZipFile(save(self.folder, env, status, rows)) as archive:
            self.assertEqual(set(archive.namelist()), {"status.json", "samples.jsonl", "summary.csv",
                                                       "SUMMARY.md", "environment.json"})
            contents = "\n".join(archive.read(k).decode() for k in archive.namelist())
            for forbidden in (f.SIM, f.RUN, f.PRIVATE, str(self.folder), samples[0]["sessionID"]):
                self.assertNotIn(forbidden, contents)
            self.assertIn("entfällt", contents)
            self.assertIn("SYNTHETISCH", contents)
            raw = [json.loads(line) for line in archive.read("samples.jsonl").splitlines()]
            self.assertEqual(raw, rows)
            stats = list(csv.DictReader(archive.read("summary.csv").decode().splitlines()))
            club = [r for r in stats if r["metric"] == "clubMS"]
            self.assertEqual(len(club), 3)
            for row in club:
                self.assertEqual([row[k] for k in ("unit", "n", "median", "MAD", "min", "max")],
                                 ["ms", "5", "10", "3", "4", "42"])
            for key in ("previousMS", "returnMS", "uiPreviousMS", "uiReturnMS"):
                self.assertEqual([r["count"] for r in stats if r["metric"] == key], ["1000", "5000"])
        with self.assertRaises(FileExistsError):
            save(self.folder, env, status, rows)

    def test_unknown_fields_mode_version_simulator_run_and_isolation_rejected(self):
        for key, wrong in (("mode", "full"), ("schemaVersion", 2), ("dataVersion", True),
                           ("iteration", 1.0), ("count", 1000), ("runID", f.SIM), ("simulatorID", f.RUN),
                           ("sessionID", f.RUN.lower()), ("isolated", 1), ("simulator", False),
                           ("buildConfiguration", "Release"), ("title", f.PRIVATE)):
            with self.subTest(key=key):
                row = f.sample()
                row[key] = wrong
                with self.assertRaises(ValueError):
                    validate(row, "quick", f.RUN, f.SIM)

    def test_missing_or_forged_counts_and_durations_are_rejected(self):
        for key, bad in (("clubMS", float("nan")), ("indexMS", float("inf")), ("uiPersonalMS", False),
                         ("prepareMS", 0), ("windowWidth", -12), ("personal", 31), ("dated", 63),
                         ("previousMS", 0), ("sourceCalls", 1), ("sourceCalls", False),
                         ("genreCoverage", 1), ("clubRuns", 3), ("correctedPrevious", 0),
                         ("renderRuns", 2), ("indexBuilds", 1), ("memberMS", None)):
            with self.subTest(key=key):
                row = f.sample()
                row["metrics"][key] = bad
                with self.assertRaises(ValueError):
                    validate(row, "quick", f.RUN, f.SIM)
        for key in f.sample(5000, 1, "full")["metrics"]:
            row = f.sample(5000, 1, "full")
            del row["metrics"][key]
            with self.assertRaises(ValueError):
                validate(row, "full", f.RUN, f.SIM)

    def test_extra_pair_shared_session_and_resizing_rejected(self):
        for reason in ("pair", "session", "resize"):
            path = self.folder / reason
            path.mkdir()
            rows = f.rows("full")
            if reason == "pair":
                rows.append(copy.deepcopy(rows[0]))
            elif reason == "session":
                rows[-1]["sessionID"] = rows[0]["sessionID"]
            else:
                rows[-1]["metrics"]["windowWidth"] = 1024
            f.attachments(path, rows)
            with self.assertRaises(ValueError):
                collect(path, "full", f.RUN, f.SIM)

    def test_manifest_indirection_duplicates_session_labels_and_unsafe_names_rejected(self):
        folder = f.attachments(self.folder, f.rows("quick"))
        manifest = folder / "manifest.json"
        doc = json.loads(manifest.read_bytes())
        items = doc[0]["attachments"]
        original = items[0].copy()
        for bad in ("..", "/absolute", "sub/file", "../escape"):
            items[0]["exportedFileName"] = bad
            manifest.write_text(json.dumps(doc))
            with self.assertRaises(ValueError):
                collect(self.folder, "quick", f.RUN, f.SIM)
        items[:] = [original, original.copy()]
        manifest.write_text(json.dumps(doc))
        with self.assertRaises(ValueError):
            collect(self.folder, "quick", f.RUN, f.SIM)
        items[:] = [dict(original, suggestedHumanReadableName="TMC-YearReview-bad.json")]
        manifest.write_text(json.dumps(doc))
        with self.assertRaises(ValueError):
            collect(self.folder, "quick", f.RUN, f.SIM)
        items[:] = [original]
        manifest.write_text(json.dumps(doc))
        raw = folder / original["exportedFileName"]
        saved = self.folder / "saved"
        raw.rename(saved)
        raw.symlink_to(saved)
        with self.assertRaises(ValueError):
            collect(self.folder, "quick", f.RUN, f.SIM)
        raw.unlink()
        raw.write_text('{"value":1, "value":1}')
        with self.assertRaises(ValueError):
            collect(self.folder, "quick", f.RUN, f.SIM)

    def test_generated_json_and_missing_sample(self):
        f.attachments(self.folder, f.rows("full")[:-1], manifest=False)
        self.assertEqual(len(collect(self.folder, "full", f.RUN, f.SIM)), 14)
