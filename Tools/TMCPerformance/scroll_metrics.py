"""Extract native measurements without exporting device IDs or mixing different runs."""
import json
import math
import re


def unbox(value):
    while isinstance(value, dict) and ("_value" in value or "_values" in value):
        value = value.get("_value", value.get("_values"))
    return value


def field(node, keys):
    if isinstance(node, dict):
        for key in keys:
            if key in node:
                return unbox(node[key])
    return None


def read_unit(node):
    unit = field(node, ("unitOfMeasurement", "unit", "unitName", "measurementUnit", "units"))
    if isinstance(unit, dict):
        unit = field(unit, ("symbol", "displayName", "name", "identifier"))
    return unit if isinstance(unit, str) and re.fullmatch(r"[\w %./-]{1,40}", unit) else None


def series(node):
    spec = field(node, ("metric", "metricInfo", "metricDefinition"))
    labels = ("displayName", "metricName", "identifier", "name")
    name = field(node, labels) or field(spec, labels)
    if not isinstance(name, str) or not re.fullmatch(r"[\w .(),+-]{1,160}", name):
        return None
    raw = field(node, ("measurements", "values", "measurementValues", "samples"))
    unit = read_unit(node) or read_unit(spec)
    if isinstance(raw, dict):
        unit = read_unit(raw) or unit
        raw = field(raw, ("values", "measurements", "samples"))
    if not isinstance(raw, list) or not raw:
        return None
    values = []
    for entry in raw:
        value = unbox(entry)
        if isinstance(value, dict):
            entry_unit = read_unit(value)
            if unit and entry_unit and entry_unit != unit:
                return None
            unit = unit or entry_unit
            value = field(value, ("value", "measurement", "doubleValue"))
        if isinstance(value, str):
            try:
                value = float(value)
            except ValueError:
                return None
        if type(value) not in (float, int) or not math.isfinite(value):
            return None
        values.append(value)
    if unit:
        return dict(name=name, unit=unit, measurements=values)
    return None


def walk(node):
    if isinstance(node, dict):
        test = field(node, ("testIdentifier", "testIdentifierURL"))
        if isinstance(test, str) and "testCollectionPerformance" in test:
            return
        metric = series(node)
        if metric:
            yield metric
            return
        node = list(node.values())
    if isinstance(node, list):
        for item in node:
            yield from walk(item)


def scroll_metrics(path):
    try:
        return list(walk(json.loads(path.read_bytes())))
    except (ValueError, OSError, OverflowError):
        return []
