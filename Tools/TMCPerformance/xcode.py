"""Use argument vectors and address only the selected destination and test methods."""
import json
import os
import re
import subprocess
from project import PLAN, PROJECT, SCHEME, UI
from scroll_metrics import scroll_metrics


METHODS = ("testCollectionPerformance", "testCollectionScrollMetrics")
BASE = ["xcodebuild", "-project", PROJECT, "-scheme", SCHEME, "-configuration", "Debug"]


def parse_destinations(output):
    """Ignore generic placeholders, ineligible sections and duplicate architecture rows."""
    devices = {}
    available = False
    for line in output.splitlines():
        if "Ineligible destinations" in line:
            break
        if "Available destinations" in line:
            available = True
            continue
        if not available or "{" not in line or "}" not in line:
            continue
        fields = {}
        for token in re.split(r",\s*(?=[a-zA-Z]+\s*:)", line.split("{", 1)[1].rsplit("}", 1)[0]):
            key, _, value = token.partition(":")
            fields.setdefault(key.strip(), value.strip())
        platform, identifier = fields.get("platform"), fields.get("id", "")
        if platform not in ("iOS", "iOS Simulator") or "error" in fields:
            continue
        if not re.fullmatch(r"[a-fA-F0-9][a-fA-F0-9-]{15,63}", identifier):
            continue
        devices.setdefault(identifier, fields)
    if not devices:
        raise ValueError("Keine zulässige iOS-Destination. Gerät entsperren oder Simulator in Xcode einrichten.")
    return devices


def choose(root, identifier, list_only):
    result = subprocess.run(BASE + ["-showdestinations"], cwd=root, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True)
    if result.returncode:
        raise ValueError("Ziele konnten nicht geladen werden.\n" + result.stdout[-2000:])
    devices = parse_destinations(result.stdout)
    if list_only or identifier is None:
        for index, item in enumerate(devices.values(), 1):
            print(f"{index:2}  {item['platform']}  {item.get('name', '')}  "
                  f"{item.get('OS', '')}  {item['id']}")
        if list_only:
            return None
        choice = input("Nummer des Testgeräts oder Simulators: ").strip()
        if not choice.isdigit() or not 1 <= int(choice) <= len(devices):
            raise ValueError("Keine gültige Auswahl.")
        identifier = list(devices)[int(choice) - 1]
    if identifier not in devices:
        raise ValueError("Diese ID gehört zu keiner verfügbaren iOS-Destination des Schemes.")
    return devices[identifier]


def test(root, folder, identifier, mode, amount):
    command = BASE + [
        "-testPlan", PLAN, "-destination", "id=" + identifier,
        "-parallel-testing-enabled", "NO", "-derivedDataPath", str(root / "DerivedData"),
        "-resultBundlePath", str(folder / "Measurement.xcresult"),
    ]
    command.extend(f"-only-testing:{UI}/ShellPerformanceUITests/{method}" for method in METHODS)
    command.append("test")
    environment = dict(os.environ, TEST_RUNNER_TMC_PERFORMANCE_MODE=mode)
    with (folder / "xcodebuild.log").open("xb") as log, subprocess.Popen(
            command, cwd=root, env=environment, stdout=subprocess.PIPE, stderr=subprocess.STDOUT) as child:
        completed = 0
        try:
            for line in child.stdout:
                log.write(line)
                if b"TMC-Sample-Complete" in line:
                    completed += 1
                    print(f"Stichprobe {completed}/{amount} angehängt.", flush=True)
            return child.wait()
        except BaseException:
            child.terminate()
            raise


def export(folder):
    bundle = folder / "Measurement.xcresult"
    if not bundle.is_dir():
        return ["bundle"]
    tasks = {
        "Attachments": ["export", "attachments", "--output-path", str(folder / "Attachments")],
        "XCTest.json": ["get", "test-results", "summary"],
        "XCMetrics.json": ["get", "test-results", "metrics"],
        "XCScroll.json": ["get", "test-results", "metrics", "--test-id", f"ShellPerformanceUITests/{METHODS[1]}()"],
        "XCScrollTarget.json": ["get", "test-results", "metrics", "--test-id",
                                f"{UI}/ShellPerformanceUITests/{METHODS[1]}()"],
    }
    errors = []
    series_count = 0
    with (folder / "xcresulttool.log").open("xb") as log:
        for name, arguments in tasks.items():
            if "--test-id" in arguments and series_count >= 2:
                break
            command = ["xcrun", "xcresulttool"] + arguments + ["--path", str(bundle)]
            result = subprocess.run(command, stderr=log, stdout=subprocess.PIPE)
            if result.returncode:
                errors.append(name)
            elif name != "Attachments":
                (folder / name).write_bytes(result.stdout)
                if "metrics" in arguments:
                    series_count = max(series_count, len(scroll_metrics(folder / name)))
    return errors


def both_tests_passed(folder):
    path = folder / "XCTest.json"
    if not path.is_file():
        return False
    result = json.loads(path.read_bytes())
    return (result.get("result") == "Passed" and result.get("passedTests") == len(METHODS)
            and result.get("totalTestCount", len(METHODS)) == len(METHODS)
            and result.get("failedTests") == 0 and result.get("skippedTests", 0) == 0
            and result.get("expectedFailures", 0) == 0)
