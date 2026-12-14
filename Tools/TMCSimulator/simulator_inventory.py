"""Use only iOS devices from CoreSimulator. Keep physical devices out of diagnostics."""
import json
import re
import subprocess


UUID = re.compile(r"[0-9A-Fa-f]{8}(?:-[0-9A-Fa-f]{4}){3}-[0-9A-Fa-f]{12}")
IOS = re.compile(r"(?:com\.apple\.CoreSimulator\.SimRuntime\.iOS-|iOS )([0-9]+(?:[.-][0-9]+)*)")
MIN_MAJOR = 26  # filmfreaks and filmfreaksTests both deploy to iOS 26.0.


def version_of(key):
    match = IOS.fullmatch(key)
    return match[1].replace("-", ".") if match else None


def ios_devices(groups, runtime_versions=None, filtered_ids=()):
    result = {}
    for key, entries in groups.items():
        version = version_of(key) if runtime_versions is None else runtime_versions.get(key)
        if not version or int(version.split(".")[0]) < MIN_MAJOR or not isinstance(entries, list):
            continue
        for item in entries:
            if not isinstance(item, dict):
                continue
            uid = item.get("udid")
            if not isinstance(uid, str) or not UUID.fullmatch(uid):
                continue
            # Some formats omit the redundant flag. Require a second listing in that case.
            if item.get("isAvailable", uid.upper() in filtered_ids) not in (True, 1) or item.get("availabilityError"):
                continue
            name = " ".join(str(item.get("name") or "Simulator").split())
            result[uid.upper()] = f"{name}  iOS {version}"
    return result


def complete_inventory(root, filtered):
    """Retry without simctl's text filter and map devices via runtime metadata."""
    data = subprocess.run(["xcrun", "simctl", "list", "--json"], cwd=root,
                          capture_output=True, text=True, timeout=60)
    try:
        catalog = json.loads(data.stdout)
        groups, runtimes = catalog["devices"], catalog["runtimes"]
        if data.returncode or not isinstance(groups, dict) or not isinstance(runtimes, list):
            raise ValueError
    except (ValueError, KeyError, TypeError) as error:
        raise ValueError("simctl meldet keine nutzbaren iOS-Geräte. Die vollständige Liste "
                         "ist nicht lesbar. Bitte Xcode → Settings → Components prüfen.") from error
    versions = {}
    for item in runtimes:
        if not isinstance(item, dict) or item.get("isAvailable") not in (True, 1):
            continue
        key = item.get("identifier")
        if not isinstance(key, str):
            continue
        version = version_of(key)
        if not version and item.get("platform") == "iOS":
            version = version_of("iOS " + str(item.get("version")))
        if version:
            versions[key] = version
    filtered_ids = {d["udid"].upper() for entries in filtered.values() if isinstance(entries, list)
                    for d in entries if isinstance(d, dict) and isinstance(d.get("udid"), str)
                    and d.get("isAvailable", True) in (True, 1) and not d.get("availabilityError")}
    devices = ios_devices(groups, versions, filtered_ids)
    if devices:
        print("iOS-Simulatoren über die vollständige simctl-Liste gefunden.")
        return devices
    available = ", ".join(sorted(set(versions.values()))) or "keine erkannt"
    print(f"simctl · verfügbare iOS-Versionen {available} · kein nutzbares Gerät ab iOS {MIN_MAJOR}.0",
          flush=True)
    if not any(int(v.split(".")[0]) >= MIN_MAJOR for v in versions.values()):
        raise ValueError(f"Dieses Xcode meldet keine verfügbare iOS-Laufzeit ab {MIN_MAJOR}.0. "
                         "Bitte Xcode-Pfad und Settings → Components vergleichen.")
    raise ValueError("Eine passende iOS-Laufzeit ist vorhanden. In Xcode unter Simulators ein "
                     "konkretes iPhone auswählen und in Device Hub prüfen. Dann erneut starten.")
