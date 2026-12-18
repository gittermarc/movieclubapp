"""Run one guarded XCTest in a disposable copy. Only a selected iOS simulator can reach bootstatus."""
import json
import os
import subprocess

from discovery_workspace import MODE_KEY, PLAN, TEST_ID
from observation import languages, record
from run import verify_ui
from simulator_inventory import UUID
from simulators import BASE


def command(root, folder, identifier):
    if not UUID.fullmatch(identifier):
        raise ValueError("Keine konkrete Simulator-ID.")
    return BASE + [
        "-testPlan", PLAN, "-destination", f"platform=iOS Simulator,id={identifier}",
        "-parallel-testing-enabled", "NO", "-derivedDataPath", str(root / "DerivedData"),
        "-resultBundlePath", str(folder / "Measurement.xcresult"),
        f"-only-testing:{TEST_ID}", "test"
    ]


def execute(root, folder, identifier, mode, status):
    if mode not in ("quick", "full"):
        raise ValueError("Unbekannter Messmodus.")
    argv = command(root, folder, identifier)
    env = {k: v for k, v in os.environ.items() if not k.startswith(("TMC_", "TEST_RUNNER_TMC_"))}
    env["TEST_RUNNER_" + MODE_KEY] = mode
    with (folder / "xcodebuild.log").open("xb", buffering=0) as log:
        subprocess.run(["xcrun", "simctl", "bootstatus", identifier, "-b"], cwd=root,
                       stdout=log, stderr=subprocess.STDOUT, timeout=240, check=True)
        before = languages(identifier)
        if not before:
            print("Sprachreihenfolge vor dem Start nicht lesbar. Keine Messung gestartet.")
            status["observationExit"] = record(folder, before, None)
            return
        try:
            with subprocess.Popen(argv, cwd=root, env=env, stdout=subprocess.PIPE,
                                  stderr=subprocess.STDOUT) as child:
                completed = 0
                try:
                    for line in child.stdout:
                        log.write(line)
                        if b"TMC-Discovery-Complete" in line:
                            completed += 1
                            print(f"Probe {completed}/{status['expected']} angehängt.", flush=True)
                    status["xcodebuildExit"] = child.wait()
                except BaseException:
                    child.terminate()
                    raise
        finally:
            log.flush()
            status["observationExit"] = record(folder, before, languages(identifier))


def export(folder):
    bundle = folder / "Measurement.xcresult"
    if not bundle.is_dir() or bundle.is_symlink():
        return ["Measurement.xcresult"]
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


def successful_test(folder, identifier):
    try:
        summary = json.loads((folder / "summary.json").read_bytes())
        tree = json.loads((folder / "tests.json").read_bytes())
        verify_ui(summary, tree, (TEST_ID,))
        target, = summary["devicesAndConfigurations"]
        device = target["device"]
        return (summary.get("result") == "Passed" and summary.get("totalTestCount") == 1
                and summary.get("expectedFailures", 0) == 0
                and device["platform"] == "iOS Simulator" and device["deviceId"].upper() == identifier)
    except (ValueError, KeyError, TypeError, OSError, AttributeError):
        return False
