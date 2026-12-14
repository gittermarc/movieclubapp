"""Read language order on the selected simulator. Never read or edit Mac preferences."""
import json
import re
import subprocess


def languages(identifier):
    try:
        out = subprocess.check_output(
            ["xcrun", "simctl", "spawn", identifier, "defaults", "read", "-g", "AppleLanguages"],
            timeout=15, stderr=subprocess.DEVNULL, text=True)
    except (OSError, subprocess.SubprocessError):
        return None
    return parse_order(out)


def parse_order(output):
    match = re.fullmatch(r"\s*\(([^()]*)\)\s*", output)
    if not match:
        return None
    parts = [s.strip().strip('"') for s in match[1].split(",")]
    if not all(re.fullmatch(r"[a-zA-Z]{2,8}([-_][a-zA-Z0-9]{1,8})*", s) for s in parts):
        return None
    return parts


def primary(items):
    if not items:
        return None
    code = re.split("[-_]", items[0])[0].lower()
    return code if code in ("de", "en") else "andere"


def record(folder, before, after):
    changed = None if not before or not after else before != after
    with (folder / "xcodebuild.log").open("rb") as log:
        errors = sum(b"CFPrefsPlistSource" in line and b"Path not accessible" in line for line in log)
    report = dict(scope="iOS Simulator", primaryBefore=primary(before), primaryAfter=primary(after),
                  languageOrderChanged=changed, preferencesErrorLines=errors)
    (folder / "observation.json").write_text(json.dumps(report, indent=2) + "\n")
    if changed is None:
        print("Sprachreihenfolge im Simulator nicht vollständig lesbar. Vergleich offen.")
    elif changed:
        print("Die Sprachreihenfolge des Simulators hat sich geändert. Bitte den Lauf prüfen.")
    else:
        print("Die Sprachreihenfolge des Simulators war vor und nach dem Test gleich.")
    if errors:
        print(f"Im Buildlog stehen {errors} CFPreferences-Zugriffsfehler. Bitte vor weiteren Läufen prüfen.")
    if changed or errors:
        return 2
    return 3 if changed is None else 0
