"""Separate raw observations from robust summaries. Never replace absent metrics with zero."""
from collections import defaultdict
import csv
import json
from statistics import median
from zipfile import ZipFile, ZIP_DEFLATED

from discovery_samples import CACHES


def save(path, data):
    with path.open("x", encoding="utf-8") as file:
        json.dump(data, file, indent=2, sort_keys=True, ensure_ascii=False, allow_nan=False)
        file.write("\n")


def series(values):
    center = median(values)
    return len(values), center, median(abs(v - center) for v in values), min(values), max(values)


def units(metric):
    if metric.endswith("MS"):
        return "ms"
    return "pt" if metric.startswith("window") else "count"


def markdown(env, status, groups):
    verdict = "Vollständig" if status["valid"] else "UNGÜLTIG · nur Diagnose"
    if env.get("synthetic"):
        verdict = "SYNTHETISCH · nur Protokolltest"
    xcode = env["xcode"].replace("\n", " · ")
    lines = ["# Entdecken · isolierter iOS-Simulator · Debug", "", f"**{verdict}**", "",
             f"{status['samples']} von {status['expected']} Proben · {env['mode']} · {env['startedUTC']}",
             f"{env.get('device', 'Modell offen')} · {env.get('os', 'OS offen')} · {xcode}",
             f"Host {env['host']} · Sammlung v{env.get('dataVersion', '?')} · "
             f"Antworten v{env.get('responseVersion', '?')}",
             f"Fenster {env.get('windowWidth', '?')} × {env.get('windowHeight', '?')} Punkte",
             f"Swift SHA-256 `{env['swiftSHA256']}`", "",
             "Pro Größe und Wiederholung gehören drei Proben zusammen. Erst leerer Appcache,",
             "dann Disk nach Neustart und danach RAM im selben Prozess. Der Cache des",
             "Betriebssystems bleibt unkontrolliert. Quellen sind lokale Testaufrufe.",
             "Profil und Rangfolge werden bei unveränderter Rückkehr nicht erneut aufgebaut.",
             "Ein Strich steht für einen nicht gemessenen Wert.", "",
             "Zeiten als Median ± MAD in Millisekunden. MAD bezeichnet den Median der",
             "absoluten Abweichungen vom Median. Intervalle können sich überschneiden.",
             "Minima und Maxima stehen in `summary.csv`, die Einzelwerte in `samples.jsonl`.", ""]
    for title, metrics in [
        ("App bis zur Anzeige", {"openMS": "Öffnen", "profileMS": "Profil", "sourceMS": "Quellen",
                                "filterMS": "Filter", "rankMS": "Rangfolge"}),
        ("UI-Test und lokale Änderungen", {"hittableMS": "XCUITest bis bedienbar",
                                           "ratingChangeMS": "Bewertung in App", "hideMS": "Ausblenden in App"}),
        ("Zähler je Öffnung und Änderung als Median",
         {"sourceCalls": "Quellen", "diskHits": "Disk", "ramHits": "RAM", "rankRuns": "Rangläufe",
          "localSourceCalls": "Änderung Quellen", "localRankRuns": "Änderung Rangläufe",
          "replenished": "Nachgerückt"})
    ]:
        lines += ["## " + title, "", "| Filme | Cache | n | " + " | ".join(metrics.values()) + " |",
                  "|" + "---|" * (len(metrics) + 3)]
        for size in sorted({key[0] for key in groups}):
            for cache in CACHES:
                count = len(groups.get((size, cache, "openMS"), []))
                if not count:
                    continue
                cells = [str(size), cache, str(count)]
                for metric in metrics:
                    values = groups.get((size, cache, metric))
                    if values:
                        _, center, mad, _, _ = series(values)
                        if metric.endswith("MS") and len(values) > 1:
                            cells.append(f"{center:.4g} ± {mad:.4g}")
                        else:
                            cells.append(f"{center:.4g}")
                    else:
                        cells.append("–")
                lines.append("| " + " | ".join(cells) + " |")
        lines.append("")
    lines += ["Die erste Zeit misst bis zur gültigen Veröffentlichung im App-Prozess.",
              "XCUITest beobachtet separat vom Tippen bis zur bedienbaren ersten Karte.",
              "Die lokalen Änderungen folgen der RAM-Probe. Ein Einzellauf beschreibt",
              "keine Streuung. Die Werte messen weder Netzwerklatenz noch Empfehlungsqualität."]
    return "\n".join(lines) + "\n"


def report(folder, env, status, samples):
    if samples:
        info = samples[0]
        env.update({k: info[k] for k in ("device", "os", "schemaVersion", "dataVersion", "responseVersion")})
        env.update({k: info["metrics"][k] for k in ("windowWidth", "windowHeight")})
    save(folder / "environment.json", env)
    save(folder / "status.json", status)
    groups = defaultdict(list)
    with (folder / "samples.jsonl").open("x", encoding="utf-8") as file:
        for sample in sorted(samples, key=lambda x: (x["count"], x["iteration"], CACHES.index(x["cache"]))):
            file.write(json.dumps(sample, sort_keys=True, allow_nan=False) + "\n")
            for metric, value in sample["metrics"].items():
                groups[sample["count"], sample["cache"], metric].append(value)
    with (folder / "summary.csv").open("x", encoding="utf-8", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(["validRun", "count", "cache", "metric", "unit", "n", "median", "MAD", "min", "max"])
        for key, values in sorted(groups.items()):
            writer.writerow([status["valid"], *key, units(key[-1]), *series(values)])
    with (folder / "SUMMARY.md").open("x", encoding="utf-8") as file:
        file.write(markdown(env, status, groups))
    files = ["SUMMARY.md", "summary.csv", "samples.jsonl", "environment.json", "status.json"]
    if (folder / "observation.json").is_file():
        files.append("observation.json")
    with ZipFile(folder / "PR11-Messwerte.zip", "x", ZIP_DEFLATED) as archive:
        for name in files:
            if (folder / name).is_symlink():
                raise ValueError("Verlinkte Ausgabedatei.")
            archive.write(folder / name, name)
