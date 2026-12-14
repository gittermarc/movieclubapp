"""Verify independently decoded sample attachments before reporting a complete run."""
from itertools import product
import json
import math
from pathlib import Path
import re
import uuid


REQUIRED = set("""
persistenceMS storeMS movieStoreMS releaseMS clubSnapshotMS statsLocalMS statsOptionalMS
castWaitMS castActiveMS flushMS castCalls castUpdated
optionalWaitMS optionalCalls watched backlog members launchToHittableMS scrollMS
imageMS imageSourceCalls imageRAMHits metadataMS metadataSourceCalls
warmImageMS warmImageRAMHits warmImageSourceCalls repeatedDiskMetadataMS
repeatedDiskMetadataSourceCalls statsOptionalActiveMS optionalPeople statsMovies scrollGestures
""".split())


def expected(mode):
    if mode == "quick":
        return set(product([100], ["empty", "disk"], ["slow"], range(1, 4)))
    if mode != "full":
        raise ValueError("Unbekannter Messmodus.")
    return set(product([100, 1000, 5000], ["empty", "disk"], ["slow", "failure"], range(1, 6)))


def _read(path):
    if path.is_symlink() or not path.is_file() or path.stat().st_size > 512 * 1024:
        raise ValueError("Unerwartete Anlagendatei.")
    return json.loads(path.read_bytes())


def attachments(folder):
    manifest = folder / "manifest.json"
    if not folder.is_dir():
        return
    names = set()
    if manifest.is_file():
        for test in json.loads(manifest.read_bytes()):
            for item in test["attachments"]:
                name = item["exportedFileName"]
                if Path(name).name != name or name in (".", ".."):
                    raise ValueError("Ungültiger Anlagenpfad.")
                if "TMC-Sample-" in str(item.get("suggestedHumanReadableName", "")):
                    names.add(name)
    for path in folder.glob("*.json"):
        if path != manifest:
            names.add(path.name)
    for name in sorted(names):
        data = _read(folder / name)
        if isinstance(data, dict) and ("sessionID" in data or "metrics" in data):
            yield data


def validate(raw, env):
    keys = "schemaVersion dataVersion count cache optional iteration mode metrics device os simulator sessionID buildConfiguration"
    sample = {name: raw[name] for name in keys.split()}
    if (sample["mode"] != env["mode"] or sample["simulator"] is not env["simulator"]
            or sample["buildConfiguration"] != "Debug"
            or sample["schemaVersion"] != 1 or sample["dataVersion"] != 1):
        raise ValueError("Modus, Ziel oder Datenversion weicht ab.")
    for key in ("count", "iteration", "dataVersion", "schemaVersion"):
        if type(sample[key]) is not int:
            raise ValueError(f"{key} muss ganzzahlig sein.")
    for key in ("device", "os"):
        if not isinstance(sample[key], str) or not re.fullmatch(r"[a-zA-Z0-9 ,._()+-]{1,90}", sample[key]):
            raise ValueError("Ungültige Geräteangaben.")
    sample["sessionID"] = str(uuid.UUID(sample["sessionID"]))
    size = sample["count"]
    first = 16 if sample["cache"] == "empty" else 0
    m = sample["metrics"]
    if not isinstance(m, dict) or not REQUIRED <= set(m):
        raise ValueError("Mindestens eine Pflichtmetrik fehlt.")
    for key, value in m.items():
        if (not re.fullmatch(r"[a-zA-Z][a-zA-Z0-9]{0,80}", key)
                or type(value) not in (int, float) or not math.isfinite(value) or value < 0):
            raise ValueError("Ungültige Metrik.")
    counts = dict(watched=size * 4 // 5, backlog=size // 5, members=6, statsMovies=size * 16 // 25,
                  castCalls=size // 25, castUpdated=0 if sample["optional"] == "failure" else size // 25,
                  optionalCalls=1, scrollGestures=6, imageSourceCalls=first, metadataSourceCalls=first,
                  imageRAMHits=0, warmImageRAMHits=16, warmImageSourceCalls=0, repeatedDiskMetadataSourceCalls=0)
    if any(m[key] != value for key, value in counts.items()) or m["optionalPeople"] <= 0:
        raise ValueError("Datensatz, Cachebelege oder Messstrecke widersprechen dem Szenario.")
    return sample


def collect(folder, env):
    remaining = expected(env["mode"])
    samples, sessions = [], set()
    try:
        for raw in attachments(folder / "Attachments"):
            sample = validate(raw, env)
            key = tuple(sample[k] for k in ("count", "cache", "optional", "iteration"))
            if key not in remaining or sample["sessionID"] in sessions:
                raise ValueError("Doppelte Sitzung oder unerwartete Messkombination.")
            if samples and any(samples[0][field] != sample[field] for field in ("os", "device")):
                raise ValueError("Wechsel des Messgeräts.")
            remaining.remove(key)
            sessions.add(sample["sessionID"])
            samples.append(sample)
    except (ValueError, KeyError, TypeError, OSError, AttributeError, OverflowError) as error:
        print(f"Fehler in den exportierten Anlagen: {error}")
        return samples, "invalid"
    return samples, "incomplete" if remaining else "complete"
