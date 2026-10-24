#!/usr/bin/env python3
"""CLI entry used by the macOS double-click launchers and local verification."""
import sys
from pathlib import Path

from common import BACKUP_NAME, PatchError, check_guards, digest, find_root, inside, load_manifest, project_lock, read_json
from install import install, preflight, verify_payload
from rollback import rollback


def check(root, package, manifest):
    verify_payload(package, manifest)
    check_guards(root, manifest)
    backup = inside(root, BACKUP_NAME)
    if not backup.exists():
        preflight(root, manifest)
        print("Ausgangsstand und vollständiges Paket passen. Keine Datei geändert.")
        return
    state = read_json(backup / "STATE.json")
    if state.get("status") != "installed":
        raise PatchError("Kein vollständig installierter Stand; Backupstatus: " + str(state.get("status")))
    if not all(digest(inside(root, i["path"])) == i["after"] for i in manifest["files"]):
        raise PatchError("Installierter Stand enthält Abweichungen.")
    print("Vollständiger installierter Stand geprüft. Keine Datei geändert.")


def main():
    if len(sys.argv) != 4 or sys.argv[1] not in ("install", "rollback", "check"):
        print("Aufruf: python3 installer/main.py install|rollback|check PAKETORDNER PROJEKTORDNER", file=sys.stderr)
        return 2
    action, package_name, selected = sys.argv[1:]
    try:
        root = find_root(selected)
        package = Path(package_name).resolve()
        if action == "check":
            check(root, package, load_manifest(package))
        else:
            with project_lock(root):
                if action == "install":
                    install(root, package, load_manifest(package))
                else:
                    rollback(root)
        return 0
    except (PatchError, OSError, ValueError, KeyError, TypeError) as error:
        print("ABGEBROCHEN: " + str(error), file=sys.stderr)
        print("Bei einer Teilinstallation das unveränderte Backup behalten und Rollback.command verwenden. Keine Appdaten werden bearbeitet.", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
