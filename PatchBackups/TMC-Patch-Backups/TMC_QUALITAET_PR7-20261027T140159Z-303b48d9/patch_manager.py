#!/usr/bin/env python3
"""Hash-checked installation and self-contained rollback of complete files."""
import argparse
from datetime import datetime, timezone
import hashlib
from pathlib import Path
import stat
import sys
import uuid

from tmc_patch_io import (
    PatchError, atomic_bytes, atomic_json, checked_path, digest,
    load_json, relative_path, validate_hash,
)


PACKAGE = Path(__file__).resolve().parent
PROJECT_FILE = "filmfreaks.xcodeproj/project.pbxproj"


def read_manifest(package):
    manifest = load_json(package / "manifest.json")
    if not isinstance(manifest, dict) or manifest.get("patch_id") != "TMC_QUALITAET_PR7":
        raise PatchError("Dieses Paket enthält kein gültiges PR-7-Manifest.")
    files = manifest.get("files")
    guards = manifest.get("guards")
    if not isinstance(files, list) or not files or not isinstance(guards, list):
        raise PatchError("Dateiliste oder Ausgangsprüfung fehlt.")
    seen = set()
    for item in files:
        if not isinstance(item, dict):
            raise PatchError("Ungültiger Dateieintrag.")
        path = str(relative_path(item.get("path")))
        if path in seen or path == "TMC-Patch-Backups" or path.startswith("TMC-Patch-Backups/"):
            raise PatchError("Doppelter oder reservierter Zielpfad: " + path)
        seen.add(path)
        validate_hash(item.get("before_sha256"), allow_none=True)
        validate_hash(item.get("after_sha256"))
    for path in seen:
        if any(str(parent) in seen for parent in relative_path(path).parents if str(parent) != "."):
            raise PatchError("Dateipfade überschneiden sich: " + path)
    guarded = set()
    for item in guards:
        if not isinstance(item, dict):
            raise PatchError("Ungültiger Eintrag der Ausgangsprüfung.")
        path = str(relative_path(item.get("path")))
        if path in seen or path in guarded:
            raise PatchError("Mehrfach verwendeter Prüfpfad: " + path)
        guarded.add(path)
        validate_hash(item.get("sha256"))
    if PROJECT_FILE not in guarded:
        raise PatchError("Die unveränderte Xcode-Projektprüfung fehlt.")
    return manifest


def project_root(value):
    candidate = Path(value).expanduser().absolute()
    if candidate.is_symlink() or not candidate.is_dir():
        raise PatchError("Bitte den echten Projektordner auswählen.")
    return candidate.resolve()


def preflight(package, root, manifest):
    for item in manifest["guards"]:
        if digest(checked_path(root, item["path"])) != item["sha256"]:
            raise PatchError("Ausgangsprüfung fehlgeschlagen: " + item["path"])
    states = []
    for item in manifest["files"]:
        payload = checked_path(package, "payload/" + item["path"])
        if digest(payload) != item["after_sha256"]:
            raise PatchError("Paketdatei beschädigt oder unvollständig: " + item["path"])
        current = digest(checked_path(root, item["path"]))
        if current == item["after_sha256"]:
            states.append("after")
        elif current == item["before_sha256"]:
            states.append("before")
        else:
            raise PatchError("Dateikonflikt; keine Datei geändert: " + item["path"])
    if all(state == "after" for state in states):
        return "installed"
    if "after" in states:
        raise PatchError("Gemischter Patchstand; keine Datei geändert. Vorherigen Patch vollständig zurückrollen.")
    return "ready"


def make_backup(package, root, manifest):
    parent = checked_path(root, "TMC-Patch-Backups")
    parent.mkdir(exist_ok=True)
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    backup = parent / ("TMC_QUALITAET_PR7-" + stamp + "-" + uuid.uuid4().hex[:8])
    backup.mkdir(mode=0o700)
    transaction = {"patch_id": manifest["patch_id"], "project_root": str(root),
                   "status": "preparing", "files": [], "touched": []}
    for item in manifest["files"]:
        target = checked_path(root, item["path"])
        if digest(target) != item["before_sha256"]:
            raise PatchError("Ausgangsdatei wurde während der Prüfung verändert: " + item["path"])
        entry = dict(item)
        entry["mode"] = stat.S_IMODE(target.stat().st_mode) if target.exists() else 0o644
        if item["before_sha256"] is not None:
            original = checked_path(backup, "originals/" + item["path"])
            atomic_bytes(original, target.read_bytes(), entry["mode"])
            if digest(original) != item["before_sha256"]:
                raise PatchError("Backupprüfung fehlgeschlagen: " + item["path"])
        transaction["files"].append(entry)
    for name in ("patch_manager.py", "tmc_patch_io.py", "ROLLBACK.command"):
        source = checked_path(package, name)
        atomic_bytes(backup / name, source.read_bytes(), 0o755 if name.endswith(".command") else 0o644)
    transaction["status"] = "applying"
    atomic_json(backup / "rollback.json", transaction)
    return backup, transaction


def restore(backup, transaction, paths):
    root = project_root(transaction["project_root"])
    transaction["status"] = "rolling_back"
    atomic_json(backup / "rollback.json", transaction)
    for item in reversed(transaction["files"]):
        if item["path"] not in paths:
            continue
        target = checked_path(root, item["path"])
        if digest(target) not in {item["before_sha256"], item["after_sha256"]}:
            raise PatchError("Datei während der Wiederherstellung verändert: " + item["path"])
        if item["before_sha256"] is None:
            if target.exists():
                target.unlink()
        else:
            original = checked_path(backup, "originals/" + item["path"])
            if digest(original) != item["before_sha256"]:
                raise PatchError("Backup während der Wiederherstellung verändert: " + item["path"])
            atomic_bytes(target, original.read_bytes(), item["mode"])
    transaction["status"] = "rolled_back"
    atomic_json(backup / "rollback.json", transaction)


def install(package, root, check_only=False):
    manifest = read_manifest(package)
    state = preflight(package, root, manifest)
    if state == "installed":
        print("PR 7 ist bereits vollständig installiert; nichts geändert.")
        return None
    if check_only:
        print("Ausgangsstand und Paketdateien geprüft; Installation möglich. Nichts geändert.")
        return None
    backup, transaction = make_backup(package, root, manifest)
    try:
        for item in manifest["files"]:
            target = checked_path(root, item["path"])
            if digest(target) != item["before_sha256"]:
                raise PatchError("Datei wurde während der Installation verändert: " + item["path"])
            transaction["touched"].append(item["path"])
            atomic_json(backup / "rollback.json", transaction)
            mode = next(entry["mode"] for entry in transaction["files"] if entry["path"] == item["path"])
            data = checked_path(package, "payload/" + item["path"]).read_bytes()
            if hashlib.sha256(data).hexdigest() != item["after_sha256"]:
                raise PatchError("Paketdatei wurde während der Installation verändert: " + item["path"])
            atomic_bytes(target, data, mode)
        transaction["status"] = "applied"
        atomic_json(backup / "rollback.json", transaction)
    except BaseException:
        try:
            restore(backup, transaction, set(transaction["touched"]))
        except BaseException as rollback_error:
            print("Automatische Wiederherstellung fehlgeschlagen. Backup: " + str(backup), file=sys.stderr)
            print(str(rollback_error), file=sys.stderr)
        raise
    print("PR 7 installiert. Backup und Doppelklick-Rollback: " + str(backup))
    return backup


def rollback(backup):
    backup = project_root(backup)
    transaction = load_json(backup / "rollback.json")
    if not isinstance(transaction, dict) or transaction.get("patch_id") != "TMC_QUALITAET_PR7":
        raise PatchError("Ungültiges Rollbackmanifest.")
    if transaction.get("status") == "rolled_back":
        print("Dieses Backup wurde bereits zurückgerollt; nichts geändert.")
        return
    if transaction.get("status") not in ("applying", "applied", "rolling_back"):
        raise PatchError("Backup hat keinen wiederherstellbaren Transaktionsstand.")
    root = project_root(transaction.get("project_root", ""))
    touched = set(transaction.get("touched", []))
    seen = set()
    for item in transaction["files"]:
        path = str(relative_path(item["path"]))
        if path in seen:
            raise PatchError("Doppelter Rollbackpfad.")
        seen.add(path)
        validate_hash(item["before_sha256"], allow_none=True)
        validate_hash(item["after_sha256"])
        current = digest(checked_path(root, path))
        allowed = {item["after_sha256"]} if transaction["status"] == "applied" else {item["before_sha256"]}
        if transaction["status"] == "applying" and path in touched:
            allowed.add(item["after_sha256"])
        if transaction["status"] == "rolling_back":
            allowed.add(item["after_sha256"])
        if current not in allowed:
            raise PatchError("Spätere Änderung; Rollback hat nichts geändert: " + path)
        if item["before_sha256"] is not None:
            original = checked_path(backup, "originals/" + path)
            if digest(original) != item["before_sha256"]:
                raise PatchError("Backup beschädigt: " + path)
    restore(backup, transaction, seen)
    print("PR 7 vollständig zurückgerollt; Originaldateien wiederhergestellt.")


def main():
    parser = argparse.ArgumentParser(description="TMC Qualitäts-PR 7 sicher installieren")
    parser.add_argument("project", nargs="?", default=str(Path.cwd()))
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--rollback", metavar="BACKUP")
    args = parser.parse_args()
    try:
        if args.rollback:
            rollback(Path(args.rollback))
        else:
            install(PACKAGE, project_root(args.project), args.check)
        return 0
    except KeyboardInterrupt:
        print("Abgebrochen. Status und gegebenenfalls Backuphinweis stehen oben.", file=sys.stderr)
        return 130
    except (PatchError, OSError, KeyError, TypeError, ValueError) as error:
        print("FEHLER: " + str(error), file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
