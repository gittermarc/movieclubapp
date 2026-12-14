from contextlib import redirect_stdout
from io import StringIO
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from support import attach, records
from report import summary
from samples import collect, validate


class Samples(unittest.TestCase):
    env = dict(simulator=True, mode="quick")

    def status(self, rows):
        with TemporaryDirectory() as path:
            folder = Path(path)
            attach(folder / "Attachments", rows)
            with redirect_stdout(StringIO()):
                return collect(folder, self.env)[1]

    def test_duplicate_cell_and_incomplete_matrix(self):
        rows = list(records("quick"))
        self.assertEqual(self.status(rows + [rows[-1]]), "invalid")
        self.assertEqual(self.status(rows[:-1]), "incomplete")
        rows[-1]["sessionID"] = rows[0]["sessionID"]
        self.assertEqual(self.status(rows), "invalid")

    def test_nonfinite_or_inconsistent(self):
        for key, value in [("storeMS", float("nan")), ("imageRAMHits", 16),
                           ("warmImageMS", -1.0), ("warmImageRAMHits", 0), ("members", True)]:
            row = next(records("quick"))
            row["metrics"][key] = value
            with self.assertRaises(ValueError):
                validate(row, self.env)

    def test_wrong_version_and_build(self):
        for key, value in [("dataVersion", 2), ("mode", "full"), ("simulator", False),
                           ("buildConfiguration", "Release")]:
            with self.assertRaises(ValueError):
                validate(dict(next(records("quick")), **{key: value}), self.env)

    def test_incomplete_metric_set(self):
        row = next(records("quick"))
        del row["metrics"]["statsLocalMS"]
        self.assertEqual(self.status([row]), "invalid")

    def test_attachment_path_traversal(self):
        with TemporaryDirectory() as path:
            folder = Path(path)
            item = {"suggestedHumanReadableName": "TMC-Sample-Test", "exportedFileName": "../note"}
            attachments = folder / "Attachments"
            attachments.mkdir()
            (attachments / "manifest.json").write_text(json.dumps([{"attachments": [item]}]))
            with redirect_stdout(StringIO()):
                self.assertEqual(collect(folder, self.env)[1], "invalid")

    def test_mad_and_sample_count(self):
        self.assertEqual(summary([1, 2, 4, 97, 900]), (5, 4, 3, 1, 900))
