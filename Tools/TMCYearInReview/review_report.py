"""Reproducible, anonymous export. Only validated measurements and generated summaries enter the ZIP."""
from collections import defaultdict
import csv
from io import StringIO
import json
from statistics import median
from zipfile import ZIP_DEFLATED, ZipFile

from review_samples import SWITCH, TIMES, UI_TIMES, WINDOW


def series(values):
    center = median(values)
    return len(values), center, median(abs(x - center) for x in values), min(values), max(values)


def summarize(rows):
    groups = defaultdict(list)
    for row in rows:
        for key, value in row["metrics"].items():
            groups[row["count"], key].append(value)
    return groups


def statistics_csv(groups, valid):
    output = StringIO()
    writer = csv.writer(output)
    writer.writerow(["validRun", "count", "metric", "unit", "n", "median", "MAD", "min", "max"])
    for (count, key), values in sorted(groups.items()):
        unit = "ms" if key.endswith("MS") else "pt" if key in WINDOW else "count"
        writer.writerow([valid, count, key, unit, *series(values)])
    return output.getvalue()


def markdown(env, status, groups):
    verdict = "Vollständig" if status["valid"] else "UNGÜLTIG · nur Diagnose"
    if env.get("synthetic"):
        verdict = "SYNTHETISCH · nur Werkzeugtest"
    lines = ["# Rückblick PR09 · iOS-Simulator · Debug", "", f"**{verdict}**", "",
             f"{status['samples']} von {status['expected']} Sitzungen · {env['mode']} · {env['startedUTC']}",
             f"Xcode {env['xcode']} · macOS {env['macOS']} · {env.get('deviceFamily', 'Gerät offen')} · "
             f"iOS {env.get('iOS', 'offen')} · {env.get('architecture', 'Architektur offen')}",
             "PerformanceCollection v1 · 18.10.2030, 12 Uhr UTC · Gregorianisch",
             f"Swift SHA-256 `{env['swiftSHA256']}`", "",
             "Zeiten in Millisekunden. Pro Zelle Median ± MAD. MAD ist der Median der absoluten",
             "Abweichungen vom Median. Eine einzelne Beobachtung erlaubt keine Streuungsaussage.",
             "Die Zeit bis zum Club umfasst den Indexaufbau. UI-Zeiten enthalten zusätzliche",
             "Bedienung und Wartezeiten. Die Intervalle dürfen nicht addiert werden.",
             "Bei 100 Filmen fehlt das Vorjahr. Beide Jahreswechsel entfallen dort.",
             "Fehlende Werte bleiben offen. Einzelwerte stehen in samples.jsonl und",
             "alle Kennzahlen einschließlich Minima und Maxima in summary.csv.", ""]
    sizes = sorted({key[0] for key in groups})
    counters = ("indexBuilds", "clubRuns", "personalRuns", "renderRuns", "sourceCalls")
    for title, keys in (("App", TIMES[:4] + SWITCH[:2] + TIMES[4:]),
                        ("XCUITest", UI_TIMES[:3] + SWITCH[2:] + UI_TIMES[3:]),
                        ("Zähler je Sitzung", counters)):
        lines += ["## " + title, "", "| Filme | n | " + " | ".join(keys) + " |",
                  "|" + "---|" * (len(keys) + 2)]
        for size in sizes:
            cells = [str(size), str(len(groups[size, "clubMS"]))]
            for key in keys:
                if key in SWITCH and size == 100:
                    cells.append("entfällt")
                    continue
                count, center, mad, _, _ = series(groups[size, key])
                cells.append(f"{center:.5g} ± {mad:.5g}" if count > 1 and key.endswith("MS") else f"{center:.5g}")
            lines.append("| " + " | ".join(cells) + " |")
        lines.append("")
    return "\n".join(lines)


def save(folder, env, status, rows):
    groups = summarize(rows)
    files = {"SUMMARY.md": markdown(env, status, groups),
             "summary.csv": statistics_csv(groups, status["valid"]),
             "samples.jsonl": "".join(json.dumps(row, sort_keys=True, allow_nan=False) + "\n" for row in rows)}
    for key, data in (("environment", env), ("status", status)):
        files[key + ".json"] = json.dumps(data, sort_keys=True, indent=2, allow_nan=False) + "\n"
    for name, text in files.items():
        with (folder / name).open("x", encoding="utf-8", newline="") as output:
            output.write(text)
    # Never re-open files for packaging and never walk the local result tree.
    archive = folder / "PR09-Messwerte.zip"
    with ZipFile(archive, "x", ZIP_DEFLATED) as result:
        for name, text in files.items():
            result.writestr(name, text.encode("utf-8"))
    return archive
