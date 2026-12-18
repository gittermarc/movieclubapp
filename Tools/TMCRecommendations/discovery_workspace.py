"""Re-use the shell benchmark's source hashing and owned build workspace, never its launch targets."""
from contextlib import contextmanager
import json
from pathlib import Path
import re
import sys

TOOLS = Path(__file__).resolve().parents[1]
ROOT = TOOLS.parent
for tool in ("TMCSimulator", "TMCPerformance"):
    directory = TOOLS / tool
    if not directory.is_dir() or directory.is_symlink() or any(
            item.is_symlink() for item in directory.glob("*.py")):
        raise ValueError(f"Werkzeug fehlt oder ist verlinkt. Bitte {tool} prüfen.")
    sys.path.append(str(directory))

from project import PLAN, SCHEME, UI, build_copy, temporary_workspace
from simulators import choose

SUITE = "RecommendationPerformanceUITests"
METHOD = "testDiscoveryPerformance"
TEST_ID = f"{UI}/{SUITE}/{METHOD}"
MODE_KEY = "TMC_DISCOVERY_MODE"


def verify_plan(source):
    path = source / f"{PLAN}.xctestplan"
    if not path.is_file() or path.is_symlink():
        raise ValueError("Der lokale Testplan fehlt oder ist verlinkt.")
    doc = json.loads(path.read_bytes())
    options = [doc["defaultOptions"]] + [cfg["options"] for cfg in doc["configurations"]]
    if (len(doc["testTargets"]) != 2 or
            {t["target"]["name"] for t in doc["testTargets"]} != {"filmfreaksTests", UI} or
            any(t.get("parallelizable") is not False for t in doc["testTargets"]) or
            any("language" in opt or "region" in opt for opt in options)):
        raise ValueError("Abweichender Testplan. Keine Messung gestartet.")


@contextmanager
def isolated_copy(source, mode):
    if mode not in ("quick", "full") or source != source.resolve():
        raise ValueError("Ungültiger Modus oder indirekter Projektpfad.")
    verify_plan(source)
    with temporary_workspace() as root:
        # Keep the PR4 checksum (three source trees), but never select its measurement mode.
        # Only the disposable project has a generated UI-only plan. All XCTest waits are retained.
        digest = build_copy(source, root, "quick")
        testers = list((root / UI).rglob(SUITE + ".swift"))
        if len(testers) != 1 or not re.search(
                r"\bfunc\s+" + METHOD + r"\s*\(", testers[0].read_text(encoding="utf-8")):
            raise ValueError("Der eindeutige PR11-Messtest fehlt.")
        path = root / f"{PLAN}.xctestplan"
        doc = json.loads(path.read_bytes())
        cfg, = doc["configurations"]
        entry, = cfg["options"]["environmentVariableEntries"]
        if (entry["key"] != "TMC_PERFORMANCE_MODE" or doc["defaultOptions"]["userAttachmentLifetime"] != "keepAlways"
                or [t["target"]["name"] for t in doc["testTargets"]] != [UI]
                or doc["testTargets"][0]["parallelizable"] is not False):
            raise ValueError("Unerwartetes Messplanformat.")
        cfg["name"] = "Entdecken " + mode
        entry.update(key=MODE_KEY, value=mode)
        path.write_text(json.dumps(doc, indent=2), encoding="utf-8")
        yield root, digest


def destination_folder(base, stamp, mode, token):
    base = base.expanduser().absolute()
    if (base != base.resolve() or base == ROOT or ROOT in base.parents or
            mode not in ("quick", "full") or not re.fullmatch(r"[a-f0-9]{12}", token)):
        raise ValueError("Ergebnisse bitte außerhalb des Projekts ohne Links ablegen.")
    result = base / f"{stamp:%Y%m%dT%H%M%SZ}-{mode}-{token}"
    result.mkdir(mode=0o700, parents=True, exist_ok=False)
    return result
