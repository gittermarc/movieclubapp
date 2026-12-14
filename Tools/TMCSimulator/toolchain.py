"""Resolve Apple's tools for this process only. Never change the Mac's selection."""
import json
import os
from pathlib import Path
import subprocess


def candidates():
    preferred = os.environ.get("DEVELOPER_DIR")
    if preferred:
        yield preferred
    yield None  # Use the Mac's active developer directory without an override.
    for folder in (Path("/Applications"), Path.home() / "Applications"):
        apps = sorted(folder.glob("Xcode*.app"), key=lambda p: (p.name != "Xcode.app", p.name))
        for app in apps:
            developer = app / "Contents" / "Developer"
            if developer.is_dir():
                yield str(developer)


def probe(arguments, env, root):
    try:
        return subprocess.run(["xcrun", *arguments], cwd=root, env=env, text=True,
                              capture_output=True, timeout=60)
    except FileNotFoundError as error:
        raise ValueError("xcrun fehlt. Bitte Xcode auf dem Mac öffnen und einrichten.") from error
    except subprocess.TimeoutExpired as error:
        raise ValueError("xcrun antwortet nicht. Bitte Xcode und Simulator prüfen.") from error


def pinned_environment(root, env, paths):
    """Keep xcodebuild and its diagnostic children on the same developer tools."""
    build = Path(paths["xcodebuild"])
    if not build.is_absolute() or len(build.parts) < 5 or build.parts[-3:] != ("usr", "bin", "xcodebuild"):
        raise ValueError("Der gemeldete Xcode-Pfad ist nicht eindeutig.")
    developer = build.parents[2]
    for tool, previous in paths.items():
        path = Path(previous)
        if (path.name != tool or not path.is_relative_to(developer) or ".." in path.parts
                or os.pathsep in previous or len(previous.splitlines()) != 1):
            raise ValueError(f"{tool} gehört nicht zur erkannten Xcode-Auswahl.")
    bins = dict.fromkeys(str(Path(path).parent) for path in paths.values())
    search = os.pathsep.join([*bins, env.get("PATH", os.defpath)])
    pinned = dict(env, DEVELOPER_DIR=str(developer), PATH=search)
    for tool, previous in paths.items():
        found = probe(["--find", tool], pinned, root)
        if found.returncode or found.stdout.strip() != previous:
            raise ValueError(f"{tool} konnte unter dem gewählten Xcode nicht erneut bestätigt werden.")
    return pinned


def simulator_devices(root):
    failures = []
    seen = set()
    for developer in candidates():
        if developer in seen:
            continue
        seen.add(developer)
        env = os.environ.copy()
        if developer is None:
            env.pop("DEVELOPER_DIR", None)
        else:
            env["DEVELOPER_DIR"] = developer
        paths = {}
        for tool in ("simctl", "xcodebuild", "xcresulttool"):
            found = probe(["--find", tool], env, root)
            if found.returncode or not found.stdout.strip():
                reason = found.stderr.strip() or "Werkzeug nicht gefunden"
                failures.append(f"{developer or 'Mac-Standard'} · {tool} · {reason}")
                break
            paths[tool] = found.stdout.strip()
        else:
            simctl = paths["simctl"]
            listing = probe(["simctl", "list", "devices", "available", "--json"], env, root)
            if listing.returncode == 72:
                failures.append(f"{simctl} · {listing.stderr.strip() or 'Fehler 72'}")
                continue
            if listing.returncode:
                raise ValueError(f"{simctl} kann die Simulatoren nicht auflisten. "
                                 f"{listing.stderr.strip() or listing.returncode}")
            try:
                devices = json.loads(listing.stdout)["devices"]
                if not isinstance(devices, dict):
                    raise ValueError
            except (ValueError, KeyError, TypeError) as error:
                raise ValueError(f"{simctl} lieferte keine gültige Geräteliste.") from error
            try:
                pinned = pinned_environment(root, env, paths)
            except ValueError as error:
                failures.append(f"{simctl} · {error}")
                continue
            # Also pin the default selection, previously left unset for child processes.
            os.environ["DEVELOPER_DIR"] = pinned["DEVELOPER_DIR"]
            os.environ["PATH"] = pinned["PATH"]
            if failures:
                print("Die erste Xcode-Auswahl war nicht nutzbar. Alternative nur für diesen Lauf gewählt.")
            print(f"Simulatorwerkzeug für diesen Lauf · {simctl}", flush=True)
            return devices
    raise ValueError(
        "Keine vollständigen Xcode-Werkzeuge für den Simulator gefunden. "
        "Die separaten Command Line Tools reichen nicht aus. Bitte Xcode öffnen, "
        "die Ersteinrichtung abschließen und bei Bedarf unter Settings → Locations → "
        "Command Line Tools das installierte Xcode auswählen.\n" + "\n".join(failures))
