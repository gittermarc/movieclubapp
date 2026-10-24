"""Strict path, hash and atomic file primitives. Python 3 standard library only."""
import contextlib
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import tempfile

PACKAGE_ID = "TMC-PLANUNG-PR02-TESTBUILD-FIX01"
BACKUP_NAME = "TMC-PLANUNG-PR02-Testbuild-Fix01-Backup"


class PatchError(Exception):
    """An explicit refusal; no force or merge fallback exists."""


def digest(path):
    path = Path(path)
    if not path.exists():
        return None
    if path.is_symlink() or not path.is_file():
        raise PatchError("Keine reguläre Datei: " + str(path))
    return hashlib.sha256(path.read_bytes()).hexdigest()


def inside(base, relative):
    base = Path(base).resolve()
    rel = PurePosixPath(relative)
    if rel.is_absolute() or not rel.parts or any(p in (".", "..") for p in rel.parts) or "\\" in relative:
        raise PatchError("Ungültiger relativer Pfad: " + relative)
    current = base
    for part in rel.parts:
        current = current / part
        if current.is_symlink():
            raise PatchError("Symlink wird nicht verfolgt: " + str(current))
    if base not in current.resolve().parents:
        raise PatchError("Pfad verlässt die Basis: " + relative)
    return current


def read_json(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


def atomic_bytes(path, data, mode=0o644):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, name = tempfile.mkstemp(prefix=".tmc-pr02-", dir=str(path.parent))
    temporary = Path(name)
    try:
        with os.fdopen(fd, "wb") as stream:
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
        os.chmod(temporary, mode)
        os.replace(temporary, path)
    finally:
        if temporary.exists():
            temporary.unlink()


def write_state(backup, state):
    atomic_bytes(backup / "STATE.json", (json.dumps(state, ensure_ascii=False, indent=2) + "\n").encode("utf-8"), 0o600)


def load_manifest(package):
    manifest = read_json(package / "MANIFEST.json")
    if manifest.get("schema") != 1 or manifest.get("package_id") != PACKAGE_ID:
        raise PatchError("Falsches oder unbekanntes Paketmanifest.")
    paths = set()
    for item in manifest["files"]:
        rel = item["path"]
        path = PurePosixPath(rel)
        allowed = (path.parts[0] in ("filmfreaks", "filmfreaksTests", "filmfreaksUITests") and path.suffix == ".swift")
        allowed = allowed or (path.suffix == ".md" and (len(path.parts) == 1 or path.parts[0] == "Contracts"))
        if not allowed or rel.casefold() in paths:
            raise PatchError("Unzulässiger oder doppelter Zielpfad: " + rel)
        inside(package, rel)
        paths.add(rel.casefold())
        for value in (item["before"], item["after"]):
            if value is not None and (len(value) != 64 or any(c not in "0123456789abcdef" for c in value)):
                raise PatchError("Ungültige SHA-256 im Manifest.")
        if item["after"] is None or item["before"] == item["after"]:
            raise PatchError("Manifest enthält keinen vollständigen geänderten Zielstand.")
    if not paths:
        raise PatchError("Leeres Patchmanifest.")
    return manifest


def find_root(selection):
    selected = Path(selection).expanduser().resolve()
    candidates = {selected, selected / "filmfreaks", selected.parent}
    valid = [p for p in candidates if (p / "filmfreaks.xcodeproj/project.pbxproj").is_file()
             and (p / "filmfreaks/MovieNights/MovieNightEvent.swift").is_file()
             and (p / "filmfreaksTests").is_dir()]
    if len(valid) != 1:
        raise PatchError("Projektwurzel nicht eindeutig. Bitte den Ordner mit filmfreaks.xcodeproj und den drei Quellordnern wählen.")
    return valid[0]


def check_guards(root, manifest):
    for item in manifest["guards"]:
        if digest(inside(root, item["path"])) != item["sha256"]:
            raise PatchError("Unpassende Projektbasis/Konfiguration: " + item["path"])


@contextlib.contextmanager
def project_lock(root):
    lock_path = root / (PACKAGE_ID + ".lock")
    try:
        fd = os.open(lock_path, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600)
    except FileExistsError:
        raise PatchError("Ein Installer/Rollback läuft oder wurde unterbrochen. Lockdatei erst nach Prüfung entfernen: " + str(lock_path))
    original = os.fstat(fd)
    try:
        os.write(fd, (str(os.getpid()) + "\n").encode("ascii"))
        yield
    finally:
        os.close(fd)
        if lock_path.exists() and lock_path.stat().st_ino == original.st_ino:
            lock_path.unlink()
