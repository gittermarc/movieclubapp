#!/usr/bin/env python3
"""Hash-checked installation and reversible restoration of TMC-CLUB-PR5."""

import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import subprocess
import sys
import tempfile
from datetime import datetime, timezone


PACKAGE = "TMC-CLUB-PR5"
DIGEST = re.compile(r"[0-9a-f]{64}\Z")
ALLOWED_ROOTS = {"filmfreaks", "filmfreaksTests", "filmfreaksUITests"}
NOTES = {"PROJECT_CONTEXT.md", "ARCHITECTURE_NOTES.md"}


class InstallError(Exception):
    pass


def sha(data):
    return hashlib.sha256(data).hexdigest()


def load_json(path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        raise InstallError("Manifest nicht lesbar: {} ({})".format(path, error)) from error


def safe_path(root, name):
    if not isinstance(name, str) or "\\" in name:
        raise InstallError("Ungültiger Dateipfad im Manifest.")
    relative = PurePosixPath(name)
    if (not name or relative.is_absolute() or str(relative) != name
            or any(part in {"..", "."} or part.endswith(".xcodeproj") for part in relative.parts)):
        raise InstallError("Nicht erlaubter Dateipfad: {}".format(name))
    if relative.parts[0] not in ALLOWED_ROOTS and name not in NOTES:
        raise InstallError("Datei außerhalb des PR-Bereichs: {}".format(name))
    result = root.joinpath(*relative.parts)
    current = result
    while current != root:
        if current.is_symlink():
            raise InstallError("Symbolische Links sind hier nicht erlaubt: {}".format(current))
        current = current.parent
    return result


def current_bytes(path):
    if path.exists() and not path.is_file():
        raise InstallError("Ziel ist keine reguläre Datei: {}".format(path))
    return path.read_bytes() if path.exists() else None


def digest_or_none(data):
    return None if data is None else sha(data)


def validate_entries(document):
    if not isinstance(document, dict) or document.get("format") != 1:
        raise InstallError("Unbekanntes Manifestformat.")
    entries = document.get("files")
    if not isinstance(entries, list) or not entries:
        raise InstallError("Das Manifest enthält keine Dateien.")
    seen = set()
    for entry in entries:
        if not isinstance(entry, dict):
            raise InstallError("Ungültiger Dateieintrag im Manifest.")
        name = entry.get("path")
        if not isinstance(name, str) or name in seen:
            raise InstallError("Fehlender oder doppelter Dateipfad im Manifest.")
        seen.add(name)
        for key in ("before_sha256", "after_sha256"):
            if key not in entry:
                raise InstallError("Fehlende Prüfsumme: {} ({})".format(name, key))
            value = entry.get(key)
            if key == "before_sha256" and value is None:
                continue
            if not isinstance(value, str) or not DIGEST.fullmatch(value):
                raise InstallError("Ungültige Prüfsumme: {} ({})".format(name, key))
    return entries


def validate_project(root):
    project = root / "filmfreaks.xcodeproj" / "project.pbxproj"
    if not project.is_file():
        raise InstallError("Bitte den Projektordner mit filmfreaks.xcodeproj auswählen.")
    content = project.read_text(encoding="utf-8")
    if "PBXFileSystemSynchronizedRootGroup" not in content:
        raise InstallError("Das Projekt besitzt keine synchronisierten Xcode-Dateigruppen.")
    for directory in sorted(ALLOWED_ROOTS):
        if not (root / directory).is_dir() or not re.search(
                r"path\s*=\s*\"?" + re.escape(directory) + r"\"?\s*;", content):
            raise InstallError("Synchronisierte Projektgruppe fehlt: {}".format(directory))
    markers = {
        "filmfreaks/ClubHome/ClubHomeSnapshotBuilder.swift": "enum ClubHomeSnapshotBuilder",
        "filmfreaks/AppShell/AppShellView.swift": "struct AppShellView",
    }
    for name, marker in markers.items():
        path = safe_path(root, name)
        if not path.is_file() or marker not in path.read_text(encoding="utf-8"):
            raise InstallError("PR 3/4-Projektbasis fehlt: {}".format(name))


def choose_project():
    if sys.platform != "darwin":
        raise InstallError("Bitte den Projektpfad als Argument angeben.")
    result = subprocess.run([
        "/usr/bin/osascript", "-e",
        'POSIX path of (choose folder with prompt "TMC-CLUB-PR5: Projektordner mit filmfreaks.xcodeproj auswählen")',
    ], text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False)
    if result.returncode != 0:
        raise InstallError("Ordnerauswahl abgebrochen.")
    return result.stdout.strip()


def prepare_install(package, root):
    entries = validate_entries(load_json(package / "manifest.json"))
    plan = []
    for entry in entries:
        name = entry["path"]
        source = safe_path(package / "files", name)
        target = safe_path(root, name)
        payload = current_bytes(source)
        if payload is None or sha(payload) != entry["after_sha256"]:
            raise InstallError("Lieferdatei fehlt oder ist verändert: {}".format(name))
        old = current_bytes(target)
        actual = digest_or_none(old)
        if actual == entry["after_sha256"]:
            continue
        if actual != entry["before_sha256"]:
            raise InstallError("Abweichende Projektdatei; keine Änderung vorgenommen: {}".format(name))
        plan.append({"path": name, "target": target, "old": old, "new": payload,
                     "mode": target.stat().st_mode & 0o777 if old is not None else 0o644})
    return plan, len(entries)


def verify_unchanged(plan):
    for item in plan:
        if current_bytes(item["target"]) != item["old"]:
            raise InstallError("Projektdatei wurde während der Prüfung verändert: {}".format(item["path"]))


def atomic_write(path, data, mode, created_dirs):
    missing = []
    parent = path.parent
    while not parent.exists():
        missing.append(parent)
        parent = parent.parent
    for directory in reversed(missing):
        directory.mkdir()
        created_dirs.append(directory)
    descriptor, temporary = tempfile.mkstemp(prefix=".tmc-pr5-", dir=str(path.parent))
    try:
        with os.fdopen(descriptor, "wb") as stream:
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
        os.chmod(temporary, mode)
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


def apply_plan(plan):
    verify_unchanged(plan)
    completed = []
    created_dirs = []
    try:
        for item in plan:
            if current_bytes(item["target"]) != item["old"]:
                raise InstallError("Projektdatei zwischenzeitlich verändert: {}".format(item["path"]))
            if item["new"] is None:
                item["target"].unlink()
            else:
                atomic_write(item["target"], item["new"], item["mode"], created_dirs)
            completed.append(item)
    except Exception as error:
        failures = []
        for item in reversed(completed):
            try:
                if item["old"] is None:
                    item["target"].unlink(missing_ok=True)
                else:
                    atomic_write(item["target"], item["old"], item["mode"], created_dirs)
            except Exception as rollback_error:
                failures.append("{}: {}".format(item["path"], rollback_error))
        for directory in reversed(created_dirs):
            try:
                directory.rmdir()
            except OSError:
                pass
        detail = " Rücknahme fehlgeschlagen: " + "; ".join(failures) if failures else " Änderungen wurden zurückgenommen."
        raise InstallError("Schreiben fehlgeschlagen: {}.{}".format(error, detail)) from error


def create_backup(package, root, plan):
    backup_parent = root / "TMC-Backups"
    if backup_parent.is_symlink():
        raise InstallError("Der Backup-Ordner darf kein symbolischer Link sein.")
    backup_parent.mkdir(exist_ok=True)
    stamp = datetime.now(timezone.utc).strftime("%Y%m%d-%H%M%S")
    backup = Path(tempfile.mkdtemp(prefix=PACKAGE + "-" + stamp + "-", dir=str(backup_parent)))
    entries = []
    try:
        for item in plan:
            if item["old"] is not None:
                destination = safe_path(backup / "files", item["path"])
                destination.parent.mkdir(parents=True, exist_ok=True)
                destination.write_bytes(item["old"])
                os.chmod(destination, item["mode"])
            entries.append({"path": item["path"], "before_sha256": digest_or_none(item["old"]),
                            "after_sha256": sha(item["new"]), "mode": item["mode"]})
        document = {"format": 1, "package": PACKAGE, "project_root": str(root), "files": entries}
        (backup / "restore-manifest.json").write_text(json.dumps(document, indent=2) + "\n", encoding="utf-8")
        for name in ("install_support.py", "Restore.command"):
            shutil.copy2(package / name, backup / name)
        os.chmod(backup / "Restore.command", 0o755)
    except Exception:
        shutil.rmtree(backup)
        raise
    return backup


def prepare_restore(backup, root, document):
    if document.get("package") != PACKAGE:
        raise InstallError("Kein passendes TMC-CLUB-PR5-Backup.")
    entries = validate_entries(document)
    plan = []
    for entry in entries:
        target = safe_path(root, entry["path"])
        original = None
        if entry["before_sha256"] is not None:
            original = current_bytes(safe_path(backup / "files", entry["path"]))
            if original is None or sha(original) != entry["before_sha256"]:
                raise InstallError("Backup-Datei fehlt oder ist verändert: {}".format(entry["path"]))
        current = current_bytes(target)
        actual = digest_or_none(current)
        if actual == entry["before_sha256"]:
            continue
        if actual != entry["after_sha256"]:
            raise InstallError("Nach Installation geänderte Datei; Wiederherstellung abgebrochen: {}".format(entry["path"]))
        mode = entry.get("mode", 0o644)
        if not isinstance(mode, int) or not 0 <= mode <= 0o777:
            raise InstallError("Ungültige Dateirechte im Backup.")
        plan.append({"path": entry["path"], "target": target, "old": current,
                     "new": original, "mode": mode})
    return plan, len(entries)


def main():
    parser = argparse.ArgumentParser(description="TMC-CLUB-PR5 mit Prüfung und Backup installieren.")
    commands = parser.add_subparsers(dest="command", required=True)
    install = commands.add_parser("install")
    install.add_argument("project", nargs="?")
    install.add_argument("--check", action="store_true", help="Nur prüfen; keine Dateien schreiben.")
    restore = commands.add_parser("restore")
    restore.add_argument("backup", help="Backup-Ordner mit restore-manifest.json")
    restore.add_argument("--check", action="store_true", help="Wiederherstellung nur prüfen.")
    arguments = parser.parse_args()
    package = Path(__file__).resolve().parent
    if arguments.command == "install":
        root = Path(arguments.project or choose_project()).expanduser().resolve()
        validate_project(root)
        plan, count = prepare_install(package, root)
        print("Prüfung erfolgreich: {} Dateien, {} Änderungen.".format(count, len(plan)))
        if arguments.check or not plan:
            return
        verify_unchanged(plan)
        backup = create_backup(package, root, plan)
        print("Backup: {}".format(backup), flush=True)
        apply_plan(plan)
        print("Installation abgeschlossen. Wiederherstellung: {}".format(backup / "Restore.command"))
    else:
        backup = Path(arguments.backup).expanduser().resolve()
        document = load_json(backup / "restore-manifest.json")
        if not isinstance(document, dict) or not isinstance(document.get("project_root"), str):
            raise InstallError("Projektpfad im Backup fehlt.")
        root = Path(document["project_root"]).resolve()
        validate_project(root)
        plan, count = prepare_restore(backup, root, document)
        print("Wiederherstellung geprüft: {} Dateien, {} Änderungen.".format(count, len(plan)))
        if not arguments.check:
            apply_plan(plan)
            print("Wiederherstellung abgeschlossen.")


if __name__ == "__main__":
    try:
        main()
    except (InstallError, OSError, ValueError) as failure:
        print("FEHLER: {}".format(failure), file=sys.stderr)
        sys.exit(1)
