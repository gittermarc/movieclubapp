#!/usr/bin/env python3
"""Hash-guarded source installer and rollback; never reads or writes app data."""
import argparse
import datetime
import contextlib
import fcntl
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import shutil
import subprocess
import sys
import tempfile


PACKAGE = Path(__file__).resolve().parent
BACKUP_FOLDER = "TMC_PR09_FIX01_Backups"


class InstallationError(Exception):
    pass


def digest(path):
    if not path.is_file():
        return None
    with path.open("rb") as source:
        value = hashlib.sha256()
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            value.update(chunk)
        return value.hexdigest()


def safe_relative(value):
    path = PurePosixPath(value)
    if path.is_absolute() or not path.parts or any(part in ("..", ".") for part in path.parts):
        raise InstallationError("Ungültiger relativer Paketpfad: " + value)
    return Path(*path.parts)


def safe_target(root, relative):
    path = root / safe_relative(relative)
    for candidate in (path, *path.parents):
        if candidate == root.parent:
            break
        if candidate.is_symlink():
            raise InstallationError("Symbolischer Link ist als Installationsziel nicht erlaubt: " + str(candidate))
    return path


def load_json(path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        raise InstallationError("Datei ist nicht lesbar: " + str(path)) from error


def atomic_json(path, value):
    atomic_bytes(path, (json.dumps(value, indent=2, ensure_ascii=False, sort_keys=True) + "\n").encode("utf-8"))


def atomic_bytes(path, value):
    descriptor, name = tempfile.mkstemp(prefix="tmc-pr09-", dir=path.parent)
    try:
        with os.fdopen(descriptor, "wb") as target:
            target.write(value)
            target.flush()
            os.fsync(target.fileno())
        os.replace(name, path)
    finally:
        if os.path.exists(name):
            os.unlink(name)


def choose_root(value):
    if value:
        return Path(value).expanduser().resolve()
    if sys.platform == "darwin":
        response = subprocess.run([
            "osascript", "-e",
            'POSIX path of (choose folder with prompt "Projektwurzel wählen: enthält filmfreaks.xcodeproj und filmfreaks")'
        ], check=False, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        if response.returncode != 0:
            raise InstallationError("Ordnerauswahl wurde abgebrochen; keine Datei wurde geändert.")
        return Path(response.stdout.strip()).resolve()
    response = input("Absolute Projektwurzel (enthält filmfreaks.xcodeproj): ").strip()
    if not response:
        raise InstallationError("Keine Projektwurzel gewählt; keine Datei wurde geändert.")
    return Path(response).expanduser().resolve()


@contextlib.contextmanager
def project_lock(root):
    folder = root / BACKUP_FOLDER
    if folder.is_symlink():
        raise InstallationError("Der Sicherungsordner darf kein symbolischer Link sein.")
    folder.mkdir(exist_ok=True)
    path = folder / ".installation.lock"
    if path.is_symlink():
        raise InstallationError("Die Installationssperre darf kein symbolischer Link sein.")
    descriptor = os.open(path, os.O_CREAT | os.O_RDWR | getattr(os, "O_NOFOLLOW", 0), 0o600)
    try:
        try:
            fcntl.flock(descriptor, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError as error:
            raise InstallationError("Eine andere Installation oder ein Rollback läuft bereits. Keine Quelldatei geändert.") from error
        yield
    finally:
        os.close(descriptor)


def verify_root(root, manifest):
    if not root.is_dir() or not (root / "filmfreaks.xcodeproj").is_dir() or not (root / "filmfreaks").is_dir() or not (root / "filmfreaksTests").is_dir():
        raise InstallationError("Falsche Projektwurzel. Der gewählte Ordner muss filmfreaks.xcodeproj, filmfreaks und filmfreaksTests enthalten.")
    for sentinel in manifest["sentinels"]:
        path = safe_target(root, sentinel["path"])
        if digest(path) != sentinel["sha256"]:
            raise InstallationError("Projektbasis stimmt nicht mit der ausgelieferten PR-09-Version überein: " + sentinel["path"] + ". Keine Datei geändert.")


def verify_payload(manifest):
    if manifest.get("schemaVersion") != 1 or manifest.get("packageID") != "TMC-PLANUNG-PR09-FIX01":
        raise InstallationError("Unbekanntes Paketmanifest.")
    paths = [entry["path"] for entry in manifest["files"]]
    if len(set(paths)) != len(paths):
        raise InstallationError("Doppelte Dateipfade im Manifest.")
    for entry in manifest["files"]:
        source = safe_target(PACKAGE / "files", entry["path"])
        if digest(source) != entry["afterSHA256"] or source.stat().st_size != entry["sizeBytes"]:
            raise InstallationError("Paketdatei fehlt oder ist beschädigt: " + entry["path"])


def preflight_install(root, manifest):
    installed = []
    original = []
    conflicts = []
    for entry in manifest["files"]:
        path = safe_target(root, entry["path"])
        actual = digest(path)
        if path.exists() and not path.is_file():
            conflicts.append(entry["path"] + " ist keine reguläre Datei")
        elif actual == entry["afterSHA256"]:
            installed.append(entry["path"])
        elif actual == entry["beforeSHA256"] and (entry["beforeSHA256"] is not None or not path.exists()):
            original.append(entry["path"])
        else:
            conflicts.append(entry["path"])
    if conflicts:
        raise InstallationError("Abweichende oder fremd geänderte Dateien; nichts wird überschrieben:\n  " + "\n  ".join(conflicts))
    if installed and original:
        raise InstallationError("Teilinstallation erkannt. Keine Datei geändert. Zuerst Rollback.command mit dem passenden vollständigen Sicherungsordner ausführen; danach erneut installieren.")
    return not original


def ensure_parents(root, path, created):
    missing = []
    parent = path.parent
    while parent != root and not parent.exists():
        missing.append(parent)
        parent = parent.parent
    for directory in reversed(missing):
        directory.mkdir()
        created.append(str(directory.relative_to(root)))


def rollback_backup(backup, root_override=None):
    receipt = load_json(backup / "receipt.json")
    manifest = load_json(backup / "manifest.json")
    root = Path(root_override).resolve() if root_override else Path(receipt["projectRoot"])
    verify_root(root, manifest)
    if receipt.get("packageID") != manifest.get("packageID"):
        raise InstallationError("Sicherung gehört nicht zu diesem Paket.")
    conflicts = []
    for entry in manifest["files"]:
        path = safe_target(root, entry["path"])
        actual = digest(path)
        if actual not in (entry["beforeSHA256"], entry["afterSHA256"]) or (path.exists() and not path.is_file()):
            conflicts.append(entry["path"])
        if entry["beforeSHA256"] is not None and digest(safe_target(backup / "original", entry["path"])) != entry["beforeSHA256"]:
            conflicts.append(entry["path"] + " (Sicherung beschädigt)")
    if conflicts:
        raise InstallationError("Rollback abgebrochen; spätere Änderungen oder beschädigte Sicherung bleiben erhalten:\n  " + "\n  ".join(conflicts))
    for entry in reversed(manifest["files"]):
        path = safe_target(root, entry["path"])
        if digest(path) != entry["afterSHA256"]:
            continue
        if entry["beforeSHA256"] is None:
            path.unlink()
        else:
            saved = safe_target(backup / "original", entry["path"])
            mode = saved.stat().st_mode & 0o777
            atomic_bytes(path, saved.read_bytes())
            path.chmod(mode)
    for relative in reversed(receipt.get("createdDirectories", [])):
        directory = safe_target(root, relative)
        if directory.is_dir():
            try:
                directory.rmdir()
            except OSError:
                pass
    receipt["state"] = "rolledBack"
    receipt["rolledBackAt"] = datetime.datetime.now(datetime.timezone.utc).isoformat()
    atomic_json(backup / "receipt.json", receipt)
    print("Rollback abgeschlossen. Ursprüngliche Quellstände wiederhergestellt; Appdaten bleiben erhalten.")


def install(root):
    manifest = load_json(PACKAGE / "manifest.json")
    verify_payload(manifest)
    verify_root(root, manifest)
    if preflight_install(root, manifest):
        print("PR 09 Fix 01 ist bereits vollständig installiert. Keine Datei geändert.")
        return
    backup_parent = root / BACKUP_FOLDER
    if backup_parent.is_symlink():
        raise InstallationError("Der Sicherungsordner darf kein symbolischer Link sein.")
    backup_parent.mkdir(exist_ok=True)
    timestamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
    backup = backup_parent / timestamp
    backup.mkdir()
    shutil.copy2(PACKAGE / "manifest.json", backup / "manifest.json")
    shutil.copy2(PACKAGE / "package_tool.py", backup / "package_tool.py")
    shutil.copy2(PACKAGE / "Rollback.command", backup / "Rollback.command")
    for entry in manifest["files"]:
        if entry["beforeSHA256"] is None:
            continue
        source = safe_target(root, entry["path"])
        destination = safe_target(backup / "original", entry["path"])
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, destination)
        if digest(destination) != entry["beforeSHA256"]:
            raise InstallationError("Sicherung konnte nicht exakt bestätigt werden: " + entry["path"])
    receipt = {"packageID": manifest["packageID"], "projectRoot": str(root), "state": "prepared", "createdDirectories": [], "installedFiles": []}
    atomic_json(backup / "receipt.json", receipt)
    try:
        receipt["state"] = "installing"
        atomic_json(backup / "receipt.json", receipt)
        for index, entry in enumerate(manifest["files"]):
            destination = safe_target(root, entry["path"])
            if digest(destination) != entry["beforeSHA256"]:
                raise InstallationError("Datei wurde nach der Vorprüfung geändert: " + entry["path"])
            ensure_parents(root, destination, receipt["createdDirectories"])
            atomic_json(backup / "receipt.json", receipt)
            mode = destination.stat().st_mode & 0o777 if destination.exists() else 0o644
            atomic_bytes(destination, safe_target(PACKAGE / "files", entry["path"]).read_bytes())
            destination.chmod(mode)
            if digest(destination) != entry["afterSHA256"]:
                raise InstallationError("Installationsprüfung fehlgeschlagen: " + entry["path"])
            receipt["installedFiles"].append(entry["path"])
            atomic_json(backup / "receipt.json", receipt)
            if os.environ.get("TMC_PR09_FIX01_TEST_FAIL_AFTER") == str(index + 1):
                raise InstallationError("Kontrollierter Testabbruch nach Datei " + str(index + 1))
        receipt["state"] = "installed"
        atomic_json(backup / "receipt.json", receipt)
    except BaseException:
        print("Installation unterbrochen. Gesicherte passende Dateien werden zurückgesetzt.", file=sys.stderr)
        try:
            rollback_backup(backup)
        except Exception as error:
            print("Automatisches Rollback benötigt Prüfung: " + str(error), file=sys.stderr)
            print("Vollständige Sicherung: " + str(backup), file=sys.stderr)
        raise
    print("PR 09 Fix 01 vollständig installiert und per SHA-256 geprüft.")
    print("Sicherung mit passendem Rollback: " + str(backup))
    print("Keine Projektkonfiguration und keine Appdaten geändert.")


def main():
    parser = argparse.ArgumentParser(description="TMC-PLANUNG-PR09-FIX01 sicher installieren oder zurücksetzen")
    parser.add_argument("action", choices=("install", "rollback"))
    parser.add_argument("path", nargs="?")
    parser.add_argument("--project-root")
    args = parser.parse_args()
    try:
        if args.action == "install":
            root = choose_root(args.path)
            verify_root(root, load_json(PACKAGE / "manifest.json"))
            with project_lock(root):
                install(root)
        else:
            if args.path:
                backup = Path(args.path).expanduser().resolve()
            elif (PACKAGE / "receipt.json").is_file():
                backup = PACKAGE
            else:
                raise InstallationError("Bitte Rollback.command aus dem passenden Sicherungsordner starten oder den Sicherungsordner als Argument übergeben.")
            receipt = load_json(backup / "receipt.json")
            root = Path(args.project_root).resolve() if args.project_root else Path(receipt["projectRoot"])
            verify_root(root, load_json(backup / "manifest.json"))
            with project_lock(root):
                rollback_backup(backup, args.project_root)
    except (InstallationError, OSError, ValueError) as error:
        print("ABBRUCH: " + str(error), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
