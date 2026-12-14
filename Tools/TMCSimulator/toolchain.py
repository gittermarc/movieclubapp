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
        for tool in ("simctl", "xcodebuild", "xcresulttool"):
            found = probe(["--find", tool], env, root)
            if found.returncode or not found.stdout.strip():
                reason = found.stderr.strip() or "Werkzeug nicht gefunden"
                failures.append(f"{developer or 'Mac-Standard'} · {tool} · {reason}")
                break
            if tool == "simctl":
                simctl = found.stdout.strip()
        else:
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
            if developer is None:
                os.environ.pop("DEVELOPER_DIR", None)
            else:
                os.environ["DEVELOPER_DIR"] = developer
            if failures:
                print("Die erste Xcode-Auswahl war nicht nutzbar. Alternative nur für diesen Lauf gewählt.")
            print(f"Simulatorwerkzeug für diesen Lauf · {simctl}", flush=True)
            return devices
    raise ValueError(
        "Keine vollständigen Xcode-Werkzeuge für den Simulator gefunden. "
        "Die separaten Command Line Tools reichen nicht aus. Bitte Xcode öffnen, "
        "die Ersteinrichtung abschließen und bei Bedarf unter Settings → Locations → "
        "Command Line Tools das installierte Xcode auswählen.\n" + "\n".join(failures))
