"""Offline checks with synthetic tool output and a throwaway project tree."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


RUNNER = Path(__file__).resolve().parents[1]
PHONE = "00008101-0123456789ABCDEF"
SIM = "12345678-0000-0000-ABCD-0123456789AB"
RUNTIME = "com.apple.CoreSimulator.SimRuntime.iOS-26-0"
SUITES = ["DisplaySettingsArchiveTests", "DefaultsLaunchProbeTests", "PerformanceDefaultsCheckTests",
          "DataSafetyIsolationTests", "TransientDisplaySettingsTests", "GroupSettingsHeaderLayoutTests",
          "OptionalTailAppRefreshTests", "DisplaySettingsRelaunchUITests"]
STUB = r"""#!/usr/bin/env python3
import json, os, sys
from pathlib import Path
root = Path(__file__).parent
args = sys.argv[1:]
developer = os.environ.get("DEVELOPER_DIR", "")
default = str(root / "Mac Default.app/Contents/Developer")
allowed = os.getenv("ALLOWED", "")
with (root / "calls").open("a") as log:
    print(json.dumps([developer, args]), file=log)
with (root / "tool-paths").open("a") as log:
    print(json.dumps([developer, os.environ["PATH"].split(os.pathsep)[0], args]), file=log)
if developer not in (allowed, allowed or default) and (not os.getenv("FAIL_LIST") or args[:1] != ["--find"]):
    print('xcrun: error: unable to find utility "simctl", not a developer tool or in PATH', file=sys.stderr)
    sys.exit(72)
if args[:1] == ["--find"]:
    assert args[1] in ("simctl", "xcodebuild", "xcresulttool")
    directory = developer or default
    if args[1] == os.getenv("FOREIGN_TOOL"):
        directory = str(root / "Other.app/Contents/Developer")
    if os.getenv("PIN_FAIL") and developer and os.environ["PATH"].split(os.pathsep)[0] == developer + "/usr/bin":
        sys.exit(72)
    print(directory + "/usr/bin/" + args[1])
elif args == ["simctl", "list", "devices", "available", "--json"]:
    if os.getenv("SERVICE_ERROR"):
        print("CoreSimulator unavailable", file=sys.stderr)
        sys.exit(1)
    print((root / "devices").read_text())
elif args == ["simctl", "list", "--json"]:
    catalog = root / "catalog"
    print(catalog.read_text() if catalog.exists() else '{"devices": {}, "runtimes": []}')
elif args[:2] == ["simctl", "bootstatus"]:
    assert args[2:] == ["12345678-0000-0000-ABCD-0123456789AB", "-b"]
    (root / "booted").touch()
elif args[:2] == ["simctl", "spawn"]:
    assert args[2:] == ["12345678-0000-0000-ABCD-0123456789AB", "defaults", "read", "-g", "AppleLanguages"]
    print(os.getenv("AFTER", '( "de-DE", "en-US" )') if (root / "request").exists() else '( "de-DE", "en-US" )')
elif "-showdestinations" in args:
    assert args[0] == "xcodebuild"
    print((root / "destinations").read_text())
elif "-showBuildSettings" in args:
    assert args[0] == "xcodebuild" and "-json" in args
    assert args[args.index("-scheme") + 1] == "filmfreaks"
    assert args[args.index("-destination") + 1] == "platform=iOS Simulator,id=12345678-0000-0000-ABCD-0123456789AB"
    print((root / "settings").read_text())
    sys.exit(int(os.getenv("CHECK_EXIT", "0")))
elif args[-1] == "test":
    assert args[0] == "xcodebuild"
    assert Path.cwd() == root
    (root / "request").write_text(json.dumps(args))
    if os.getenv("DIAGNOSTICS_72"):
        print("Failure collecting diagnostics from simulator: Process exited with error 72:")
        print(' xcrun: error: unable to find utility "simctl", not a developer tool or in PATH')
    if os.getenv("FIX01_LOG"):
        print("TMC-FIX01 synthetic layout evidence")
    if os.getenv("PREFS_FAIL"):
        print("Couldn't write values in CFPrefsPlistSource: Path not accessible")
    if not os.getenv("NO_BUNDLE"):
        Path(args[args.index("-resultBundlePath") + 1]).mkdir()
    sys.exit(int(os.getenv("EXIT_CODE", "0")))
elif args[:2] == ["xcresulttool", "get"]:
    assert Path(args[-1]).is_dir()
    if args[3] == "summary":
        summary = root / "summary"
        print(summary.read_text() if summary.exists() else
              json.dumps(dict(result="Passed", passedTests=50, failedTests=0)))
    elif args[3] == "tests":
        print((root / "tests").read_text())
    else:
        sys.exit(12)
else:
    sys.exit(13)
"""


class SimulatorOnly(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        self.runner = self.root / "Tools/TMCSimulator"
        self.runner.mkdir(parents=True)
        for file in ("TEST.command", "simulators.py", "run.py", "observation.py", "toolchain.py",
                     "destination_check.py", "simulator_inventory.py", "ui_report.py", "crash_report.py"):
            shutil.copyfile(RUNNER / file, self.runner / file)
        (self.root / "python3").symlink_to(sys.executable)
        for exe in ("xcodebuild", "xcrun"):
            path = self.root / exe
            path.write_text(STUB)
            path.chmod(0o700)
        self.plan = self.root / "TMC-Deutsch.xctestplan"
        self.plan.write_text(json.dumps(dict(defaultOptions={}, configurations=[{"options": {}}],
            testTargets=[dict(target=dict(name=t), parallelizable=False)
                         for t in ("filmfreaksTests", "filmfreaksUITests")])))
        self.results = self.root / "Ergebnisse & Prüfungen"
        self.request = self.root / "request"
        self.other = SIM[:-1] + "1"
        self.watch = SIM[:-1] + "2"
        self.ineligible = SIM[:-1] + "3"
        groups = {RUNTIME: [dict(name="Test", udid=uid, isAvailable=uid != self.other)
                            for uid in [SIM, self.other, self.ineligible]],
                  RUNTIME.replace("iOS", "watchOS"): [dict(name="Uhr", udid=self.watch, isAvailable=True)]}
        (self.root / "devices").write_text(json.dumps(dict(devices=groups)))
        (self.root / "destinations").write_text(f"""
Available destinations for the "filmfreaks" scheme:
 {{ platform:iOS, id:{PHONE}, name:Real }}
 {{ platform:iOS Simulator, arch:arm64, id:{SIM}, OS:26.0, name:Test }}
 {{ platform:iOS Simulator, arch:x86_64, id:{SIM}, OS:26.0, name:Test }}
 {{ platform:iOS Simulator, id:{self.other}, OS:26.0, name:Missing }}
 {{ platform:iOS Simulator, id:{self.watch}, OS:26.0, name:Wrong }}
Ineligible destinations for the "filmfreaks" scheme:
 {{ platform:iOS Simulator, id:{self.ineligible}, name:Ineligible }}
""")
        (self.root / "tests").write_text(json.dumps(dict(testNodes=[dict(children=[dict(name=s) for s in SUITES])])))

    def invoke(self, *args, status=0, **env):
        before = self.plan.read_bytes()
        environment = dict(os.environ, PATH=str(self.root) + os.pathsep + os.environ["PATH"],
                           HOME=str(self.root), DEVELOPER_DIR="")
        environment.update(env)
        result = subprocess.run(["bash", str(self.runner / "TEST.command"), "--output",
                                 str(self.results), *args], stdin=subprocess.DEVNULL,
                                env=environment,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        self.assertEqual(self.plan.read_bytes(), before)
        self.assertEqual(result.returncode, status, result.stdout)
        return result.stdout

    def test_list_intersects_and_deduplicates(self):
        output = self.invoke("--list")
        self.assertEqual(output.count(SIM), 1)
        for rejected in [PHONE, self.other, self.watch, self.ineligible]:
            self.assertNotIn(rejected, output)
        self.assertFalse(self.results.exists())

    def test_refuse_non_simulators_and_destinations_not_available(self):
        for value in (PHONE, self.other, self.watch, self.ineligible, SIM + ",platform=iOS"):
            self.invoke("--destination", value, status=1)
        self.assertFalse(self.request.exists())
        self.assertFalse((self.root / "booted").exists())

    def test_modes_and_kept_results(self):
        for args, count in [((), len(SUITES)), (("--mode", "unit"), 1), (("--mode", "full"), 2)]:
            self.invoke("--destination", SIM.lower(), *args)
            command = json.loads(self.request.read_text())
            self.assertEqual(command[command.index("-destination") + 1], "platform=iOS Simulator,id=" + SIM)
            self.assertEqual(command[command.index("-parallel-testing-enabled") + 1], "NO")
            groups = [arg for arg in command if arg.startswith("-only-testing:")]
            self.assertEqual(len(groups), count)
            if count == len(SUITES):
                self.assertEqual([x.split("/")[-1] for x in groups], SUITES)
            else:
                self.assertEqual(groups, ["-only-testing:filmfreaksTests", "-only-testing:filmfreaksUITests"][:count])
        self.assertEqual(len(list(self.results.glob("*/Tests.xcresult"))), 3)
        self.assertEqual(len(list(self.results.glob("*/xcodebuild.log"))), 3)
        self.assertEqual(len(list(self.results.glob("*/summary.json"))), 3)
        report = json.loads(next(self.results.glob("*/observation.json")).read_text())
        self.assertIs(report["languageOrderChanged"], False)
        self.assertEqual(report["primaryAfter"], "de")

    def test_change_in_language_stops_even_when_xcode_passes(self):
        self.invoke("--destination", SIM, AFTER='( "en-US", "de-DE" )', status=2)
        report = json.loads(next(self.results.glob("*/observation.json")).read_text())
        self.assertEqual(report["primaryBefore"], "de")
        self.assertEqual(report["primaryAfter"], "en")
        self.assertIs(report["languageOrderChanged"], True)

    def test_unavailable_read_is_never_marked_as_stable(self):
        self.invoke("--destination", SIM, AFTER="Unavailable", status=3)
        report = json.loads(next(self.results.glob("*/observation.json")).read_text())
        self.assertIsNone(report["languageOrderChanged"])

    def test_access_error_in_buildlog_flags_the_run(self):
        self.invoke("--destination", SIM, PREFS_FAIL="yes", status=2)
        report = json.loads(next(self.results.glob("*/observation.json")).read_text())
        self.assertEqual(report["preferencesErrorLines"], 1)

    def test_incomplete_or_failed_run_is_nonzero(self):
        (self.root / "tests").write_text('{"testNodes":[]}')
        self.invoke("--destination", SIM, status=1)
        self.invoke("--destination", SIM, NO_BUNDLE="1", status=1)
        self.invoke("--destination", SIM, EXIT_CODE="65", status=65)
        self.assertEqual(len(list(self.results.glob("*/Tests.xcresult"))), 2)
        self.assertEqual(len(list(self.results.glob("*/xcodebuild.log"))), 3)

    def test_reject_plan_overrides_without_changing_user_file(self):
        original = self.plan.read_text()
        for option in ("language", "region", "parallelizable"):
            plan = json.loads(original)
            if option == "parallelizable":
                plan["testTargets"][0][option] = True
            else:
                plan["configurations"][0]["options"][option] = "unexpected"
            self.plan.write_text(json.dumps(plan))
            self.invoke("--destination", SIM, status=1)
        self.assertFalse(self.request.exists())
