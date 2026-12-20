"""One Debug XCUITest in the isolated copy. The chosen simulator is checked again before boot."""
import os
import re
import subprocess

from review_workspace import METHOD, PLAN, SUITE, TEST_ID, UI, configure, environment, require
from observation import languages, record
from review_samples import read_json
from simulator_inventory import UUID
from simulators import BASE, choices, confirm_simulator
from ui_report import signals


def command(root, folder, identifier):
    require(UUID.fullmatch(identifier), "Keine konkrete Simulator-ID.")
    return BASE + ["-testPlan", PLAN, "-destination", f"platform=iOS Simulator,id={identifier}",
                   "-parallel-testing-enabled", "NO", "-derivedDataPath", str(root / "DerivedData"),
                   "-resultBundlePath", str(folder / "Measurement.xcresult"), f"-only-testing:{TEST_ID}", "test"]


def execute(root, folder, identifier, mode, run_id, status):
    argv = command(root, folder, identifier)
    variables = environment(mode, run_id, identifier)
    configure(root, variables)
    devices, check = choices(root)
    require(identifier in devices, "Der gewählte Simulator ist nicht mehr verfügbar.")
    if check:
        confirm_simulator(root, identifier)
    clean = {k: v for k, v in os.environ.items() if not k.startswith(("TMC_", "TEST_RUNNER_TMC_"))}
    clean.update({"TEST_RUNNER_" + k: v for k, v in variables.items()})
    with (folder / "xcodebuild.log").open("xb", buffering=0) as log:
        subprocess.run(["xcrun", "simctl", "bootstatus", identifier, "-b"], cwd=root,
                       stdout=log, stderr=subprocess.STDOUT, timeout=240, check=True)
        before = languages(identifier)
        if not before:
            status["observationExit"] = record(folder, before, None)
            print("Sprachreihenfolge vor dem Start nicht lesbar. Keine Messung gestartet.")
            return
        try:
            with subprocess.Popen(argv, cwd=root, env=clean, stdout=subprocess.PIPE,
                                  stderr=subprocess.STDOUT) as child:
                completed = 0
                try:
                    for line in child.stdout:
                        log.write(line)
                        if b"TMC-YearReview-Complete" in line:
                            completed += 1
                            print(f"Sitzung {completed}/{status['expected']} angehängt.", flush=True)
                    status["xcodebuildExit"] = child.wait()
                except BaseException:
                    child.terminate()
                    raise
        finally:
            status["observationExit"] = record(folder, before, languages(identifier))


def export(folder):
    bundle = folder / "Measurement.xcresult"
    if not bundle.is_dir() or bundle.is_symlink():
        return ["bundle"]
    jobs = {"summary.json": ["get", "test-results", "summary"],
            "tests.json": ["get", "test-results", "tests"],
            "Attachments": ["export", "attachments", "--output-path", str(folder / "Attachments")]}
    failures = []
    with (folder / "xcresulttool.log").open("xb") as log:
        for name, args in jobs.items():
            proc = subprocess.run(["xcrun", "xcresulttool", *args, "--path", str(bundle)],
                                  stdout=subprocess.PIPE, stderr=log)
            if proc.returncode:
                failures.append(name)
            elif name != "Attachments":
                with (folder / name).open("xb") as result:
                    result.write(proc.stdout)
    return failures


def verify_tree(folder, identifier):
    summary = read_json(folder / "summary.json")
    tree = read_json(folder / "tests.json")
    config, = summary["devicesAndConfigurations"]
    actual, = tree["devices"]
    require(summary["result"] == "Passed" and summary["totalTestCount"] == 1
            and not summary["runtimeWarnings"] and not summary["testFailures"], "XCTest-Ergebnis prüfen.")
    for item in (summary, config):
        require(item["passedTests"] == 1 and item["failedTests"] == 0 and item["skippedTests"] == 0
                and item["expectedFailures"] == 0, "Testanzahl oder Ergebnis weicht ab.")
    for device in (config["device"], actual):
        require(device["platform"] == "iOS Simulator" and device["deviceId"].upper() == identifier
                and all(device[key] == actual[key] for key in ("modelName", "osVersion", "architecture")),
                "Anderes Testziel im Ergebnis.")
    nodes = tree["testNodes"]
    for kind, name in (("Test Plan", PLAN), ("UI test bundle", UI), ("Test Suite", SUITE), ("Test Case", METHOD)):
        node, = nodes
        require(node["nodeType"] == kind and node["name"].removesuffix("()") == name
                and node["result"] == "Passed", "Abweichung im vollständigen Testbaum.")
        nodes = node.get("children", [])
    require(node["nodeIdentifier"].removeprefix(UI + "/").removesuffix("()") == SUITE + "/" + METHOD,
            "Andere Methode ausgeführt.")
    if nodes:
        run, = nodes
        require(run["nodeType"] == "Test Case Run" and run["result"] == "Passed" and not run.get("children"),
                "Fehler oder Wiederholung im Messlauf.")
    match = re.match(r"^(iPhone|iPad)\b", actual["modelName"])
    require(match and re.fullmatch(r"[0-9]+(?:\.[0-9]+){1,2}", actual["osVersion"])
            and actual["architecture"] in {"arm64", "x86_64"}, "Unbekannte Simulatorumgebung.")
    return dict(deviceFamily=match[1], iOS=actual["osVersion"], architecture=actual["architecture"])


def diagnostics(folder, status):
    observed = read_json(folder / "observation.json")
    lang = observed["primaryBefore"]
    prefs = observed["preferencesErrorLines"]
    require(lang in ("de", "en", "andere", None) and observed["primaryAfter"] in ("de", "en", "andere", None)
            and observed["scope"] == "iOS Simulator" and type(prefs) is int and prefs >= 0
            and (observed["languageOrderChanged"] is None or type(observed["languageOrderChanged"]) is bool),
            "Ungültige Sprachbeobachtung.")
    status["observation"] = {k: observed[k] for k in ("primaryBefore", "primaryAfter",
                                                     "languageOrderChanged", "preferencesErrorLines")}
    log = folder / "xcodebuild.log"
    require(log == log.resolve() and log.is_file(), "Buildprotokoll fehlt.")
    status["logMarkers"] = signals(log)
    with log.open("rb") as stream:
        counts = {"success": 0, "failed": 0, "prefs": 0}
        for line in stream:
            counts["success"] += line.count(b"** TEST SUCCEEDED **")
            counts["failed"] += line.count(b"** TEST FAILED **")
            counts["prefs"] += int(b"CFPrefsPlistSource" in line and b"Path not accessible" in line)
    return (counts == {"success": 1, "failed": 0, "prefs": 0} and not any(status["logMarkers"].values())
            and lang and lang == observed["primaryAfter"] and observed["languageOrderChanged"] is False
            and prefs == 0) is True
