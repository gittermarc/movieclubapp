"""Opt-in Debug measurement for one isolated discovery test on an eligible iOS simulator."""
import argparse
from datetime import datetime, timezone
from hashlib import sha256
import os
from pathlib import Path
import platform
import subprocess
import sys
import uuid

HERE = Path(__file__).absolute().parent
if HERE != HERE.resolve() or any(item.is_symlink() for item in HERE.glob("*.py")):
    raise SystemExit("Bitte den Messstarter im unverlinkten Projekt öffnen.")
sys.path.append(str(HERE))

from discovery_workspace import ROOT, SCHEME, PLAN, TEST_ID, choose, destination_folder, isolated_copy
from discovery_report import report
from discovery_samples import collect, expected
import discovery_xcode as xcode


def measure(root, digest, identifier, mode, base):
    version = subprocess.check_output(["xcrun", "xcodebuild", "-version"],
                                      cwd=root, text=True, timeout=60).strip()
    if not version:
        raise ValueError("Keine Xcode-Version verfügbar.")
    now = datetime.now(timezone.utc)
    folder = destination_folder(base, now, mode, uuid.uuid4().hex[:12])
    env = dict(startedUTC=now.isoformat(), scheme=SCHEME, testPlan=PLAN, testID=TEST_ID,
               platform="iOS Simulator", simulator=True, buildConfiguration="Debug",
               simulatorIDSHA256=sha256(identifier.encode()).hexdigest(), swiftSHA256=digest,
               host=f"macOS {platform.mac_ver()[0]} {platform.machine()}", xcode=version, mode=mode)
    status = dict(valid=False, expected=len(expected(mode)), samples=0, matrix="not-started",
                  xcodebuildExit=None, observationExit=None, testPassed=False, exportIssues=[])
    print(f"Debug · Entdecken · {mode} · {status['expected']} Proben\n"
          f"Ergebnisordner und xcodebuild.log in {folder}", flush=True)
    try:
        xcode.execute(root, folder, identifier, mode, status)
    except (OSError, ValueError, subprocess.SubprocessError, KeyboardInterrupt) as error:
        status["runIssue"] = type(error).__name__
        print(f"Messlauf unterbrochen. {error}", file=sys.stderr)
    try:
        status["exportIssues"] = xcode.export(folder)
    except (OSError, ValueError, subprocess.SubprocessError, KeyboardInterrupt) as error:
        status["exportIssues"] = [type(error).__name__]
        print(f"Export unvollständig. {error}", file=sys.stderr)
    samples, matrix = collect(folder, mode)
    status.update(samples=len(samples), matrix=matrix, testPassed=xcode.successful_test(folder, identifier))
    status["valid"] = (not status.get("runIssue") and not status["exportIssues"]
                       and status["xcodebuildExit"] == 0 and status["observationExit"] == 0
                       and status["testPassed"] and matrix == "complete")
    report(folder, env, status, samples)
    print(f"Übersicht · {folder / 'SUMMARY.md'}\nErgebnispaket · {folder / 'PR11-Messwerte.zip'}")
    if not status["valid"]:
        print("Messung offen. Bitte status.json und die lokalen Protokolle prüfen.", file=sys.stderr)
        return 130 if status.get("runIssue") == "KeyboardInterrupt" else 1
    print(f"Gültiger {mode}-Lauf · {status['samples']} Proben.")
    return 0


def main():
    parser = argparse.ArgumentParser(description="filmfreaks · Entdecken im isolierten iOS-Simulator",
                                     allow_abbrev=False)
    parser.add_argument("--mode", choices=("quick", "full"), help="Standardmodus quick")
    action = parser.add_mutually_exclusive_group()
    action.add_argument("--list", action="store_true", help="Verfügbare iOS-Simulatoren anzeigen")
    action.add_argument("--check", action="store_true", help="Nur die Projektkopie ohne Xcode prüfen")
    action.add_argument("--destination", help="Simulator-ID aus --list")
    args = parser.parse_args()
    if sys.version_info < (3, 9):
        parser.error("Python ab Version 3.9 wird benötigt.")
    if sys.platform != "darwin" and not args.check:
        parser.error("Für den Messlauf werden ein Mac und Xcode benötigt.")
    mode = args.mode or "quick"
    if sys.stdin.isatty() and not (args.check or args.list or args.mode or args.destination):
        mode = input("Modus quick (3 Proben) oder full (45 Proben) [quick] ").strip() or "quick"
    with isolated_copy(ROOT, mode) as (root, digest):
        if args.check:
            print(f"Projektkopie geprüft · {mode} · Swift SHA-256 {digest}\nKein Test gestartet.")
            return 0
        identifier = choose(root, args.destination, args.list)
        if identifier is None:
            return 0
        return measure(root, digest, identifier, mode, Path.home() / "TMC-Empfehlungsmessungen")


if __name__ == "__main__":
    os.umask(0o077)
    try:
        sys.exit(main())
    except (EOFError, KeyError, TypeError, ValueError, OSError, subprocess.SubprocessError,
            KeyboardInterrupt) as error:
        print(f"Messlauf abgebrochen. {error}", file=sys.stderr)
        sys.exit(1)
