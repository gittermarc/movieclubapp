"""Run the selected test groups using the existing plan on one iOS simulator."""
import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import subprocess
import sys
import time
import uuid

from simulators import BASE, choose
from observation import languages, record
from ui_report import diagnostic_issue, finish_ui


PROJECT = Path(__file__).resolve().parents[2]
PLAN = "TMC-Deutsch"
UNIT = "filmfreaksTests"
UI = "filmfreaksUITests"
QUICK = tuple(f"{UNIT}/{suite}" for suite in (
    "DisplaySettingsArchiveTests", "DefaultsLaunchProbeTests", "PerformanceDefaultsCheckTests",
    "DataSafetyIsolationTests", "TransientDisplaySettingsTests", "GroupSettingsHeaderLayoutTests",
    "OptionalTailAppRefreshTests")) + (f"{UI}/DisplaySettingsRelaunchUITests",)
UI_CHECKS = tuple(f"{UI}/{case}" for case in (
    "RatingCompactEditorUITests/testVerdictCommentAndSaveAreVisibleImmediatelyOnFirstEntry",
    "RatingCompactEditorUITests/testCriteriaExpansionPersistsWithoutCreatingDraftOrSubmission",
    "ClubHomeMovieNightLifecycleUITests/testCapturedCardActionIsRejectedAfterItsExclusiveFocusEnd",
    "ClubHomeMovieNightLifecycleUITests/testActualCardActionStillOpensTheNightAtAndAfterItsProposedStart",
    "ClubRatingDraftPresentationUITests/testNewDraftSurvivesResumeAndRelaunchThenExplicitSubmissionUpdatesHome",
    "AppShellContextVisibilityUITests/testAllFivePortraitTabsKeepContextAndTheirFirstControlsSeparatedAndOperable",
    "AppShellSettingsRefinementUITests/testEverydaySettingsLeadAndDiagnosticsStayBehindTheirDetailLink",
    "MovieSearchRefinementUITests/testPaginationUsesTheSubmittedQueryAndAddsTheSecondPage",
    "MovieNightAdaptiveUITests/testCalendarKeepsDayEventsContextAndEventOpeningAcrossGridAgendaAndTextChanges",
    "AcceptanceCompletionRatingUITests/testExplicitFilmChoiceReachesBegunHomeFocusCompletionAndSaveAndContinue",
    "AcceptanceReminderUITests/testDuplicateWarmTapWaitsForDiskAndRestoresLastInputAfterRelaunch",
    "AcceptanceStatsMonthUITests/testMonthEdgesOpenOnlyFilmsOfTheSelectedYearAndKeepTheActivation",
    "AcceptanceGroupOverviewUITests/testMaximumTextStacksNamesAndMembersAndAllowsSwitchingToTheVerifiedGroup",
    "ShellPerformanceUITests/testCollectionScrollMetrics",
))
FOLLOW_UP = tuple(case for case in UI_CHECKS if case.rsplit("/", 1)[-1] in {
    "testCapturedCardActionIsRejectedAfterItsExclusiveFocusEnd",
    "testNewDraftSurvivesResumeAndRelaunchThenExplicitSubmissionUpdatesHome",
    "testExplicitFilmChoiceReachesBegunHomeFocusCompletionAndSaveAndContinue",
})
COMPLETION = tuple(case for case in FOLLOW_UP if case.startswith(f"{UI}/AcceptanceCompletionRatingUITests/"))
FIX01 = (
    f"{UI}/DisplaySettingsRelaunchUITests/testHiddenMovieYearSurvivesRelaunchWithStalePreferences",
    f"{UI}/MovieNightAdaptiveUITests/testCalendarKeepsDayEventsContextAndEventOpeningAcrossGridAgendaAndTextChanges",
)
UI_MODES = {"ui": UI_CHECKS, "ui3": FOLLOW_UP, "ui1": COMPLETION, "fix01": FIX01}
MODES = {"quick": QUICK, "unit": (UNIT,), **UI_MODES, "full": (UNIT, UI)}


def verify_plan():
    plan = json.loads((PROJECT / (PLAN + ".xctestplan")).read_bytes())
    targets = plan["testTargets"]
    options = [plan["defaultOptions"]] + [item.get("options", {}) for item in plan["configurations"]]
    if (any("language" in item or "region" in item for item in options)
            or any(t.get("parallelizable") is not False for t in targets)
            or {t["target"]["name"] for t in targets} != {UNIT, UI}):
        raise ValueError("Der Testplan weicht ab. Bitte den installierten TMC-Testplan prüfen.")


def result(bundle, kind):
    raw = subprocess.check_output(["xcrun", "xcresulttool", "get", "test-results", kind,
                                   "--path", str(bundle)])
    (bundle.parent / (kind + ".json")).write_bytes(raw)
    return json.loads(raw)


def verify_ui(summary, tree, expected=UI_CHECKS):
    passed = []
    pending = list(tree["testNodes"])
    while pending:
        node = pending.pop()
        pending.extend(node.get("children", []))
        if node.get("nodeType") != "Test Case":
            continue
        if node.get("result") != "Passed":
            raise ValueError("Ein UI-Test ist nicht bestanden. Bitte tests.json prüfen.")
        name = node.get("nodeIdentifier", "").removesuffix("()")
        passed.append(name if name.startswith(UI + "/") else f"{UI}/{name}")
    if (summary.get("passedTests") != len(expected) or summary.get("skippedTests") != 0
            or summary.get("failedTests") != 0 or sorted(passed) != sorted(expected)):
        raise ValueError("UI-Auswahl unvollständig oder abweichend. Bitte tests.json prüfen.")


def export_failure(bundle):
    for kind in ("summary", "tests"):
        if (bundle.parent / (kind + ".json")).is_file():
            continue
        try:
            result(bundle, kind)
        except (ValueError, OSError, subprocess.SubprocessError):
            print(f"{kind}.json konnte nicht ausgelesen werden.", file=sys.stderr)


def inspect_bundle(bundle, mode):
    summary = result(bundle, "summary")
    print(f"Bestanden {summary.get('passedTests')}, fehlgeschlagen {summary.get('failedTests')}, "
          f"übersprungen {summary.get('skippedTests', 0)}.")
    if (summary.get("result") != "Passed" or not summary.get("passedTests")
            or summary.get("failedTests") != 0):
        raise ValueError("Kein erfolgreicher Testlauf bestätigt. Bitte Tests.xcresult öffnen.")
    if mode in UI_MODES:
        verify_ui(summary, result(bundle, "tests"), UI_MODES[mode])
        count = len(UI_MODES[mode])
        print(f"Auswahl {mode} bestätigt · {count} {'UI-Test' if count == 1 else 'UI-Tests'} bestanden.")
    if mode == "quick":
        tree = result(bundle, "tests")
        names = set()
        pending = list(tree["testNodes"])
        while pending:
            node = pending.pop()
            names.add(node.get("name", "").split(".")[-1])
            names.update(s.split(".")[-1] for s in node.get("nodeIdentifier", "").split("/"))
            pending.extend(node.get("children", []))
        missing = [suite for suite in QUICK if suite.split("/")[-1] not in names]
        if missing or summary.get("skippedTests", 0):
            raise ValueError("Kurztest unvollständig. Bitte tests.json und Tests.xcresult prüfen.")


def run(mode, identifier, output):
    if mode == "ui1" and len(COMPLETION) != 1:
        raise ValueError("Die Auswahl ui1 muss genau den Abschluss mit Bewertungswechsel enthalten.")
    if mode == "ui3" and (len(set(FOLLOW_UP)) != 3 or len(FOLLOW_UP) != 3):
        raise ValueError("Die Auswahl ui3 muss genau drei verschiedene UI-Tests enthalten.")
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    folder = output.expanduser().resolve() / f"{stamp}-{mode}-{uuid.uuid4().hex[:12]}"
    folder.mkdir(mode=0o700, parents=True, exist_ok=False)
    print(f"Debug · {mode}\nErgebnisordner und xcodebuild.log in {folder}", flush=True)
    started = time.time_ns()
    try:
        return execute(mode, identifier, folder)
    finally:
        if mode in UI_MODES:
            finish_ui(folder, identifier, started, mode)


def execute(mode, identifier, folder):
    bundle = folder / "Tests.xcresult"
    command = BASE + ["-testPlan", PLAN, "-destination", f"platform=iOS Simulator,id={identifier}",
                      "-parallel-testing-enabled", "NO", "-resultBundlePath", str(bundle)]
    if mode in UI_MODES:
        # Keep the exact binaries and symbols for this run, separate from Xcode's regular builds.
        command.extend(["-derivedDataPath", str(folder / "DerivedData")])
    command.extend("-only-testing:" + group for group in MODES[mode])
    with (folder / "xcodebuild.log").open("xb") as log:
        subprocess.run(["xcrun", "simctl", "bootstatus", identifier, "-b"], check=True,
                       stdout=log, stderr=subprocess.STDOUT, timeout=240)
        before = languages(identifier)
        print("Test läuft. Das Protokoll wird im Ergebnisordner fortgeschrieben.", flush=True)
        code = subprocess.run(command + ["test"], cwd=PROJECT, stdout=log, stderr=subprocess.STDOUT).returncode
    observation_code = record(folder, before, languages(identifier))
    if mode not in UI_MODES:
        issue = diagnostic_issue(folder / "xcodebuild.log")
        if issue:
            print(issue, file=sys.stderr)
    if code:
        print("Xcode meldet einen Fehler. Bitte xcodebuild.log prüfen.", file=sys.stderr)
        if bundle.is_dir():
            export_failure(bundle)
        return code
    if not bundle.is_dir():
        raise ValueError("Xcode hat kein Ergebnisbündel erzeugt.")
    try:
        inspect_bundle(bundle, mode)
    except (ValueError, KeyError, OSError, subprocess.SubprocessError):
        export_failure(bundle)
        raise
    return observation_code


def main():
    parser = argparse.ArgumentParser(description="filmfreaks im iOS-Simulator testen")
    parser.add_argument("--mode", choices=MODES, help="Standardmodus quick")
    parser.add_argument("--list", action="store_true", help="Verfügbare Simulatoren anzeigen")
    parser.add_argument("--destination", help="Simulator-ID aus --list")
    parser.add_argument("--output", type=Path, default=Path.home() / "TMC-Simulatortests")
    args = parser.parse_args()
    if sys.version_info < (3, 9):
        parser.error("Python 3 ab Version 3.9 wird benötigt.")
    verify_plan()
    mode = args.mode or "quick"
    if sys.stdin.isatty() and not args.list and not args.mode and not args.destination:
        mode = input(f"fix01 (Jahresschalter und Kalender), quick (Kurztest), "
                     f"unit (alle Unit-Tests), ui1 (Filmabend bis Speichern & weiter), "
                     f"ui3 (3 Fälle aus FIX08), "
                     f"ui ({len(UI_CHECKS)} UI-Tests), "
                     "full (inkl. UI) [quick]: ").strip() or "quick"
        if mode not in MODES:
            parser.error("Unbekannter Modus.")
    identifier = choose(PROJECT, args.destination, args.list)
    return 0 if identifier is None else run(mode, identifier, args.output)


if __name__ == "__main__":
    os.umask(0o077)
    try:
        sys.exit(main())
    except (EOFError, KeyError, ValueError, OSError, subprocess.SubprocessError, KeyboardInterrupt) as error:
        print(f"Testlauf abgebrochen. {error}", file=sys.stderr)
        sys.exit(1)
