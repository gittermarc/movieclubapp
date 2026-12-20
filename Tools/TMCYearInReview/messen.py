"""Explicit, isolated Debug experiment. No launch when validating the tool or listing destinations."""
import argparse
from datetime import datetime, timezone
from hashlib import sha256
import os
from pathlib import Path
import platform
import re
import subprocess
import sys
import uuid

HERE = Path(__file__).absolute().parent
if HERE != HERE.resolve() or any(item.is_symlink() for item in HERE.glob("*.py")):
    raise SystemExit("Den unverlinkten Messstarter im Projekt öffnen.")
sys.path.append(str(HERE))

from review_workspace import ROOT, TEST_ID, configure, environment, isolated_copy, require, results
from review_samples import collect, expected
from review_report import save
import review_xcode as xcode
from simulators import choose

ERRORS = (ValueError, KeyError, TypeError, OSError, AttributeError, OverflowError,
          RuntimeError, subprocess.SubprocessError, KeyboardInterrupt)


def new_id():
    return str(uuid.uuid4()).upper()


def metadata(root, digest, template, run_id, mode, now):
    version = subprocess.check_output(["xcrun", "xcodebuild", "-version"],
                                      cwd=root, text=True, timeout=60)
    match = re.search(r"(?m)^Xcode (\d+(?:\.\d+){0,3})\s*$", version)
    build = re.search(r"(?m)^Build version (\d+[A-Za-z]\d+[a-z]?)\s*$", version)
    mac = platform.mac_ver()[0]
    require(match and build and re.fullmatch(r"\d+(?:\.\d+){1,2}", mac), "Unbekannte Werkzeugversion.")
    return dict(mode=mode, xcode=match[1], xcodeBuild=build[1], macOS=mac, startedUTC=now.isoformat(),
                runSHA256=sha256(run_id.encode()).hexdigest(), swiftSHA256=digest, templateSHA256=template,
                testID=TEST_ID, dataVersion=1, schemaVersion=1, platform="iOS Simulator",
                buildConfiguration="Debug", reviewUTC="2030-10-18T12:00:00Z", calendar="gregorian")


def measure(root, folder, env, identifier, run_id):
    mode = env["mode"]
    status = dict(valid=False, expected=len(expected(mode)), samples=0, matrix="not-checked",
                  xcodebuildExit=None, observationExit=None, testPassed=False, issues=[])
    print(f"Rückblick · Debug · {mode} · {status['expected']} Sitzungen\nErgebnisordner · {folder}", flush=True)

    def check(code, operation):
        try:
            return operation()
        except ERRORS as error:
            status["issues"].append(code)
            print(f"{code} · {error}", file=sys.stderr)
            return None

    check("launch", lambda: xcode.execute(root, folder, identifier, mode, run_id, status))
    status["exportIssues"] = check("export", lambda: xcode.export(folder))
    status["diagnosticsPassed"] = check("diagnostics", lambda: xcode.diagnostics(folder, status)) is True
    device = check("testTree", lambda: xcode.verify_tree(folder, identifier))
    if device:
        env.update(device)
        status["testPassed"] = True
    rows = check("payload", lambda: collect(folder, mode, run_id, identifier))
    if rows is None:
        status["matrix"] = "invalid"
        rows = []
    else:
        status["matrix"] = "complete" if len(rows) == status["expected"] else "incomplete"
    status["samples"] = len(rows)
    status["valid"] = (not status["issues"] and status["exportIssues"] == []
                       and status["xcodebuildExit"] == 0 and status["observationExit"] == 0
                       and status["testPassed"] and status["diagnosticsPassed"] and status["matrix"] == "complete")
    archive = save(folder, env, status, rows)
    print(f"Auswertung · {folder / 'SUMMARY.md'}\nErgebnispaket · {archive}")
    if not status["valid"]:
        print("Messung offen. Bitte status.json und die lokalen Protokolle prüfen.", file=sys.stderr)
        return 1
    print(f"Gültiger {mode}-Lauf mit {len(rows)} Sitzungen.")
    return 0


def main():
    parser = argparse.ArgumentParser(description="Rückblick · Debug im isolierten iOS-Simulator", allow_abbrev=False)
    parser.add_argument("--mode", choices=("quick", "full"), default="quick", help="Standardmodus quick")
    action = parser.add_mutually_exclusive_group()
    action.add_argument("--list", action="store_true", help="Geeignete iOS-Simulatoren anzeigen")
    action.add_argument("--check", action="store_true", help="Projektkopie ohne Simulator und ohne Xcode prüfen")
    action.add_argument("--destination", help="Simulator-ID aus --list")
    args = parser.parse_args()
    if sys.version_info < (3, 9):
        parser.error("Python ab Version 3.9 wird benötigt.")
    if sys.platform != "darwin" and not args.check:
        parser.error("Für den Messlauf werden ein Mac und Xcode benötigt.")
    mode = args.mode
    run_id = new_id()
    with isolated_copy(ROOT) as (root, digest, template):
        configure(root, environment(mode, run_id, new_id()))
        if args.check:
            print(f"Projektkopie geprüft · {mode} · Swift SHA-256 {digest}\nKein Test gestartet.")
            return 0
        identifier = choose(root, args.destination, args.list)
        if identifier is None:
            return 0
        now = datetime.now(timezone.utc)
        env = metadata(root, digest, template, run_id, mode, now)
        folder = results(Path.home() / "TMC-Rueckblickmessungen", now, mode, run_id)
        return measure(root, folder, env, identifier, run_id)


if __name__ == "__main__":
    os.umask(0o077)
    try:
        sys.exit(main())
    except ERRORS + (EOFError,) as error:
        print(f"Messlauf abgebrochen. {error}", file=sys.stderr)
        sys.exit(1)
