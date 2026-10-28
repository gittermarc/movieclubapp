"""Small, dependency-free filesystem boundary for the PR 7 installer."""
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import tempfile


class PatchError(Exception):
    pass


def relative_path(value):
    if not isinstance(value, str) or not value or any(ord(c) < 32 for c in value):
        raise PatchError("Ungültiger Dateipfad im Manifest.")
    path = PurePosixPath(value)
    if path.is_absolute() or path.as_posix() != value or "\\" in value:
        raise PatchError("Unsicherer Dateipfad: " + value)
    if any(part in (".", "..") for part in path.parts):
        raise PatchError("Unsicherer Dateipfad: " + value)
    return path


def checked_path(root, value):
    path = relative_path(value)
    current = root
    if root.is_symlink():
        raise PatchError("Verknüpfter Ordner wird abgewiesen: " + str(root))
    for index, part in enumerate(path.parts):
        current = current / part
        if current.is_symlink():
            raise PatchError("Verknüpfter Pfad wird abgewiesen: " + str(current))
        if index < len(path.parts) - 1 and current.exists() and not current.is_dir():
            raise PatchError("Ordner erwartet: " + str(current))
    return current


def validate_hash(value, allow_none=False):
    if allow_none and value is None:
        return
    if not isinstance(value, str) or re.fullmatch(r"[0-9a-f]{64}", value) is None:
        raise PatchError("Ungültige SHA-256-Prüfsumme im Manifest.")


def digest(path):
    if not path.exists():
        return None
    if not path.is_file():
        raise PatchError("Reguläre Datei erwartet: " + str(path))
    return hashlib.sha256(path.read_bytes()).hexdigest()


def load_json(path):
    if path.is_symlink():
        raise PatchError("Verknüpftes Manifest wird abgewiesen.")
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        raise PatchError("Manifest nicht lesbar: " + str(path)) from error


def atomic_bytes(path, data, mode=0o644):
    path.parent.mkdir(parents=True, exist_ok=True)
    descriptor, name = tempfile.mkstemp(prefix=".tmc-pr7-", dir=str(path.parent))
    temporary = Path(name)
    try:
        with os.fdopen(descriptor, "wb") as stream:
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
        temporary.chmod(mode)
        os.replace(str(temporary), str(path))
    finally:
        if temporary.exists():
            temporary.unlink()


def atomic_json(path, value):
    data = json.dumps(value, ensure_ascii=False, indent=2).encode("utf-8") + b"\n"
    atomic_bytes(path, data)
