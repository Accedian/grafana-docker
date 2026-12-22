"""Render the core-v1 Grafana import pack and check bound parser evidence."""

import argparse
import hashlib
import json
import os
import stat
import sys
import tempfile
from pathlib import Path

from render_metrics_profile import (
    MANIFEST,
    MAX_MANIFEST_BYTES,
    METRIC_NAME,
    render_profile,
    unique_json_object,
)


ROOT = Path(__file__).resolve().parent
MAX_JSON_BYTES = 1024 * 1024
INPUT_NAME = "DS_PROMETHEUS"
PROMETHEUS_REFS = {
    "Prometheus", "prometheus", "$datasource", "${datasource}",
    "$DS_PROMETHEUS", "${DS_PROMETHEUS}",
}
PROMETHEUS_INPUT = {"type": "prometheus", "uid": "${DS_PROMETHEUS}"}
BUILT_IN = (
    {"type": "grafana", "uid": "-- Grafana --"},
    {"type": "datasource", "uid": "grafana"},
)
RULE_METRICS = {"kube_deployment_status_replicas_available", "kube_deployment_spec_replicas"}


def read_json(path, limit=MAX_JSON_BYTES):
    with os.fdopen(os.open(path, os.O_RDONLY | os.O_NONBLOCK), "rb") as stream:
        info = os.fstat(stream.fileno())
        if not stat.S_ISREG(info.st_mode) or not 0 < info.st_size <= limit:
            raise ValueError("Expected a bounded, regular JSON file")
        content = stream.read(limit + 1)
    if len(content) > limit:
        raise ValueError("JSON file exceeds the export-pack size limit")
    return json.loads(content, object_pairs_hook=unique_json_object), hashlib.sha256(content).hexdigest()


def normalize_datasources(value):
    if isinstance(value, list):
        return [normalize_datasources(item) for item in value]
    if not isinstance(value, dict):
        return value

    result = {}
    for key, field in value.items():
        if key != "datasource":
            result[key] = normalize_datasources(field)
        elif ((isinstance(field, str) and field in PROMETHEUS_REFS)
              or (isinstance(field, dict) and field.get("type") == "prometheus")):
            result[key] = PROMETHEUS_INPUT.copy()
        elif field in BUILT_IN:
            result[key] = field.copy()
        else:
            raise ValueError("Unsupported datasource in curated dashboard")
    return result


def normalize_dashboard(dashboard, profile):
    if not isinstance(dashboard, dict) or not isinstance(dashboard.get("panels"), list):
        raise ValueError("Invalid classic Grafana dashboard")
    for item in dashboard.get("__inputs", []):
        if not isinstance(item, dict) or item.get("name") != INPUT_NAME or item.get("pluginId") != "prometheus":
            raise ValueError("Unexpected Grafana dashboard input")
    result = normalize_datasources(dashboard)
    result["id"] = None
    result["__inputs"] = [{
        "name": INPUT_NAME,
        "label": "Prometheus",
        "description": "Datasource receiving the Crosswork Assurance core-v1 export",
        "type": "datasource",
        "pluginId": "prometheus",
        "pluginName": "Prometheus",
    }]
    tags = result.get("tags", [])
    if not isinstance(tags, list) or not all(isinstance(tag, str) for tag in tags):
        raise ValueError("Invalid Grafana dashboard tags")
    result["tags"] = list(dict.fromkeys([*tags, profile["profile"], f"pca_release:{profile['pca_release']}"]))
    return result


def check_evidence(evidence, digests, allowlist):
    if not isinstance(evidence, dict) or evidence.keys() != digests.keys():
        raise ValueError("Parser evidence must cover exactly the curated dashboards")
    missing = []
    for path, digest in digests.items():
        result = evidence[path]
        if not isinstance(result, dict) or result.keys() != {"sha256", "metrics", "parse_errors"}:
            raise ValueError(f"Malformed parser evidence for {path}")
        if result["sha256"] != digest:
            raise ValueError(f"Stale parser evidence for {path}")
        if result["parse_errors"] != []:
            raise ValueError(f"Incomplete PromQL parsing for {path}")
        metrics = result["metrics"]
        if not isinstance(metrics, list) or not 1 <= len(metrics) <= 4096 or any(
            not isinstance(metric, str) or not METRIC_NAME.fullmatch(metric) for metric in metrics
        ):
            raise ValueError(f"Invalid PromQL metric list for {path}")
        missing.extend(f"{path}: {metric}" for metric in sorted(set(metrics) - allowlist)[:25])
    if missing:
        raise ValueError("Metrics absent from core-v1:\n" + "\n".join(missing))


def alert_rules(profile):
    missing = RULE_METRICS - set(profile["metric_names"])
    if missing:
        raise ValueError("Alert dependencies absent from core-v1: " + ", ".join(sorted(missing)))
    return {"groups": [{"name": "pca-core-v1", "rules": [{
        "alert": "PCAKubernetesDeploymentUnavailable",
        "expr": '(kube_deployment_status_replicas_available{namespace="pca"} == 0) '
                'and (kube_deployment_spec_replicas{namespace="pca"} > 0)',
        "for": "5m",
        "annotations": {
            "description": "A Crosswork Assurance Deployment in namespace pca has no available replicas "
                           "despite requesting replicas for at least five minutes.",
            "runbook_url": "https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#deployment-status",
            "pca_release": profile["pca_release"],
            "profile": profile["profile"],
        },
    }]}]}


def make_pack(evidence_path=None):
    raw_profile, _ = read_json(MANIFEST, MAX_MANIFEST_BYTES)
    profile = render_profile(raw_profile)
    dashboards = {}
    digests = {}
    for relative in profile["dashboard_source"]["paths"]:
        path = (ROOT / relative).resolve(strict=True)
        if not path.is_relative_to(ROOT):
            raise ValueError("Curated dashboard path leaves the repository")
        dashboard, digests[relative] = read_json(path)
        dashboards[Path(relative).name] = normalize_dashboard(dashboard, profile)

    status = "preview"
    if evidence_path is not None:
        evidence, _ = read_json(evidence_path)
        check_evidence(evidence, digests, set(profile["metric_names"]))
        status = "evidence-checked"

    return {
        **dashboards,
        "core-v1-rules.yaml": alert_rules(profile),
        "pack.json": {
            "profile": profile["profile"],
            "pca_release": profile["pca_release"],
            "validation": status,
            "dashboard_sources": digests,
            "dashboard_files": sorted(dashboards),
            "alert_rules_file": "core-v1-rules.yaml",
        },
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="new output directory")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--preview", action="store_true", help="render explicitly unchecked artifacts")
    mode.add_argument("--evidence", type=Path, help="check parser evidence before rendering")
    args = parser.parse_args()
    try:
        if args.output.exists() or args.output.is_symlink():
            raise ValueError("Output directory already exists")
        files = make_pack(args.evidence)
        with tempfile.TemporaryDirectory(dir=args.output.parent) as temporary:
            staged = Path(temporary) / "pack"
            staged.mkdir()
            for filename, document in files.items():
                (staged / filename).write_text(json.dumps(document, indent=2, allow_nan=False) + "\n", encoding="utf-8")
            staged.rename(args.output)
    except (OSError, TypeError, ValueError, RecursionError) as error:
        print(f"Could not render metrics export pack: {error}", file=sys.stderr)
        raise SystemExit(1) from None


if __name__ == "__main__":
    main()
