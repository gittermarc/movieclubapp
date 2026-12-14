import unittest
from support import RUNNER
from scroll_metrics import series, scroll_metrics, walk


class ScrollMetrics(unittest.TestCase):
    def test_structured_units_and_wrapped_values(self):
        row = dict(displayName={"_value": "Clock"}, unit={"symbol": "s"},
                   measurements={"_values": [{"_value": "0.12"}, {"measurement": 0.19}]})
        self.assertEqual(series(row), dict(name="Clock", unit="s", measurements=[0.12, 0.19]))
        alternate = dict(name="Peak Memory", values=[{"unit": "MB", "value": 112}])
        self.assertEqual(series(alternate)["measurements"], [112])

    def test_ignore_unavailable_conflicting_or_unrelated_metrics(self):
        self.assertEqual(scroll_metrics(RUNNER / "missing.json"), [])
        self.assertIsNone(series(dict(name="Memory", measurements=[34])))
        self.assertIsNone(series(dict(name="Clock", unit="s", values=[{"value": 1, "unit": "ms"}])))
        self.assertIsNone(series(dict(name="Clock", unit="s", values=["nan"])))
        self.assertEqual(list(walk(dict(testIdentifier="ShellPerformanceUITests/testCollectionPerformance()",
                                        metrics=[dict(name="Clock", unit="s", values=[1])]))), [])
