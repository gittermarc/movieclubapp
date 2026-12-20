"""Generate one UI-only test in an owned temporary copy. Never edit the original plan."""
from contextlib import contextmanager
import hashlib
import importlib.util
import json
from pathlib import Path
import re
import sys
import tempfile
import uuid

HERE = Path(__file__).absolute().parent
TOOLS = HERE.parent
ROOT = TOOLS.parent

# Load the existing simulator selection and workspace helpers from their
# reviewed sources. A stale bytecode file or a same-named module cannot
# introduce an alternative launch path.
DEPENDENCIES = {
    "TMCSimulator/simulator_inventory.py": "7af918c085d592253abdbc2ce79cb37a97076924e7b70bbcbeeb0ca4723613a6",
    "TMCSimulator/toolchain.py": "84a27e8fae8d5b754a5c5a3791fc8892768f9289c534615327a19f9dffabd101",
    "TMCSimulator/destination_check.py": "8bd4bb383fa8c912cf02cf0ce3016195ba769230c8a98e4a620cb62555cc6b46",
    "TMCSimulator/simulators.py": "5e24f485e8a12f7494ce0ca1641b5d259b90c02fd1b0c97d2b9ff62e8d53956d",
    "TMCSimulator/observation.py": "1fa7a269dbca362fd41013883b0ff0640bc572fee8f5e2568f05b24423cd2904",
    "TMCSimulator/crash_report.py": "7b856c333c567a7ec6de7e6cfc1a75e46a6037749b238adc6d269a8ab62815dc",
    "TMCSimulator/ui_report.py": "b1ce95b1ef64ad6a281d8acc9015b113db46d1e25b3c1f8584c23c40989fec59",
    "TMCPerformance/project.py": "6124fdd5d5530f1901485d80b7771c1e618400989e67a22fc81118c0a1e93431",
}


def load_tools():
    for name, digest in DEPENDENCIES.items():
        path = TOOLS / name
        if path != path.resolve() or not path.is_file():
            raise ValueError(f"Werkzeug fehlt oder ist verlinkt · {name}")
        source = path.read_bytes()
        if hashlib.sha256(source).hexdigest() != digest:
            raise ValueError(f"Abweichendes Werkzeug · {name}")
        spec = importlib.util.spec_from_file_location(path.stem, path)
        module = importlib.util.module_from_spec(spec)
        sys.modules[path.stem] = module
        exec(compile(source, str(path), "exec"), module.__dict__)


load_tools()
from project import PLAN, PROJECT, SCHEME, UI, build_copy, temporary_workspace

SUITE = "YearReviewPerformanceUITests"
METHOD = "testYearReviewMeasurement"
TEST_ID = f"{UI}/{SUITE}/{METHOD}"
TEMPLATE = SUITE + ".swift.template"
DATA = Path("filmfreaks/Testing/Performance/Data")
PLAN_FILE = PLAN + ".xctestplan"
PBX = Path(PROJECT) / "project.pbxproj"
SCHEME_FILE = Path(PROJECT) / "xcshareddata/xcschemes/filmfreaks.xcscheme"
PINS = {
    PBX: "40ec34c78d94e2163c1cdb4db6b9a3e37687763a88641b918ac19840ca33e401",
    SCHEME_FILE: "3874c1854788d2ed0472a3b8d6b6862a4290270629dfc90c4d33333afdd3a27f",
    Path(PLAN_FILE): "a27c06e8cadf2194dc83cf3527d502983eb33af786f13d0f91ba0fd61083fc29",
    DATA / "PerformanceCollection.swift": "89cad1d036f8b9f187f618de2527e1a43d42eb81210b4a4b0659f3c40411332d",
    DATA / "PerformanceCollection+Manifest.swift": "2a5ff872c8470a1b39e01852a51a72b8e8397b876250639ddde4d500b9e67f73",
    DATA / "PerformanceCollection+Generator.swift": "669e432080ab2184f5cdd1c52a6bd04fb7b279c80a835532bbdd13f4224e80e5",
}


def require(ok, message):
    if not ok:
        raise ValueError(message)


def verify_inputs(project, original):
    require(project == project.resolve(), "Indirekter Projektpfad.")
    for name, digest in PINS.items():
        path = project / name
        if original or name != Path(PLAN_FILE):
            require(path == path.resolve() and path.is_file()
                    and hashlib.sha256(path.read_bytes()).hexdigest() == digest,
                    f"Referenz stimmt nicht mit PR09 überein · {name}")


def environment(mode, run_id, device_id):
    require(mode in ("quick", "full"), "Unbekannter Messmodus.")
    for uid in (run_id, device_id):
        require(str(uuid.UUID(uid)).upper() == uid, "Ungültige Kennung.")
    require(run_id != device_id, "Lauf und Simulator müssen getrennte Kennungen haben.")
    return {"TMC_YEAR_REVIEW_MODE": mode, "TMC_YEAR_REVIEW_RUN_ID": run_id,
            "TMC_YEAR_REVIEW_SIMULATOR": device_id}


def configure(root, variables):
    path = root / PLAN_FILE
    doc = json.loads(path.read_bytes())
    config, = doc["configurations"]
    target, = doc["testTargets"]
    require(doc["defaultOptions"]["userAttachmentLifetime"] == "keepAlways"
            and target["target"]["name"] == UI and target["parallelizable"] is False
            and doc["defaultOptions"]["targetForVariableExpansion"]["name"] == SCHEME,
            "Ungültiger temporärer Testplan.")
    config["name"] = "Jahresrückblick " + variables["TMC_YEAR_REVIEW_MODE"]
    config["options"] = {"environmentVariableEntries":
                         [{"key": k, "value": v} for k, v in variables.items()]}
    path.write_text(json.dumps(doc, indent=2), encoding="utf-8")


@contextmanager
def isolated_copy(source):
    verify_inputs(source, True)
    temp = Path(tempfile.gettempdir()).resolve()
    require(source != temp and source not in temp.parents, "Temporärer Ordner im Projekt.")
    with temporary_workspace() as root:
        # The hash follows the three source roots of the existing benchmark.
        # Add the measurement test afterwards and fingerprint it independently.
        digest = build_copy(source, root, "quick")
        verify_inputs(root, False)
        template = HERE / TEMPLATE
        require(template.is_file() and template == template.resolve(), "Messvorlage fehlt oder ist verlinkt.")
        content = template.read_bytes()
        swift = content.decode("utf-8")
        require("#if DEBUG && targetEnvironment(simulator)" in swift and
                len(re.findall(r"\bclass\s+" + SUITE + r"\b", swift)) == 1 and
                re.findall(r"\bfunc\s+(test\w+)\s*\(", swift) == [METHOD],
                "Unerwartete Messmethode oder fehlende Simulatorgrenze.")
        for path in (root / UI).rglob("*.swift"):
            require(path.name.casefold() != (SUITE + ".swift").casefold()
                    and not re.search(r"\bclass\s+" + SUITE + r"\b", path.read_text(encoding="utf-8")),
                    "Messmethode schon im normalen Testtarget vorhanden.")
        with (root / UI / (SUITE + ".swift")).open("xb") as file:
            file.write(content)
        yield root, digest, hashlib.sha256(content).hexdigest()


def results(base, now, mode, run_id):
    base = base.absolute()
    require(base == base.resolve() and ROOT not in base.parents and base != ROOT,
            "Ergebnisordner bitte außerhalb des Projekts ohne Links wählen.")
    require(mode in ("quick", "full") and str(uuid.UUID(run_id)).upper() == run_id,
            "Ungültige Messkennung.")
    target = base / f"{now:%Y%m%dT%H%M%SZ}-{mode}-{run_id[:12]}"
    target.mkdir(mode=0o700, parents=True, exist_ok=False)
    return target
