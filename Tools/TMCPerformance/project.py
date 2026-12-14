"""Use the project's Debug scheme without touching the original checkout."""
from contextlib import contextmanager
import hashlib
import json
from pathlib import Path
import re
import shutil
import tempfile
import uuid
from xml.etree import ElementTree


PROJECT = "filmfreaks.xcodeproj"
SCHEME = "filmfreaks"
PLAN = "TMC-Deutsch"
UI = "filmfreaksUITests"
SOURCES = ("filmfreaks", "filmfreaksTests", UI)


def build_copy(project, root, mode):
    """Create just the three source roots and the required project metadata."""
    digest = hashlib.sha256()
    for folder in SOURCES:
        tree = project / folder
        if not tree.is_dir() or tree.is_symlink():
            raise ValueError(f"Projektordner ungültig oder verlinkt: {folder}")
        for path in sorted(tree.rglob("*")):
            relative = path.relative_to(project)
            if any(part in (".git", ".DS_Store", "xcuserdata") for part in relative.parts):
                continue
            if path.is_symlink():
                raise ValueError(f"Verlinkte Quelle in der Projektkopie: {relative}")
            target = root / relative
            if path.is_dir():
                target.mkdir(parents=True, exist_ok=True)
            elif path.is_file():
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(path, target)
                if target.suffix == ".swift":
                    digest.update(str(relative).encode() + b"\0" + hashlib.sha256(target.read_bytes()).digest())
            else:
                raise ValueError(f"Unbekannter Dateityp: {relative}")
    pbx = Path(PROJECT) / "project.pbxproj"
    scheme = Path(PROJECT) / "xcshareddata/xcschemes" / (SCHEME + ".xcscheme")
    for name in (pbx, scheme):
        source = project / name
        if source.resolve() != source or not source.is_file():
            raise ValueError(f"Erforderliche Projektdatei fehlt oder ist verlinkt: {name}")
        (root / name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, root / name)
    if not any((root / UI).rglob("ShellPerformanceUITests.swift")):
        raise ValueError("ShellPerformanceUITests.swift fehlt. Bitte zuerst PR 4 installieren.")
    write_plan(root, ElementTree.parse(root / scheme).getroot(), mode)
    return digest.hexdigest()


def write_plan(root, scheme, mode):
    """Supply the referenced plan only in the temporary copy, even when missing locally."""
    test = scheme.find("TestAction")
    if test is None or test.get("buildConfiguration") != "Debug":
        raise ValueError("Debug-Testaktion fehlt im Scheme filmfreaks.")
    plans = [entry.get("reference") for entry in test.findall("./TestPlans/TestPlanReference")]
    if f"container:{PLAN}.xctestplan" not in plans:
        raise ValueError("Unerwarteter Testplan im Scheme filmfreaks.")
    refs = {item.get("BlueprintName"): item for item in scheme.iter("BuildableReference")}

    def target(name):
        node = refs.get(name)
        if node is None or node.get("ReferencedContainer") != "container:" + PROJECT:
            raise ValueError(f"Target fehlt im Scheme: {name}")
        identifier = node.get("BlueprintIdentifier", "")
        if not re.fullmatch(r"[A-Fa-f0-9]{24}", identifier):
            raise ValueError(f"Ungültige Target-ID für {name}")
        return {"containerPath": "container:" + PROJECT, "identifier": identifier, "name": name}

    config = {"id": str(uuid.uuid4()).upper(), "name": "TMC " + mode, "options": {
        "environmentVariableEntries": [{"key": "TMC_PERFORMANCE_MODE", "value": mode}]}}
    plan = {"configurations": [config], "version": 1,
            "defaultOptions": {"targetForVariableExpansion": target(SCHEME), "codeCoverage": False,
                               "userAttachmentLifetime": "keepAlways"},
            "testTargets": [{"target": target(UI), "parallelizable": False}]}
    if mode == "full":
        # A single method executes 60 samples with three process launches each.
        # Per-phase XCTest waits are still bounded. The local plan is never edited.
        plan["defaultOptions"]["testTimeoutsEnabled"] = False
    (root / (PLAN + ".xctestplan")).write_text(json.dumps(plan, indent=2), encoding="utf-8")


@contextmanager
def temporary_workspace():
    root = Path(tempfile.mkdtemp(prefix="tmc-pr4-")).resolve()
    marker = root / ".tmc-pr4-workspace"
    nonce = uuid.uuid4().hex
    identity = root.stat()
    marker.write_text(nonce, encoding="utf-8")
    try:
        yield root
    finally:
        if (root.is_symlink() or not root.is_dir() or root.stat().st_ino != identity.st_ino
                or root.stat().st_dev != identity.st_dev or marker.is_symlink() or not marker.is_file()
                or marker.read_text(encoding="utf-8") != nonce):
            raise ValueError(f"Markierung geändert. Temporärer Ordner bleibt erhalten: {root}")
        shutil.rmtree(root)
