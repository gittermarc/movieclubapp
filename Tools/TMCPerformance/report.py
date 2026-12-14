"""Summaries remain separate by data volume, launch cache condition and optional path."""
from collections import defaultdict
import csv
import json
from scroll_metrics import scroll_metrics
from statistics import median
from zipfile import ZipFile, ZIP_DEFLATED


def write_json(path, value):
    path.write_text(json.dumps(value, indent=2, sort_keys=True, ensure_ascii=False,
                               allow_nan=False) + "\n", encoding="utf-8")


def summary(values):
    center = median(values)
    return (len(values), center, median(abs(x - center) for x in values), min(values), max(values))


def report(folder, env, status, samples):
    files = ("XCMetrics.json", "XCScroll.json", "XCScrollTarget.json")
    name, native = max(((name, scroll_metrics(folder / name)) for name in files), key=lambda pair: len(pair[1]))
    status["nativeSource"] = name if native else None
    for metric in native:
        metric.update(dict(zip(("n", "median", "MAD", "min", "max"), summary(metric["measurements"]))))
    status["nativeSeries"] = len(native)
    if samples:
        env.update({key: samples[0][key] for key in ("device", "os", "dataVersion")})
    write_json(folder / "status.json", status)
    write_json(folder / "environment.json", env)
    write_json(folder / "scroll.json", native)
    groups = defaultdict(list)
    with (folder / "samples.jsonl").open("x", encoding="utf-8") as file:
        for sample in sorted(samples, key=lambda x: (x["count"], x["cache"], x["optional"], x["iteration"])):
            file.write(json.dumps(sample, sort_keys=True, allow_nan=False) + "\n")
            for name, value in sample["metrics"].items():
                groups[(sample["count"], sample["cache"], sample["optional"], name)].append(value)
    with (folder / "summary.csv").open("x", encoding="utf-8", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(["validRun", "count", "cache", "optional", "metric", "unit", "n", "median", "MAD", "min", "max"])
        for key, values in sorted(groups.items()):
            suffixes = {"MS": "ms", "Bytes": "B", "Points": "pt"}
            unit = next((unit for suffix, unit in suffixes.items() if key[-1].endswith(suffix)), "count")
            writer.writerow([status["valid"], *key, unit, *summary(values)])
    lines = markdown(env, status, groups, native)
    (folder / "SUMMARY.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    with ZipFile(folder / "PR5-Messwerte.zip", "x", ZIP_DEFLATED) as output:
        for name in ("SUMMARY.md", "summary.csv", "samples.jsonl", "environment.json", "status.json", "scroll.json"):
            output.write(folder / name, name)


def markdown(env, status, groups, native):
    validity = "Vollständig" if status["valid"] else "UNGÜLTIG · Diagnose, keine Vergleichsbasis"
    xcode = env["xcode"].replace("\n", " · ")
    lines = ["# filmfreaks · isolierte Shell · Debug", "", f"**{validity}**",
             f"{status['samples']} von {status['expected']} Stichproben · {env['mode']} · {env['startedUTC']}",
             f"{env['platform']} · {env.get('device', 'unbekannt')} · {env.get('os', 'unbekannt')} · {xcode}",
             f"Datenversion {env.get('dataVersion', 'unbekannt')} · Host {env['host']}", "",
             "Alle Zeitangaben als Median ± MAD in Millisekunden. MAD ist der Median der absoluten",
             "Abweichungen vom Median. Die Messintervalle können sich überschneiden.",
             "Die vollständigen Zahlen und Stichprobenumfänge stehen in summary.csv.", ""]
    for title, metrics in [
        ("Lokaler Start", ["persistence", "store", "movieStore", "release", "clubSnapshot", "launchToHittable"]),
        ("Statistik und Scrollstrecke", ["statsLocal", "statsOptional", "optionalWait", "statsOptionalActive", "scroll"]),
        ("Optionale Besetzung im Backlog", ["castWait", "castActive", "flush"]),
        ("Cacheproben", ["image", "warmImage", "metadata", "repeatedDiskMetadata"]),
    ]:
        lines += ["## " + title, "", "| Filme | Cache | Optional | n | " + " | ".join(metrics) + " |",
                  "|" + "---|" * (len(metrics) + 4)]
        for key in sorted({k[:3] for k in groups}):
            cells = []
            for name in metrics:
                n, center, mad, _, _ = summary(groups[key + (name + "MS",)])
                cells.append(f"{center:.2f} ± {mad:.2f}")
            lines.append("| " + " | ".join(map(str, [*key, n, *cells])) + " |")
        lines.append("")
    memory = sorted(k for k in groups if k[-1].endswith("Bytes"))
    if memory:
        lines += ["## Speicher im App-Prozess", "",
                  "| Filme | Cache | Optional | Messpunkt | n | Median ± MAD in MiB |",
                  "|---|---|---|---|---|---|"]
        for key in memory:
            n, center, mad, _, _ = summary(groups[key])
            cells = [*key, n, f"{center / 1048576:.2f} ± {mad / 1048576:.2f}"]
            lines.append("| " + " | ".join(map(str, cells)) + " |")
        lines.append("")
    lines += ["empty und disk bezeichnen den Appcache beim Neustart. warmImage prüft anschließend",
              "vorbereitete Bilddaten im RAM. Metadaten liest auch der zweite Durchgang vom Datenträger.",
              "Quellenaufrufe zählen lokale Testoperationen. Der Dateicache des Betriebssystems bleibt erhalten.",
              "", "## Native Scrollmessung", ""]
    if native:
        for metric in native:
            n, center, mad, _, _ = summary(metric["measurements"])
            lines.append(f"- {metric['name']} · {center:.4g} ± {mad:.4g} {metric['unit']} · n = {n}")
    else:
        lines.append("Keine automatisch lesbare native Zahlenreihe. Measurement.xcresult in Xcode prüfen.")
    return lines
