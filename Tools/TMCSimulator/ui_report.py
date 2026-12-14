"""Package only the current run's selected evidence, even when xcodebuild fails."""
import json
from pathlib import Path
import sys
import time
import zipfile

from crash_report import APP, collect


FILES = ("xcodebuild.log", "summary.json", "tests.json", "observation.json")
ARCHIVE = "TMC-UI-Ergebnis.zip"
EXIT_72 = "Failure collecting diagnostics from simulator: Process exited with error 72"


def diagnostic_issue(log):
    """Keep failures of the Xcode diagnostic collector separate from test results."""
    if not log.is_file() or log.is_symlink():
        return None
    with log.open(encoding="utf-8", errors="replace") as stream:
        for line in stream:
            if EXIT_72 in line:
                message = "Xcode meldet Fehler 72 beim Sammeln der Simulatordiagnose."
                if 'unable to find utility "simctl"' in line + next(stream, ""):
                    message += " Der Xcode-Diagnoseprozess konnte simctl nicht finden."
                return message + " Das Testergebnis steht separat in summary.json, sofern vorhanden."
    return None


def signals(log):
    markers = dict(appCrashErrors=f": {APP} crashed", eventLoopWarnings="Unable to monitor event loop",
                   restarts="Restarting after unexpected exit, crash, or test timeout",
                   diagnosticsExit72=EXIT_72)
    counts = dict.fromkeys(markers, 0)
    if log.is_file() and not log.is_symlink():
        with log.open(encoding="utf-8", errors="replace") as stream:
            for line in stream:
                for key, marker in markers.items():
                    if marker in line:
                        counts[key] += 1
    return counts


def package(folder, identifier, started, mode="ui"):
    counts = signals(folder / "xcodebuild.log")
    reports = []
    status = "Kein Absturzhinweis im Buildlog."
    if counts["appCrashErrors"] or counts["eventLoopWarnings"] or counts["restarts"]:
        directory = Path.home() / "Library/Logs/DiagnosticReports"
        try:
            reports = collect(directory, identifier, started, time.time_ns())
            if reports:
                status = f"{len(reports)} passende Simulatorberichte."
            elif counts["appCrashErrors"] or counts["eventLoopWarnings"]:
                status = "App- oder Ereignisschleifenfehler ohne zuordenbaren Bericht. Ursache offen."
            else:
                status = (f'{counts["restarts"]} Neustartmeldungen des Testrunners. '
                          "Kein zuordenbarer Bericht und kein expliziter App-Absturz im Log.")
        except OSError:
            status = "Lokale Absturzberichte nicht lesbar."
    issue = diagnostic_issue(folder / "xcodebuild.log") if counts["diagnosticsExit72"] else None
    if issue:
        status += " " + issue
    selected = [name for name in FILES if (folder / name).is_file() and not (folder / name).is_symlink()]
    evidence = dict(scope=f"filmfreaks · iOS Simulator · Debug · {mode}", logMarkers=counts, status=status,
                    diagnosticIssue=issue, reports=reports,
                    missingFiles=[name for name in FILES if name not in selected])
    with (folder / "diagnose.json").open("x", encoding="utf-8") as handle:
        json.dump(evidence, handle, ensure_ascii=False, indent=2)
        handle.write("\n")
    with zipfile.ZipFile(folder / ARCHIVE, "x", compression=zipfile.ZIP_DEFLATED) as archive:
        for name in selected + ["diagnose.json"]:
            archive.write(folder / name, name)
    print(status)
    print(f"Lokales Ergebnispaket · {folder / ARCHIVE}", flush=True)


def finish_ui(folder, identifier, started, mode="ui"):
    try:
        package(folder, identifier, started, mode)
    except (OSError, ValueError, zipfile.BadZipFile, RuntimeError) as error:
        print(f"Ergebnis-ZIP nicht vollständig. Originaldateien bleiben erhalten. {error}", file=sys.stderr)
