"""Restore only exact versions owned by this installation; preflight everything."""
from common import BACKUP_NAME, PACKAGE_ID, PatchError, atomic_bytes, digest, inside, load_manifest, read_json, write_state


def rollback(root):
    backup = inside(root, BACKUP_NAME)
    state = read_json(backup / "STATE.json")
    if state.get("schema") != 1 or state.get("package_id") != PACKAGE_ID or state.get("root") != str(root):
        raise PatchError("Backup gehört nicht zu dieser Projektwurzel.")
    if not state.get("completed") and not state.get("inflight") and state.get("status") in ("preparing", "interrupted"):
        state["status"] = "rolled_back"
        write_state(backup, state)
        print("Vor dem ersten Quellwrite abgebrochen. Keine Projektdatei musste zurückgesetzt werden; Backup bleibt erhalten.")
        return
    if digest(backup / "MANIFEST.json") != state.get("manifest_sha256"):
        raise PatchError("Backupmanifest wurde geändert. Nichts zurückgesetzt.")
    manifest = load_manifest(backup)
    originals = inside(backup, "originals")
    if state.get("status") == "rolled_back":
        print("Dieser Rollback war bereits abgeschlossen. Keine Datei geändert.")
        return
    touched = set(state["completed"])
    if state.get("inflight"):
        touched.add(state["inflight"])
    items = {i["path"]: i for i in manifest["files"]}
    if not touched.issubset(items):
        raise PatchError("Backupstatus enthält unbekannte Dateien.")
    # All matching checks finish before the first restore/remove. Later user
    # edits block rollback instead of being overwritten or deleted.
    for rel in touched:
        item = items[rel]
        current = digest(inside(root, rel))
        if current not in (item["after"], item["before"]):
            raise PatchError("Rollback würde eine spätere Änderung überschreiben: " + rel)
        if item["before"] is not None and digest(inside(originals, rel)) != item["before"]:
            raise PatchError("Originalbackup fehlt oder wurde geändert: " + rel)
    state["status"] = "rolling_back"
    write_state(backup, state)
    for rel in reversed([i["path"] for i in manifest["files"] if i["path"] in touched]):
        item = items[rel]
        target = inside(root, rel)
        current = digest(target)
        if current == item["before"]:
            continue
        if current != item["after"]:
            raise PatchError("Datei während Rollback geändert: " + rel)
        if item["before"] is None:
            target.unlink()
        else:
            atomic_bytes(target, inside(originals, rel).read_bytes(), state["modes"].get(rel, 0o644))
        if digest(target) != item["before"]:
            raise PatchError("Rollback konnte nicht bestätigt werden: " + rel)
    state["status"] = "rolled_back"
    write_state(backup, state)
    print("Rollback vollständig. Passende Originale wiederhergestellt; neue Dateien nur bei exakt installiertem Stand entfernt.")
    print("Backup bleibt erhalten: " + str(backup))
