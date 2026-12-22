import copy
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

import render_metrics_export_pack as export


def query_and_datasource_fields(model):
    if isinstance(model, dict):
        for key, value in model.items():
            if key in {"expr", "query", "datasource"}:
                yield key, value
            yield from query_and_datasource_fields(value)
    elif isinstance(model, list):
        for item in model:
            yield from query_and_datasource_fields(item)


class MetricsExportPackTest(unittest.TestCase):
    def test_preview_emits_six_imports_with_unchanged_queries(self):
        pack = export.make_pack()
        index = pack["pack.json"]
        self.assertEqual(index["pca_release"], "26.12")
        self.assertEqual(index["profile"], "core-v1")
        self.assertEqual(index["validation"], "preview")
        self.assertEqual(len(index["dashboard_files"]), 6)
        for source in index["dashboard_sources"]:
            with self.subTest(source=source):
                source_file = export.ROOT / source
                original = json.loads(source_file.read_bytes())
                dashboard = pack[source_file.name]
                inputs = dashboard["__inputs"]
                self.assertEqual(len(inputs), 1)
                self.assertEqual(inputs[0]["name"], "DS_PROMETHEUS")
                self.assertEqual(inputs[0]["pluginId"], "prometheus")
                self.assertEqual(dashboard["annotations"], original["annotations"])
                self.assertEqual(dashboard["uid"], original["uid"])
                self.assertIn("pca_release:26.12", dashboard["tags"])
                before = [field for field in query_and_datasource_fields(original) if field[0] != "datasource"]
                after = [field for field in query_and_datasource_fields(dashboard) if field[0] != "datasource"]
                self.assertEqual(before, after)
                for key, value in query_and_datasource_fields(dashboard):
                    if key == "datasource":
                        self.assertIn(value, (*export.BUILT_IN, export.PROMETHEUS_INPUT))

    def test_known_datasource_aliases_only_change_datasource_fields(self):
        expr = 'metric{label="Prometheus"}'
        for alias in ("Prometheus", "prometheus", "$datasource", "${DS_PROMETHEUS}",
                      {"type": "prometheus", "uid": "old-instance"}):
            with self.subTest(alias=alias):
                result = export.normalize_datasources({"targets": [{"expr": expr, "datasource": alias}]})
                self.assertEqual(result["targets"], [{"expr": expr, "datasource": export.PROMETHEUS_INPUT}])
        with self.assertRaisesRegex(ValueError, "Unsupported datasource"):
            export.normalize_datasources({"datasource": "unrecognized-datasource"})

    def test_bound_evidence_rejects_stale_partial_or_failed_parser_reports(self):
        digests = {"dashboard-a.json": "a" * 64, "dashboard-b.json": "b" * 64}
        baseline = {path: {"sha256": digest, "metrics": ["up"], "parse_errors": []}
                    for path, digest in digests.items()}
        export.check_evidence(baseline, digests, {"up"})
        for key, value, message in (
            ("sha256", "d" * 64, "Stale parser evidence"),
            ("parse_errors", ["internal parser detail"], "Incomplete PromQL parsing"),
            ("metrics", [], "Invalid PromQL metric list"),
        ):
            with self.subTest(key=key):
                evidence = copy.deepcopy(baseline)
                evidence["dashboard-b.json"][key] = value
                with self.assertRaisesRegex(ValueError, message) as error:
                    export.check_evidence(evidence, digests, {"up"})
                self.assertNotIn("internal parser detail", str(error.exception))
        with self.assertRaisesRegex(ValueError, "exactly the curated dashboards"):
            export.check_evidence({"dashboard-a.json": baseline["dashboard-a.json"]}, digests, {"up"})

    def test_bound_evidence_names_missing_metric(self):
        report = {"dashboard-a.json": {"sha256": "a" * 64, "metrics": ["up", "missing_metric"], "parse_errors": []}}
        with self.assertRaisesRegex(ValueError, "dashboard-a.json: missing_metric"):
            export.check_evidence(report, {"dashboard-a.json": "a" * 64}, {"up"})

    @unittest.skipUnless(hasattr(os, "mkfifo"), "named pipes require a POSIX host")
    def test_evidence_input_rejects_a_named_pipe_without_waiting(self):
        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / "evidence"
            os.mkfifo(path)
            result = subprocess.run(
                [sys.executable, "-B", str(export.ROOT / "render_metrics_export_pack.py"),
                 str(Path(temporary) / "pack"), "--evidence", str(path)],
                capture_output=True, text=True, timeout=5,
            )
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("bounded, regular JSON file", result.stderr)

    def test_alert_uses_profile_metrics_and_has_documentation(self):
        profile = json.loads(export.MANIFEST.read_bytes())
        rule, = export.alert_rules(profile)["groups"][0]["rules"]
        self.assertTrue(rule["annotations"]["description"])
        self.assertTrue(rule["annotations"]["runbook_url"].startswith("https://kubernetes.io/"))
        self.assertEqual(rule["annotations"]["pca_release"], profile["pca_release"])
        for metric in export.RULE_METRICS:
            self.assertIn(metric, rule["expr"])
            self.assertIn(metric, profile["metric_names"])

    def test_cli_rejects_missing_evidence_without_leaving_output(self):
        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary)
            report = path / "report.json"
            report.write_text("{}", encoding="utf-8")
            output = path / "pack"
            command = [sys.executable, str(export.ROOT / "render_metrics_export_pack.py"), str(output)]
            rejected = subprocess.run([*command, "--evidence", str(report)], capture_output=True, text=True, timeout=15)
            self.assertNotEqual(rejected.returncode, 0)
            self.assertIn("exactly the curated dashboards", rejected.stderr)
            self.assertFalse(output.exists())

            subprocess.run([*command, "--preview"], check=True, timeout=15)
            contents = sorted(p.name for p in output.iterdir())
            self.assertEqual(len(contents), 8)
            self.assertEqual(json.loads((output / "pack.json").read_bytes())["validation"], "preview")
