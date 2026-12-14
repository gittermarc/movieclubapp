"""Extract limited stack data from new filmfreaks simulator reports only."""
import json
from pathlib import Path
import re
import stat


APP = "de.marcfechner.filmfreaks"
MAX_BYTES = 24 * 1024 * 1024


def read_payload(path, started, ended):
    info = path.lstat()
    if (not stat.S_ISREG(info.st_mode) or info.st_size > MAX_BYTES
            or not started <= info.st_mtime_ns <= ended):
        return None
    content = path.read_text(encoding="utf-8").strip()
    first, end = json.JSONDecoder().raw_decode(content)
    remaining = content[end:].strip()
    return json.loads(remaining) if remaining else first


def frames(items, images):
    stack = []
    for index, item in enumerate(items):
        image = item.get("imageIndex", -1)
        name = images[image].get("name", "") if 0 <= image < len(images) else ""
        if index >= 24 and not name.startswith("filmfreaks"):
            continue
        symbol = str(item.get("symbol", ""))
        stack.append(dict(index=index, image=Path(name).name, imageOffset=item.get("imageOffset"),
                          symbol=symbol[:480] if "/" not in symbol else ""))
        if len(stack) == 36:
            break
    return stack


def extract(report, identifier):
    if (not isinstance(report, dict) or report.get("procName") != "filmfreaks"
            or report.get("bundleInfo", {}).get("CFBundleIdentifier") != APP):
        return None
    path = report.get("procPath", "")
    device = re.search(r"/CoreSimulator/Devices/([^/]+)/", path, re.I)
    if device:
        if device[1].upper() != identifier.upper():
            return None
    elif report.get("coalitionName", "").lower() != "com.apple.coresimulator.simdevice." + identifier.lower():
        return None
    threads = report.get("threads", [])
    fault = report.get("faultingThread", -1)
    thread = threads[fault] if 0 <= fault < len(threads) else next(
        (item for item in threads if item.get("triggered")), {})
    images = report.get("usedImages", [])
    exception, termination = report.get("exception", {}), report.get("termination", {})
    return dict(exception=exception.get("type"), signal=exception.get("signal"),
                namespace=termination.get("namespace"), code=termination.get("code"),
                frameCount=len(thread.get("frames", [])), stack=frames(thread.get("frames", []), images),
                lastException=frames(report.get("lastExceptionBacktrace", []), images))


def collect(directory, identifier, started, ended):
    reports = []
    if directory.is_symlink() or not directory.is_dir():
        return reports
    for path in sorted(directory.glob("filmfreaks*.ips"), reverse=True):
        if not re.fullmatch(r"filmfreaks[-_]20[0-9]{2}[-_0-9. ]*\.ips", path.name):
            continue
        try:
            data = extract(read_payload(path, started, ended), identifier)
            if data:
                reports.append(data)
                if len(reports) == 14:
                    break
        except (OSError, ValueError, TypeError, AttributeError, KeyError, IndexError, RecursionError):
            continue
    return reports
