"""Independent contract for the retained XCTest payload. No fallback values for missing timings."""
from itertools import product
import json
import math
from pathlib import Path
import re
from uuid import UUID

CACHES = ("empty", "disk", "ram")
HEADER = set("schemaVersion dataVersion responseVersion mode count cache iteration sessionID "
             "device os simulator buildConfiguration metrics".split())
COMMON = set("windowWidth windowHeight watched backlog members openMS hittableMS "
             "sourceCalls diskHits ramHits rankRuns visible".split())
COLD = set("profileMS sourceMS filterMS rankMS".split())
LOCAL = set("ratingChangeMS hideMS localSourceCalls localRankRuns replenished".split())


def expected(mode):
    if mode == "quick":
        return set(product([100], [1], CACHES))
    if mode == "full":
        return set(product([100, 1000, 5000], range(1, 6), CACHES))
    raise ValueError("Unbekannter Messmodus.")


def unique(pairs):
    result = dict(pairs)
    if len(result) != len(pairs):
        raise ValueError("Doppelter JSON-Schlüssel.")
    return result


def read(path, limit=512 * 1024):
    if path.is_symlink() or not path.is_file() or path.stat().st_size > limit:
        raise ValueError("Ungültige Anlagendatei.")
    return json.loads(path.read_bytes(), object_pairs_hook=unique)


def attachments(folder):
    if folder.is_symlink():
        raise ValueError("Verlinkter Export.")
    if not folder.is_dir():
        return
    names = set()
    manifest = folder / "manifest.json"
    if manifest.exists() or manifest.is_symlink():
        for test in read(manifest, 8 * 1024 * 1024):
            for item in test["attachments"]:
                name = item["exportedFileName"]
                if not name or Path(name).name != name or name in (".", "..") or "\\" in name:
                    raise ValueError("Ungültiger Anlagenpfad.")
                if "TMC-Discovery-" in str(item.get("suggestedHumanReadableName", "")):
                    if name in names:
                        raise ValueError("Doppelte Anlage im Export.")
                    names.add(name)
    # Some Xcode versions export plain JSON with generated file names.
    candidates = names | {p.name for p in folder.glob("*.json") if p != manifest}
    for name in sorted(candidates):
        row = read(folder / name)
        if name in names or (isinstance(row, dict) and ("sessionID" in row or "metrics" in row)):
            yield row


def validate(row, mode):
    if not isinstance(row, dict) or set(row) != HEADER:
        raise ValueError("Unvollständige Probe oder fremdes Format.")
    versions = ("schemaVersion", "dataVersion", "responseVersion")
    if (any(type(row[k]) is not int for k in (*versions, "count", "iteration"))
            or any(row[k] != 1 for k in versions) or row["mode"] != mode
            or row["simulator"] is not True or row["buildConfiguration"] != "Debug"):
        raise ValueError("Modus, Gerät, Konfiguration oder Version weicht ab.")
    for key in ("device", "os"):
        if not re.fullmatch(r"[a-zA-Z0-9 ,._()+-]{1,90}", row[key]) or not row[key].strip():
            raise ValueError("Ungültige Geräteangaben.")
    if str(UUID(row["sessionID"])) != row["sessionID"]:
        raise ValueError("Ungültige Sitzung.")
    size, cycle, cache = row["count"], row["iteration"], row["cache"]
    if (size, cycle, cache) not in expected(mode):
        raise ValueError("Die Probe gehört nicht zur ausgewählten Messreihe.")
    m = row["metrics"]
    if not isinstance(m, dict) or set(m) != COMMON | (LOCAL if cache == "ram" else COLD):
        raise ValueError("Fehlende oder unerwartete Messwerte.")
    if any(type(x) not in (int, float) or not math.isfinite(x) or x < 0 for x in m.values()):
        raise ValueError("Ungültiger Zahlenwert.")
    if any(x == 0 for k, x in m.items() if k.endswith("MS") or k.startswith("window")):
        raise ValueError("Zeit oder Fenstermaß fehlt.")
    counts = dict(watched=size * 4 // 5, backlog=size // 5, members=6, visible=12,
                  sourceCalls=3 if cache == "empty" else 0, diskHits=int(cache == "disk"),
                  ramHits=int(cache == "ram"), rankRuns=int(cache != "ram"))
    if cache == "ram":
        counts.update(localSourceCalls=0, localRankRuns=2, replenished=1)
    if any(m[k] != x for k, x in counts.items()):
        raise ValueError("Daten, Quellen oder Wiederverwendung widersprechen dem Szenario.")
    return size, cycle, cache


def collect(folder, mode):
    remaining = expected(mode)
    samples, sessions, groups, setups = [], {}, {}, set()
    try:
        for row in attachments(folder / "Attachments"):
            key = validate(row, mode)
            group, session = key[:2], row["sessionID"]
            if (key not in remaining or sessions.setdefault(session, group) != group
                    or groups.setdefault(group, session) != session):
                raise ValueError("Doppelte Probe oder abweichende Zuordnung der drei Cachezustände.")
            m = row["metrics"]
            setups.add((row["device"], row["os"], m["windowWidth"], m["windowHeight"]))
            if len(setups) != 1:
                raise ValueError("Gerät, Betriebssystem oder Fenstermaße haben gewechselt.")
            remaining.remove(key)
            samples.append(row)
    except (ValueError, KeyError, TypeError, OSError, AttributeError, OverflowError) as error:
        print(f"Fehler in den exportierten Anlagen. {error}")
        return samples, "invalid"
    return samples, "incomplete" if remaining else "complete"
