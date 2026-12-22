import hashlib
import json
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from render_metrics_profile import MAX_MANIFEST_BYTES, render_profile


ROOT = Path(__file__).resolve().parents[1]
MANIFEST = Path("profiles/core-v1.json")
RENDERER = "render_metrics_profile.py"
DASHBOARDS = [
    "pca-application-speed.json",
    "pca-ingestion-pipeline.json",
    "pca-resource-health.json",
    "pca-sensor-connectivity.json",
    "pca-service-health.json",
    "pca-sla-reports.json",
]
RECORDING_RULES = [
    "cluster:namespace:pod_cpu:active:kube_pod_container_resource_limits",
    "cluster:namespace:pod_cpu:active:kube_pod_container_resource_requests",
    "cluster:namespace:pod_memory:active:kube_pod_container_resource_limits",
    "cluster:namespace:pod_memory:active:kube_pod_container_resource_requests",
    "node_namespace_pod_container:container_cpu_usage_seconds_total:sum_irate",
]
# Sorted metric names independently extracted from the pinned dashboard revision.
METRIC_LIST_SHA256 = "4f8d24dd93b4b574a5e615b41a1f3a54b000df3e608780b60255d7b387df832f"


def run_renderer(root):
    return subprocess.run(
        [sys.executable, "-B", str(root / RENDERER)],
        capture_output=True,
        text=True,
        timeout=10,
    )


def run_with_manifest(contents):
    with tempfile.TemporaryDirectory() as temporary:
        root = Path(temporary)
        shutil.copyfile(ROOT / RENDERER, root / RENDERER)
        (root / MANIFEST).parent.mkdir()
        (root / MANIFEST).write_bytes(contents)
        return run_renderer(root)


class MetricsProfileTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.profile = json.loads((ROOT / MANIFEST).read_text(encoding="utf-8"))

    def with_metric(self, name):
        names = self.profile["metric_names"].copy()
        for position, metric in enumerate(names):
            if metric not in RECORDING_RULES:
                names[position] = name
                break
        return {**self.profile, "metric_names": sorted(names)}

    def test_profile_records_curated_dashboard_source_and_sizing(self):
        self.assertEqual(self.profile["profile"], "core-v1")
        self.assertEqual(self.profile["pca_release"], "26.12")
        source = self.profile["dashboard_source"]
        self.assertEqual(source["commit"], "8705831ec200722684abee8e5b52019afa649301")
        self.assertEqual(
            source["paths"],
            [f"dashboards/Customer (k8s)/{name}" for name in DASHBOARDS],
        )
        for path in source["paths"]:
            self.assertTrue((ROOT / path).is_file(), path)
        self.assertEqual(
            self.profile["sizing"],
            {
                "reference_active_metric_names": 3345,
                "cluster_scrape_intervals_seconds": [15, 30],
                "profile_series_count": None,
                "profile_samples_per_second": None,
            },
        )

    def test_cli_renders_the_exact_171_names_including_recording_rules(self):
        completed = run_renderer(ROOT)
        self.assertEqual(completed.returncode, 0, completed.stderr)
        document = json.loads(completed.stdout)
        rules = document.pop("writeRelabelConfigs")
        self.assertEqual(document, self.profile)
        names = document["metric_names"]
        self.assertEqual(len(names), 171)
        self.assertEqual(names, sorted(set(names)))
        self.assertEqual(hashlib.sha256("\n".join(names).encode("ascii")).hexdigest(), METRIC_LIST_SHA256)
        self.assertEqual(document["recording_rule_outputs"], RECORDING_RULES)
        self.assertTrue(set(RECORDING_RULES).issubset(names))

        self.assertEqual(len(rules), 1)
        relabel = rules[0]
        self.assertEqual(relabel["sourceLabels"], ["__name__"])
        self.assertEqual(relabel["action"], "keep")
        regex = relabel["regex"]
        alternation = re.fullmatch(r"\^\((?:\?:)?([A-Za-z0-9_:|]+)\)\$", regex)
        self.assertIsNotNone(alternation, regex)
        self.assertEqual(alternation.group(1).split("|"), names)
        compiled = re.compile(regex)
        for name in names:
            self.assertIsNotNone(compiled.fullmatch(name), name)
        negative_names = ("", "unlisted_core_v1_metric", f"unlisted_{names[0]}", f"{names[0]}_unlisted")
        for name in negative_names:
            self.assertIsNone(compiled.fullmatch(name), name)

    def test_renderer_rejects_values_that_cannot_be_literal_metric_names(self):
        for name in ("metric|other_metric", "metric\n", "metric.*", "métric", "x" * 257):
            with self.subTest(name=name):
                with self.assertRaises(ValueError):
                    render_profile(self.with_metric(name))

    def test_renderer_rejects_duplicate_or_incomplete_metric_sets(self):
        names = self.profile["metric_names"]
        for invalid_names in ([], names[:-1], [names[0], *names[:-1]], [*names, "zzz_extra"]):
            with self.subTest(count=len(invalid_names)):
                profile = {**self.profile, "metric_names": invalid_names}
                with self.assertRaises(ValueError):
                    render_profile(profile)

    def test_renderer_rejects_recording_rule_outside_metric_set(self):
        profile = {
            **self.profile,
            "recording_rule_outputs": [*RECORDING_RULES[:-1], "zzz:unlisted:sum"],
        }
        with self.assertRaises(ValueError):
            render_profile(profile)

    def test_renderer_rejects_unexpected_manifest_fields(self):
        with self.assertRaises(ValueError):
            render_profile({**self.profile, "unexpected": "ignored_field_sentinel"})

    def test_renderer_rejects_invalid_reference_metadata(self):
        source = self.profile["dashboard_source"]
        sizing = self.profile["sizing"]
        for key, value in (
            ("dashboard_source", {**source, "commit": "unversioned"}),
            ("dashboard_source", {**source, "paths": source["paths"][:-1]}),
            ("dashboard_source", {**source, "password": "sentinel"}),
            ("sizing", {**sizing, "reference_active_metric_names": -1}),
            ("sizing", {**sizing, "cluster_scrape_intervals_seconds": ["15s"]}),
            ("sizing", {**sizing, "profile_series_count": -1}),
            ("sizing", {**sizing, "profile_samples_per_second": float("inf")}),
        ):
            with self.subTest(key=key, value=value):
                with self.assertRaises(ValueError):
                    render_profile({**self.profile, key: value})

    def test_cli_rejects_invalid_manifest_without_rendering_partial_configuration(self):
        payload = "invalid_metric|unexpected_metric"
        completed = run_with_manifest(json.dumps(self.with_metric(payload)).encode("utf-8"))
        self.assertNotEqual(completed.returncode, 0)
        self.assertEqual(completed.stdout, "")
        self.assertTrue(completed.stderr.strip())
        self.assertNotIn(payload, completed.stderr)

    def test_cli_rejects_ambiguous_or_malformed_reference(self):
        valid = (ROOT / MANIFEST).read_bytes()
        duplicate = b'{"sizing": null,' + valid[1:]
        invalid = json.dumps({**self.profile, "dashboard_source": None}).encode("utf-8")
        for manifest, error in ((duplicate, "Duplicate"), (invalid, "dashboard source")):
            with self.subTest(error=error):
                completed = run_with_manifest(manifest)
                self.assertNotEqual(completed.returncode, 0)
                self.assertEqual(completed.stdout, "")
                self.assertIn(error, completed.stderr)

    def test_cli_enforces_manifest_byte_limit(self):
        manifest = (ROOT / MANIFEST).read_bytes()
        at_limit = manifest.ljust(MAX_MANIFEST_BYTES, b" ")
        accepted = run_with_manifest(at_limit)
        self.assertEqual(accepted.returncode, 0, accepted.stderr)

        rejected = run_with_manifest(at_limit + b" ")
        self.assertNotEqual(rejected.returncode, 0)
        self.assertEqual(rejected.stdout, "")
        self.assertIn("size limit", rejected.stderr)
