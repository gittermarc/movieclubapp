"""Simulated Apple tool outputs. These fixtures never represent device timings."""
from contextlib import redirect_stdout, redirect_stderr
from io import StringIO
import json
from pathlib import Path
import sys
import tempfile
import unittest
from uuid import UUID

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

RUN = "AAAABBBB-CCCC-4DDD-8EEE-011122223333"
SIM = "12345678-ABCD-4000-AAAA-222222222222"
TEST = "YearReviewPerformanceUITests/testYearReviewMeasurement()"
PRIVATE = "PrivateSimulatorName"
PLAN = "TMC-Deutsch"
ENV = dict(xcode="27.1", macOS="26.7.3", swiftSHA256="1" * 64, startedUTC="2026-12-20",
           runSHA256="2" * 64, synthetic=True)


def sample(size=100, cycle=1, mode="quick"):
    # Deliberately independent, explicit reference values for the fixed 2030 data.
    scenario = {
        100: (80, 20, 64, 64, 0, 32, 63, 1, 31, 1, 2),
        1000: (800, 200, 640, 233, 292, 116, 232, 293, 115, 3, 4),
        5000: (4000, 1000, 3200, 233, 292, 116, 232, 293, 115, 12, 4),
    }[size]
    keys = ("watched backlog dated current previous personal correctedCurrent correctedPrevious "
            "correctedMember years clubRuns").split()
    metrics = dict(zip(keys, scenario))
    metrics.update(windowWidth=402, windowHeight=874, members=6, member=metrics["personal"],
                   genreCoverage=0, indexBuilds=2, personalRuns=3, renderRuns=1, sourceCalls=0,
                   prepareMS=25, startupMS=30, indexMS=0.1, clubMS=[10, 7, 42, 4, 12][cycle - 1],
                   personalMS=0.15, memberMS=7, cardMS=125.5, correctionMS=12,
                   uiPrepareMS=1350, uiStartupMS=1300, uiClubMS=82, uiPersonalMS=33,
                   uiMemberMS=78, uiCardMS=190, uiCorrectionMS=80)
    if size != 100:
        metrics.update(previousMS=1.5, returnMS=1.75, uiPreviousMS=32, uiReturnMS=35)
    return dict(schemaVersion=1, dataVersion=1, mode=mode, count=size, iteration=cycle,
                simulatorID=SIM, runID=RUN, sessionID=str(UUID(int=size * 100 + cycle)),
                simulator=True, isolated=True, buildConfiguration="Debug", metrics=metrics)


def rows(mode):
    if mode == "quick":
        return [sample()]
    return [sample(size, i, mode) for i in range(1, 6) for size in (100, 1000, 5000)]


def attachments(folder, values, manifest=True):
    target = folder / "Attachments"
    target.mkdir()
    entries = []
    for i, row in enumerate(values):
        name = f"result-{i}.dat" if manifest else f"result-{i}.json"
        label = f"TMC-YearReview-{row['sessionID']}.json"
        entries.append(dict(exportedFileName=name, suggestedHumanReadableName=label))
        (target / name).write_text(json.dumps(row))
    if manifest:
        (target / "manifest.json").write_text(json.dumps([{"attachments": entries}]))
    return target


def evidence():
    device = dict(platform="iOS Simulator", deviceId=SIM, deviceName=PRIVATE, modelName="iPhone 17 Pro",
                  osVersion="26.5", architecture="arm64")
    result = dict(failedTests=0, passedTests=1, skippedTests=0, expectedFailures=0)
    summary = dict(**result, result="Passed", totalTestCount=1, runtimeWarnings=[], testFailures=[],
                   devicesAndConfigurations=[dict(device=device.copy(), **result)])
    suite, method = TEST.split("/")
    nodes = [dict(nodeType="Test Case", name=method, result="Passed", nodeIdentifier=TEST)]
    for kind, name in (("Test Suite", suite), ("UI test bundle", "filmfreaksUITests"), ("Test Plan", PLAN)):
        nodes = [dict(nodeType=kind, name=name, result="Passed", children=nodes)]
    return summary, dict(devices=[device], testNodes=nodes)


class SyntheticCase(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.folder = Path(temp.name).resolve()
        for redirect in (redirect_stdout, redirect_stderr):
            stream = redirect(StringIO())
            stream.__enter__()
            self.addCleanup(stream.__exit__, None, None, None)
