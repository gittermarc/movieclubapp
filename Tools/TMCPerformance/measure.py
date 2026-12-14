#!/usr/bin/env python3
"""Debug benchmark entry point. Result bundles always live outside the disposable build."""
import argparse
from datetime import datetime, timezone
import os
from pathlib import Path
import platform
import subprocess
import sys
import uuid

from project import SCHEME, build_copy, temporary_workspace
from report import report, write_json
from samples import collect, expected
import xcode


def run(root, destination, base, mode, digest):
    now = datetime.now(timezone.utc)
    folder = base.expanduser().resolve() / f"{now:%Y%m%dT%H%M%SZ}-{mode}-{uuid.uuid4().hex[:12]}"
    folder.mkdir(mode=0o700, parents=True, exist_ok=False)
    print(f"Ergebnisordner: {folder}", flush=True)
    version = subprocess.check_output(["xcodebuild", "-version"], text=True).strip()
    env = dict(startedUTC=now.isoformat(), scheme=SCHEME, buildConfiguration="Debug",
               mode=mode, xcode=version, platform=destination["platform"],
               simulator=destination["platform"] == "iOS Simulator",
               host=f"macOS {platform.mac_ver()[0]} {platform.machine()}", swiftSHA256=digest)
    write_json(folder / "environment.json", env)
    status = dict(valid=False, expected=len(expected(mode)), samples=0, matrix="not-started")
    write_json(folder / "status.json", status)
    print(f"Debug · {mode} · {status['expected']} Stichproben plus native Scrollmessung.\n"
          f"Verlauf in {folder / 'xcodebuild.log'}", flush=True)
    try:
        code = xcode.test(root, folder, destination["id"], mode, status["expected"])
    except KeyboardInterrupt:
        code = 130
    status["xcodebuildExit"] = code
    status["exportIssues"] = xcode.export(folder)
    samples, matrix = collect(folder, env)
    status.update(samples=len(samples), matrix=matrix)
    try:
        status["bothTestsPassed"] = xcode.both_tests_passed(folder)
    except (ValueError, AttributeError, OSError):
        status["bothTestsPassed"] = False
    status["valid"] = (code == 0 and status["bothTestsPassed"] and matrix == "complete"
                       and "Attachments" not in status["exportIssues"])
    report(folder, env, status, samples)
    print(f"Übersicht: {folder / 'SUMMARY.md'}")
    if status["exportIssues"] or not status["nativeSeries"]:
        print("Native Scrollmetriken im Ergebnisbundle prüfen. Details in status.json.")
    if not status["valid"]:
        print("Lauf unvollständig oder fehlerhaft. Logs und vorhandene Messungen bleiben erhalten.",
              file=sys.stderr)
        return code if code > 0 else 1
    print(f"Für PR 5: {folder / 'PR5-Messwerte.zip'}")
    return 0


def main():
    parser = argparse.ArgumentParser(description="filmfreaks · isolierte Debug-Messungen")
    parser.add_argument("--project", type=Path, default=Path(__file__).resolve().parents[2],
                        help="Ordner mit filmfreaks.xcodeproj")
    parser.add_argument("--mode", choices=("quick", "full"), help="Standard: quick")
    parser.add_argument("--list", action="store_true", help="Verfügbare iOS-Destinations anzeigen")
    parser.add_argument("--destination", help="ID aus --list")
    parser.add_argument("--output", type=Path, default=Path.home() / "TMC-Messungen")
    args = parser.parse_args()
    if sys.version_info < (3, 9):
        parser.error("Python 3 ab Version 3.9 wird benötigt.")
    mode = args.mode or "quick"
    if sys.stdin.isatty() and not args.list and not args.mode and not args.destination:
        mode = input("Modus quick (6 Stichproben) oder full (60) [quick]: ").strip() or "quick"
        if mode not in ("quick", "full"):
            parser.error("Unbekannter Modus.")
    with temporary_workspace() as root:
        digest = build_copy(args.project.expanduser().resolve(), root, mode)
        destination = xcode.choose(root, args.destination, args.list)
        if destination is None:
            return 0
        return run(root, destination, args.output, mode, digest)


if __name__ == "__main__":
    os.umask(0o077)
    try:
        sys.exit(main())
    except (EOFError, ValueError, OSError, subprocess.SubprocessError, KeyboardInterrupt) as error:
        print(f"Messlauf abgebrochen. {error}", file=sys.stderr)
        sys.exit(1)
