#!/usr/bin/env python3
"""Apply only reviewed source files; never access an application data container."""
import argparse
import datetime
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import shlex
import shutil
import sys
import tempfile
import uuid


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest() if path.is_file() else None


def relative_path(value):
    item = PurePosixPath(value)
    if item.is_absolute() or not item.parts or any(p in (".", "..") for p in item.parts) or "\\" in value:
        raise ValueError("Ungültiger relativer Paketpfad: " + value)
    if any(p.endswith(".xcodeproj") for p in item.parts):
        raise ValueError("Projektdateien dürfen nicht ersetzt werden.")
    if item.parts[0] not in ("filmfreaks", "filmfreaksTests", "filmfreaksUITests", "PROJECT_CONTEXT.md", "ARCHITECTURE_NOTES.md"):
        raise ValueError("Nicht freigegebener Paketpfad: " + value)
    return Path(*item.parts)


def checked_path(root, value):
    path = root / relative_path(value)
    if not path.resolve().is_relative_to(root.resolve()):
        raise ValueError("Pfad verlässt das Projekt: " + value)
    cursor = path
    while cursor != root:
        if cursor.is_symlink():
            raise ValueError("Symlink wird nicht überschrieben: " + value)
        cursor = cursor.parent
    if path.exists() and not path.is_file():
        raise ValueError("Dateipfad ist ein Verzeichnis: " + value)
    return path


def atomic_copy(source, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    descriptor, name = tempfile.mkstemp(prefix="tmc-install-", dir=target.parent)
    os.close(descriptor)
    staged = Path(name)
    try:
        shutil.copy2(source, staged)
        os.replace(staged, target)
    finally:
        staged.unlink(missing_ok=True)


def project_check(root, expected_hash):
    project = root / "filmfreaks.xcodeproj" / "project.pbxproj"
    if not project.is_file() or not (root / "filmfreaks").is_dir() or not (root / "filmfreaksTests").is_dir():
        raise ValueError("Bitte den Projektordner mit filmfreaks.xcodeproj und den Quellordnern wählen.")
    if digest(project) != expected_hash:
        raise ValueError("Die Xcode-Projektdatei entspricht nicht dem bereitgestellten Ausgangsprojekt. Es wurde nichts installiert.")


def restore(backup, dry_run):
    backup = backup.resolve()
    record = json.loads((backup / "backup.json").read_text())
    root = Path(record["project_root"]).resolve()
    if backup.parent != root / "TMC-Backups":
        raise ValueError("Die Sicherung liegt nicht im erwarteten Projektordner.")
    project_check(root, record["project_sha256"])
    pending = []
    for entry in record["files"]:
        target = checked_path(root, entry["path"])
        current = digest(target)
        if current == entry["before_sha256"]:
            continue
        if current != entry["after_sha256"]:
            raise ValueError("Seit der Installation verändert; Rücksicherung abgebrochen: " + entry["path"])
        original = backup / "original" / relative_path(entry["path"])
        if entry["before_sha256"] is not None and digest(original) != entry["before_sha256"]:
            raise ValueError("Sicherungsdatei fehlt oder ist verändert: " + entry["path"])
        pending.append((entry, target, original))
    if dry_run:
        print("Rücksicherung geprüft:", len(pending), "Dateien; keine Änderung.")
        return
    for entry, target, original in pending:
        if entry["before_sha256"] is None:
            target.unlink(missing_ok=True)
        else:
            atomic_copy(original, target)
    print("Quellcode zurückgesichert:", len(pending), "Dateien. App-Daten wurden nicht berührt.")


def install(root, package, dry_run):
    root = root.resolve()
    manifest = json.loads((package / "manifest.json").read_text())
    if manifest["format_version"] != 1:
        raise ValueError("Unbekanntes Paketformat.")
    project_check(root, manifest["project_sha256"])
    pending = []
    seen = set()
    for entry in manifest["files"]:
        name = entry["path"]
        if name in seen:
            raise ValueError("Doppelter Paketpfad: " + name)
        seen.add(name)
        source = checked_path(package / "payload", name)
        target = checked_path(root, name)
        if digest(source) != entry["after_sha256"]:
            raise ValueError("Paketdatei fehlt oder ist verändert: " + name)
        current = digest(target)
        if current == entry["after_sha256"]:
            continue
        if current != entry["before_sha256"]:
            raise ValueError("Lokale Änderung oder anderer Projektstand; nichts installiert: " + name)
        pending.append((entry, source, target))
    if dry_run:
        print("Projekt und Paket geprüft:", len(pending), "Dateien würden installiert; keine Änderung.")
        return
    if not pending:
        print("Alle Paketdateien sind bereits aktuell. App-Daten wurden nicht berührt.")
        return
    backup_parent = root / "TMC-Backups"
    if backup_parent.is_symlink():
        raise ValueError("Der Sicherungsordner darf kein Symlink sein.")
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%d-%H%M%S")
    backup = backup_parent / ("DATASAFETY-PR1-Testfix1-" + stamp + "-" + uuid.uuid4().hex[:8])
    backup.mkdir(parents=True)
    for entry, source, target in pending:
        if entry["before_sha256"] is not None:
            original = backup / "original" / relative_path(entry["path"])
            original.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(target, original)
            if digest(original) != entry["before_sha256"]:
                raise ValueError("Sicherung konnte nicht überprüft werden: " + entry["path"])
    record = {
        "format_version": 1, "project_root": str(root),
        "project_sha256": manifest["project_sha256"], "files": [item[0] for item in pending]
    }
    (backup / "backup.json").write_text(json.dumps(record, indent=2) + "\n")
    shutil.copy2(package / "install_patch.py", backup / "restore_patch.py")
    restore_command = backup / "Restore_Source_Backup.command"
    restore_command.write_text(
        '#!/bin/bash\nset -euo pipefail\n'
        'SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"\n'
        'python3 "$SCRIPT_DIR/restore_patch.py" --restore "$SCRIPT_DIR"\n'
        'read -r -p "Zum Schließen Eingabetaste drücken. " _answer\n'
    )
    restore_command.chmod(0o755)
    applied = []
    try:
        for entry, source, target in pending:
            # Recheck immediately before each write, including after making backups.
            if digest(target) != entry["before_sha256"]:
                raise ValueError("Datei während der Installation verändert: " + entry["path"])
            applied.append((entry, target))
            atomic_copy(source, target)
            if digest(target) != entry["after_sha256"]:
                raise ValueError("Kopierprüfung fehlgeschlagen: " + entry["path"])
    except Exception as failure:
        rollback_errors = []
        for entry, target in reversed(applied):
            try:
                if digest(target) not in (entry["before_sha256"], entry["after_sha256"]):
                    raise ValueError("Zwischenzeitliche Änderung wird bei der Rücksicherung erhalten: " + entry["path"])
                if entry["before_sha256"] is None:
                    target.unlink(missing_ok=True)
                else:
                    atomic_copy(backup / "original" / relative_path(entry["path"]), target)
            except Exception as rollback_failure:
                rollback_errors.append(str(rollback_failure))
        if rollback_errors:
            raise RuntimeError("Installation fehlgeschlagen; Rücksicherung unvollständig. Sicherung: " + str(backup) + "\n" + "\n".join(rollback_errors)) from failure
        raise RuntimeError("Installation abgebrochen und Quellcode zurückgesichert: " + str(failure)) from failure
    print("Installiert:", len(pending), "Dateien.")
    print("Quellcode-Sicherung:", backup)
    print("Xcode-Projektdatei und App-Daten wurden nicht verändert.")


def main():
    parser = argparse.ArgumentParser(description="TMC-DATASAFETY-PR1-Testfix1 Quellcode-Installer")
    parser.add_argument("project", nargs="?")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--restore", type=Path)
    args = parser.parse_args()
    if args.restore:
        restore(args.restore, args.dry_run)
        return
    path = args.project
    if path is None:
        supplied = shlex.split(input("Projektordner mit filmfreaks.xcodeproj hier hineinziehen und Eingabetaste drücken: "))
        if len(supplied) != 1:
            raise ValueError("Bitte genau einen Projektordner angeben.")
        path = supplied[0]
    install(Path(path).expanduser(), Path(__file__).resolve().parent, args.dry_run)


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print("FEHLER:", error, file=sys.stderr)
        sys.exit(1)
