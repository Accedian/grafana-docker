import json
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DASHBOARD_PATH = ROOT / "dashboards" / "SLA Report Generator.json"


def walk(panels):
    for panel in panels:
        yield panel
        yield from walk(panel.get("panels", []))


class SLAReportGeneratorDashboardTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.dashboard = json.loads(DASHBOARD_PATH.read_text())
        cls.panels = list(walk(cls.dashboard["panels"]))

    def test_dashboard_identity_is_stable_and_production_safe(self):
        self.assertEqual(self.dashboard["uid"], "sla-report-generator")
        self.assertEqual(self.dashboard["title"], "SLA Report Generator")
        self.assertNotIn("local-demo", self.dashboard.get("tags", []))

    def test_query_panels_use_the_provisioned_datasource_uid(self):
        query_panels = [panel for panel in self.panels if panel.get("targets")]
        self.assertTrue(query_panels)
        for panel in query_panels:
            with self.subTest(panel=panel["title"]):
                self.assertEqual(panel["datasource"]["uid"], "prometheus")

    def test_weld_upload_panels_count_successful_artifacts(self):
        expected_artifacts = {
            "PDF reports uploaded": "pdf",
            "Rebate reports uploaded": "rebate_json",
        }
        panels_by_title = {panel["title"]: panel for panel in self.panels}

        for title, artifact in expected_artifacts.items():
            with self.subTest(panel=title):
                expression = panels_by_title[title]["targets"][0]["expr"]
                self.assertIn("report_upload_total", expression)
                self.assertIn('destination="weld"', expression)
                self.assertIn(f'artifact="{artifact}"', expression)
                self.assertIn('outcome="success"', expression)

    def test_counter_panels_count_series_created_during_the_range(self):
        counter_panels = [
            panel
            for panel in self.panels
            if any("increase(" in target.get("expr", "") for target in panel.get("targets", []))
        ]
        self.assertGreaterEqual(len(counter_panels), 12)
        for panel in counter_panels:
            for target in panel["targets"]:
                with self.subTest(panel=panel["title"], ref=target["refId"]):
                    expression = target["expr"]
                    self.assertIn("offset $__range", expression)
                    self.assertIn("max_over_time(", expression)
                    self.assertIn(" unless ", expression)

    def test_count_panels_show_whole_numbers(self):
        for title in ("Reports success", "Reports failed", "Reports by status", "PDF reports uploaded"):
            with self.subTest(panel=title):
                panel = next(panel for panel in self.panels if panel["title"] == title)
                self.assertTrue(panel["targets"][0]["expr"].startswith("round("))

    def test_memory_panel_uses_exported_metrics(self):
        panel = next(panel for panel in self.panels if panel["title"] == "Report and worker memory")
        expressions = [target["expr"] for target in panel["targets"]]
        self.assertFalse(any("task_memory_bytes" in expression for expression in expressions))
        self.assertIn("report_peak_memory_bytes_sum", expressions[0])
        self.assertNotIn(" by (", expressions[0])
        self.assertIn("worker_memory_bytes", expressions[1])
        self.assertNotIn("customer_name", expressions[1])

    def test_active_report_panels_explain_sampling(self):
        for title in ("Reports active", "Active reports over time"):
            with self.subTest(panel=title):
                panel = next(panel for panel in self.panels if panel["title"] == title)
                self.assertIn("scrape interval", panel["description"])

    def test_dashboard_uid_does_not_collide(self):
        matching_paths = []
        for path in (ROOT / "dashboards").rglob("*.json"):
            dashboard = json.loads(path.read_text())
            if dashboard.get("uid") == self.dashboard["uid"]:
                matching_paths.append(path)
        self.assertEqual(matching_paths, [DASHBOARD_PATH])


if __name__ == "__main__":
    unittest.main()
