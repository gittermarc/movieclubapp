"""SYNTHETIC protocol fixtures only. No timing here was measured on a device."""
from contextlib import redirect_stdout, redirect_stderr
from io import StringIO
import json
from pathlib import Path
import sys
import tempfile
import unittest
from uuid import UUID

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

SIMULATOR = "A0000000-0000-0000-0000-000000000001"
TEST = "RecommendationPerformanceUITests/testDiscoveryPerformance()"


def row(cache, mode="quick", size=100, iteration=1):
    # Synthetic open times exercise median 10, MAD 3 and a large outlier.
    metrics = dict(windowWidth=320, windowHeight=680, watched=size * 4 // 5, backlog=size // 5,
                   members=6, openMS=[10, 7, 42, 4, 12][iteration - 1], hittableMS=100,
                   sourceCalls=3 if cache == "empty" else 0, diskHits=int(cache == "disk"),
                   ramHits=int(cache == "ram"), rankRuns=int(cache != "ram"), visible=12)
    if cache == "ram":
        metrics.update(ratingChangeMS=2.5, hideMS=1.5, localSourceCalls=0, localRankRuns=2, replenished=1)
    else:
        metrics.update(profileMS=1.1, sourceMS=0.1, filterMS=0.3, rankMS=0.7)
    return dict(schemaVersion=1, dataVersion=1, responseVersion=1, mode=mode, count=size, cache=cache,
                iteration=iteration, sessionID=str(UUID(int=size * 100 + iteration)), device="Synthetic",
                os="Synthetic 26", simulator=True, buildConfiguration="Debug", metrics=metrics)


def fixture(mode="quick"):
    for size in ([100] if mode == "quick" else [100, 1000, 5000]):
        for iteration in range(1, 2 if mode == "quick" else 6):
            for cache in ("empty", "disk", "ram"):
                yield row(cache, mode, size, iteration)


def write_samples(folder, rows, with_manifest=True):
    target = folder / "Attachments"
    target.mkdir()
    entries = []
    for index, value in enumerate(rows):
        name = f"result-{index}.dat" if with_manifest else f"result-{index}.json"
        label = f"TMC-Discovery-{value['sessionID']}-{value['cache']}.json"
        entries.append(dict(exportedFileName=name, suggestedHumanReadableName=label))
        (target / name).write_text(json.dumps(value))
    if with_manifest:
        (target / "manifest.json").write_text(json.dumps([{"attachments": entries}]))
    return target


def summary():
    device = dict(platform="iOS Simulator", deviceId=SIMULATOR)
    return dict(result="Passed", passedTests=1, skippedTests=0, failedTests=0, expectedFailures=0,
                totalTestCount=1, devicesAndConfigurations=[dict(device=device)])


def test_tree():
    return dict(testNodes=[dict(children=[dict(nodeType="Test Case", result="Passed", nodeIdentifier=TEST)])])


class SyntheticCase(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.folder = Path(temp.name).resolve()
        for redirect in (redirect_stdout, redirect_stderr):
            stream = redirect(StringIO())
            stream.__enter__()
            self.addCleanup(stream.__exit__, None, None, None)
