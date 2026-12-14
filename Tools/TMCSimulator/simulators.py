"""Select a concrete CoreSimulator device and verify it against the Debug scheme."""
import subprocess

from destination_check import BASE, confirm_simulator, scheme_ids
from simulator_inventory import ios_devices, complete_inventory
from toolchain import simulator_devices


def choices(root):
    filtered = simulator_devices(root)
    devices = ios_devices(filtered) or complete_inventory(root, filtered)
    result = subprocess.run(BASE + ["-showdestinations"], cwd=root, text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if result.returncode:
        raise ValueError(f"Xcode konnte die Ziele des Schemes filmfreaks nicht laden "
                         f"(Code {result.returncode}). Bitte das Scheme in Xcode prüfen.")
    accepted, refused = scheme_ids(result.stdout)
    matched = {key: name for key, name in devices.items() if key in accepted}
    if matched:
        return matched, False
    remaining = {key: name for key, name in devices.items() if key not in refused}
    print(f"simctl · {len(devices)} iOS-Simulatoren ab iOS 26.0. "
          f"Xcode · {len(accepted)} erkannte Simulatorziele, 0 gemeinsame IDs, "
          f"{len(devices) - len(remaining)} ausdrücklich ausgeschlossen.", flush=True)
    if not remaining:
        raise ValueError("Xcode schließt alle verfügbaren Simulatoren für filmfreaks aus. "
                         "Bitte die Zielhinweise in Xcode prüfen.")
    print("Die folgenden Simulatoren stammen aus simctl. Xcode prüft das gewählte "
          "Gerät vor dem Start direkt für filmfreaks.")
    return remaining, True


def choose(root, identifier, list_only):
    devices, needs_check = choices(root)
    if list_only or identifier is None:
        for index, (key, name) in enumerate(devices.items(), 1):
            print(f"{index:2}  {name}  {key}")
        if list_only:
            return None
        index = int(input("Nummer des iOS-Simulators: "))
        if not 1 <= index <= len(devices):
            raise ValueError("Ungültige Nummer.")
        identifier = list(devices)[index - 1]
    uid = identifier.upper()
    if uid not in devices:
        raise ValueError("Nur eine Simulator-ID aus --list ist zulässig.")
    print("Ziel im Simulator:", devices[uid], flush=True)
    if needs_check:
        confirm_simulator(root, uid)
    return uid
