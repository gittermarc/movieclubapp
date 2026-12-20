"""Decode the retained attachments into a closed set of numbers, without paths or simulator IDs."""
from hashlib import sha256
from itertools import product
import json
import math
from pathlib import Path
import unicodedata
from uuid import UUID

from review_workspace import environment, require

HEADER = set("schemaVersion dataVersion mode runID simulatorID sessionID count iteration "
             "simulator isolated buildConfiguration metrics".split())
TIMES = ("prepareMS", "startupMS", "indexMS", "clubMS", "personalMS", "memberMS", "cardMS", "correctionMS")
UI_TIMES = ("uiPrepareMS", "uiStartupMS", "uiClubMS", "uiPersonalMS", "uiMemberMS", "uiCardMS", "uiCorrectionMS")
SWITCH = ("previousMS", "returnMS", "uiPreviousMS", "uiReturnMS")
WINDOW = ("windowWidth", "windowHeight")
PREFIX = "TMC-YearReview-"


def expected(mode):
    if mode == "quick":
        return {(100, 1)}
    require(mode == "full", "Unbekannter Messmodus.")
    return set(product((100, 1000, 5000), range(1, 6)))


def counts(size):
    # Independent reference, derived from PerformanceCollection v1 on 2030-10-18.
    current, previous, personal, years = {100: (64, 0, 32, 1), 1000: (233, 292, 116, 3),
                                         5000: (233, 292, 116, 12)}[size]
    return dict(watched=size * 4 // 5, backlog=size // 5, dated=size * 16 // 25, members=6,
                current=current, previous=previous, personal=personal, member=personal, genreCoverage=0,
                correctedCurrent=current - 1, correctedPrevious=previous + 1, correctedMember=personal - 1,
                years=years, indexBuilds=2, clubRuns=2 if size == 100 else 4,
                personalRuns=3, renderRuns=1, sourceCalls=0)


def unique(pairs):
    result = dict(pairs)
    require(len(pairs) == len(result), "Doppelter JSON-Schlüssel.")
    return result


def read_json(path, limit=8 * 1024 * 1024):
    require(path == path.resolve() and path.is_file() and path.stat().st_nlink == 1
            and 0 < path.stat().st_size <= limit, "Ungültige Ergebnisdatei.")
    return json.loads(path.read_bytes(), object_pairs_hook=unique)


def attachments(folder):
    require(folder == folder.resolve() and folder.is_dir(), "Kein eindeutiger Anlagenordner.")
    manifest = folder / "manifest.json"
    files = {}
    seen = set()
    if manifest.exists() or manifest.is_symlink():
        for test in read_json(manifest):
            for attachment in test["attachments"]:
                name = attachment["exportedFileName"]
                label = attachment.get("suggestedHumanReadableName", "")
                key = unicodedata.normalize("NFD", name).casefold()
                require(key not in seen and name and name not in (".", "..") and "\\" not in name
                        and Path(name).name == name and not (folder / name).is_symlink(),
                        "Doppelte oder unsichere Anlage.")
                seen.add(key)
                if PREFIX in str(label):
                    files[name] = label
    # Some Xcode versions generate JSON filenames without a measurement label.
    for file in folder.glob("*.json"):
        if file != manifest:
            files.setdefault(file.name, None)
    for name in sorted(files):
        row = read_json(folder / name, limit=512 * 1024)
        label = files[name]
        if label is not None:
            require(PREFIX + row["sessionID"] in label, "Anlage und Sitzung stimmen nicht überein.")
        if label is not None or (isinstance(row, dict) and HEADER.intersection(row.keys())):
            yield row


def validate(row, mode, run_id, device_id):
    require(isinstance(row, dict) and set(row) == HEADER, "Ungültiges Messformat.")
    require(all(type(row[k]) is int for k in ("schemaVersion", "dataVersion", "count", "iteration"))
            and row["schemaVersion"] == row["dataVersion"] == 1 and row["mode"] == mode
            and row["runID"] == run_id and row["simulatorID"] == device_id
            and row["isolated"] is True and row["simulator"] is True and row["buildConfiguration"] == "Debug",
            "Messversion, Laufkennung, Ziel oder Isolation weicht ab.")
    key = row["count"], row["iteration"]
    session = row["sessionID"]
    require(key in expected(mode) and str(UUID(session)) == session
            and session.upper() not in (run_id, device_id), "Fremde Probe oder Sitzung.")
    metrics = row["metrics"]
    reference = counts(key[0])
    positive = TIMES + UI_TIMES + WINDOW + (SWITCH if key[0] != 100 else ())
    require(isinstance(metrics, dict) and set(metrics) == set(positive) | set(reference),
            "Fehlendes oder unerwartetes Messfeld.")
    require(all(type(value) in (float, int) and math.isfinite(value) for value in metrics.values())
            and all(metrics[key] > 0 for key in positive), "Ungültige Messwerte.")
    require(all(metrics[key] == value for key, value in reference.items()),
            "Bestand, Korrektur oder Arbeitszähler weichen ab.")
    return key


def collect(folder, mode, run_id, device_id):
    environment(mode, run_id, device_id)
    remaining = expected(mode)
    sessions, windows = set(), set()
    samples = []
    for row in attachments(folder / "Attachments"):
        key = validate(row, mode, run_id, device_id)
        require(key in remaining and row["sessionID"] not in sessions, "Doppelte Probe oder Sitzung.")
        sessions.add(row["sessionID"])
        remaining.remove(key)
        windows.add(tuple(row["metrics"][key] for key in WINDOW))
        require(len(windows) == 1, "Fenstermaße haben gewechselt.")
        # IDs stay in the local xcresult. The public sample key is (count, iteration).
        safe = {field: row[field] for field in ("count", "iteration", "metrics", "isolated", "simulator")}
        safe["sessionSHA256"] = sha256((run_id + row["sessionID"]).encode()).hexdigest()
        samples.append(safe)
    return sorted(samples, key=lambda row: (row["iteration"], row["count"]))
