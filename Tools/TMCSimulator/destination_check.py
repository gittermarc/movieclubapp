"""Resolve the scheme's simulator destinations without exposing physical device data."""
import json
import re
import subprocess

from simulator_inventory import UUID


BASE = ["xcrun", "xcodebuild", "-project", "filmfreaks.xcodeproj", "-scheme", "filmfreaks",
        "-configuration", "Debug"]


def scheme_ids(output):
    """Unknown sections never grant eligibility. Explicit rejections take priority."""
    accepted, refused = set(), set()
    section = None
    blocks = re.compile(r"\{([^{}]*)\}|^\s*([^{}\n]+?):\s*$", re.MULTILINE)
    for match in blocks.finditer(output):
        if match[2] is not None:
            heading = " ".join(match[2].lower().split())
            if heading.startswith(("available destinations", "verfügbare ziele")):
                section = accepted
            elif heading.startswith(("ineligible destinations", "unavailable destinations",
                                     "nicht verfügbare ziele", "ungeeignete ziele")):
                section = refused
            else:
                section = None
            continue
        fields = {}
        for item in re.split(r",\s*(?=[a-zA-Z]+\s*:)", match[1]):
            key, _, value = item.partition(":")
            fields.setdefault(key.strip().lower(), value.strip())
        uid = fields.get("id", "").upper()
        if not UUID.fullmatch(uid):
            continue
        if section is refused or "error" in fields:
            refused.add(uid)
        elif section is accepted and fields.get("platform") == "iOS Simulator":
            accepted.add(uid)
    return accepted - refused, refused


def confirm_simulator(root, uid):
    """Ask Xcode about one concrete simctl ID before booting or testing."""
    if not UUID.fullmatch(uid):
        raise ValueError("Ungültige Simulator-ID.")
    command = BASE + ["-destination", "platform=iOS Simulator,id=" + uid,
                      "-destination-timeout", "10", "-showBuildSettings", "-json"]
    result = subprocess.run(command, cwd=root, text=True, capture_output=True, timeout=60)
    if result.returncode:
        raise ValueError(f"filmfreaks konnte dieses Simulatorziel nicht bestätigen "
                         f"(xcodebuild {result.returncode}). Kein Test gestartet. "
                         "Bitte das Gerät im Zielmenü wählen und in Device Hub prüfen.")
    try:
        rows = json.loads(result.stdout)
        if not isinstance(rows, list):
            raise ValueError
        settings, = [r["buildSettings"] for r in rows
                     if isinstance(r, dict) and r.get("target") == "filmfreaks"]
        if not isinstance(settings, dict) or settings.get("PLATFORM_NAME") != "iphonesimulator":
            raise ValueError
        reported = settings.get("TARGET_DEVICE_IDENTIFIER")
        if reported and str(reported).upper() != uid:
            raise ValueError
    except (ValueError, TypeError, KeyError) as error:
        raise ValueError("Die Xcode-Build-Einstellungen bestätigen das gewählte "
                         "iOS-Simulatorziel nicht eindeutig. Kein Test gestartet.") from error
    print("Xcode hat das Simulatorziel für filmfreaks bestätigt.", flush=True)
