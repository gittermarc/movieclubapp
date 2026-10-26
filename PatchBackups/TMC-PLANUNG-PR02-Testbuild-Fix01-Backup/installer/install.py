"""Preflight all targets, back up originals, then replace exact known versions."""
from pathlib import Path
import shutil

from common import BACKUP_NAME, PACKAGE_ID, PatchError, atomic_bytes, check_guards, digest, inside, read_json, write_state


def verify_payload(package, manifest):
    payload_root = inside(package, "payload")
    for item in manifest["files"]:
        path = inside(payload_root, item["path"])
        if digest(path) != item["after"]:
            raise PatchError("Paketdatei fehlt oder wurde geändert: " + item["path"])
    for item in manifest["package_files"]:
        if digest(inside(package, item["path"])) != item["sha256"]:
            raise PatchError("Paketprüfung fehlgeschlagen: " + item["path"])


def preflight(root, manifest):
    check_guards(root, manifest)
    for item in manifest["files"]:
        current = digest(inside(root, item["path"]))
        if current != item["before"]:
            if current == item["after"]:
                raise PatchError("Bereits gepatchte Datei ohne passenden Gesamtzustand; Teilinstallation: " + item["path"])
            raise PatchError("Ausgangsdatei weicht ab oder neue Datei existiert schon: " + item["path"] + ". Keine fremden Änderungen werden überschrieben.")


def install(root, package, manifest):
    verify_payload(package, manifest)
    backup = inside(root, BACKUP_NAME)
    if backup.exists():
        state = read_json(backup / "STATE.json")
        if state.get("package_id") != PACKAGE_ID or state.get("root") != str(root):
            raise PatchError("Unbekannter Backupstand. Installation abgebrochen.")
        if state.get("status") == "installed" and state.get("manifest_sha256") == digest(package / "MANIFEST.json"):
            check_guards(root, manifest)
            if all(digest(inside(root, i["path"])) == i["after"] for i in manifest["files"]):
                print("PR 02 ist bereits vollständig installiert. Keine Datei geändert.")
                return
        raise PatchError("Backup/Teilinstallation vorhanden. Erst passenden Rollback ausführen; abgeschlossene Backups vor erneuter Installation separat aufbewahren: " + str(backup))
    preflight(root, manifest)
    backup.mkdir(mode=0o700)
    state = {"schema": 1, "package_id": PACKAGE_ID, "root": str(root), "status": "preparing",
             "manifest_sha256": digest(package / "MANIFEST.json"), "completed": [], "inflight": None, "modes": {}}
    write_state(backup, state)
    try:
        atomic_bytes(backup / "MANIFEST.json", (package / "MANIFEST.json").read_bytes())
        shutil.copytree(package / "installer", backup / "installer", ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))
        shutil.copy2(package / "Rollback.command", backup / "Rollback.command")
        for item in manifest["files"]:
            if item["before"] is not None:
                source = inside(root, item["path"])
                state["modes"][item["path"]] = source.stat().st_mode & 0o777
                destination = inside(backup / "originals", item["path"])
                atomic_bytes(destination, source.read_bytes(), state["modes"][item["path"]])
                if digest(destination) != item["before"]:
                    raise PatchError("Ausgangsdatei während Backup geändert: " + item["path"])
        preflight(root, manifest)
        state["status"] = "installing"
        write_state(backup, state)
        for item in manifest["files"]:
            path = inside(root, item["path"])
            check_guards(root, manifest)
            if digest(path) != item["before"]:
                raise PatchError("Datei während Installation geändert: " + item["path"])
            state["inflight"] = item["path"]
            write_state(backup, state)
            if digest(path) != item["before"]:
                raise PatchError("Gleichzeitige Dateiänderung: " + item["path"])
            atomic_bytes(path, inside(package / "payload", item["path"]).read_bytes(), state["modes"].get(item["path"], 0o644))
            if digest(path) != item["after"]:
                raise PatchError("Installierte Datei konnte nicht bestätigt werden: " + item["path"])
            state["completed"].append(item["path"])
            state["inflight"] = None
            write_state(backup, state)
        check_guards(root, manifest)
        if not all(digest(inside(root, i["path"])) == i["after"] for i in manifest["files"]):
            raise PatchError("Gesamtprüfung nach Installation fehlgeschlagen.")
        state["status"] = "installed"
        write_state(backup, state)
    except Exception:
        state["status"] = "interrupted"
        write_state(backup, state)
        raise
    print("PR 02 vollständig installiert; alle Zielhashes geprüft.")
    print("Backup und eigenständiger Rollback: " + str(backup))
