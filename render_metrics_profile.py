"""Render the core-v1 KPI reference and Prometheus Operator keep rule."""

import argparse
import json
from pathlib import Path
import re
import sys


MANIFEST = Path(__file__).resolve().parent / "profiles" / "core-v1.json"
MAX_MANIFEST_BYTES = 64 * 1024
METRIC_NAME = re.compile(r"[A-Za-z_:][A-Za-z0-9_:]{0,255}")
DASHBOARD_PATH = re.compile(r"dashboards/Customer \(k8s\)/pca-[a-z-]{1,64}\.json")


def unique_json_object(pairs):
    value = dict(pairs)
    if len(value) != len(pairs):
        raise ValueError("Duplicate core-v1 manifest field")
    return value


def validate_reference(profile: dict) -> None:
    source = profile["dashboard_source"]
    if not isinstance(source, dict) or source.keys() != {"commit", "paths"}:
        raise ValueError("Invalid dashboard source fields")
    revision = source["commit"]
    if not isinstance(revision, str) or not re.fullmatch(r"[0-9a-f]{40}", revision):
        raise ValueError("Expected a full dashboard source revision")
    paths = source["paths"]
    if not isinstance(paths, list) or len(paths) != 6:
        raise ValueError("Expected six Kubernetes dashboard paths")
    if any(not isinstance(path, str) or not DASHBOARD_PATH.fullmatch(path) for path in paths):
        raise ValueError("Invalid Kubernetes dashboard path")
    if len(set(paths)) != len(paths):
        raise ValueError("Duplicate Kubernetes dashboard path")

    sizing = profile["sizing"]
    if not isinstance(sizing, dict) or sizing.keys() != {
        "reference_active_metric_names", "cluster_scrape_intervals_seconds",
        "profile_series_count", "profile_samples_per_second",
    }:
        raise ValueError("Invalid profile sizing fields")
    reference_count = sizing["reference_active_metric_names"]
    if type(reference_count) is not int or reference_count < len(profile["metric_names"]):
        raise ValueError("Invalid reference metric count")
    intervals = sizing["cluster_scrape_intervals_seconds"]
    if not isinstance(intervals, list) or not intervals:
        raise ValueError("Expected at least one scrape interval")
    if any(type(seconds) is not int or seconds <= 0 for seconds in intervals):
        raise ValueError("Invalid scrape interval in seconds")
    series_count = sizing["profile_series_count"]
    if series_count is not None and (type(series_count) is not int or series_count < 0):
        raise ValueError("Invalid profile series count")
    sample_rate = sizing["profile_samples_per_second"]
    if sample_rate is not None and (type(sample_rate) not in (int, float) or not 0 <= sample_rate < float("inf")):
        raise ValueError("Invalid profile sample rate")


def render_profile(profile: dict) -> dict:
    if not isinstance(profile, dict) or profile.keys() != {
        "profile", "pca_release", "dashboard_source", "sizing", "recording_rule_outputs", "metric_names",
    }:
        raise ValueError("Invalid core-v1 manifest fields")
    if profile["profile"] != "core-v1":
        raise ValueError("Expected the core-v1 profile")
    release = profile["pca_release"]
    if not isinstance(release, str) or not re.fullmatch(r"[0-9]{2}\.[0-9]{1,2}(?:\.[0-9]{1,4})?", release):
        raise ValueError("Invalid Crosswork Assurance release tag")

    names = profile["metric_names"]
    if not isinstance(names, list) or len(names) != 171:
        raise ValueError("core-v1 requires 171 metric names")
    if any(not isinstance(name, str) or not METRIC_NAME.fullmatch(name) for name in names):
        raise ValueError("Invalid Prometheus metric name")
    if names != sorted(set(names)):
        raise ValueError("Metric names must be unique and sorted")

    rules = profile["recording_rule_outputs"]
    if not isinstance(rules, list) or len(rules) != 5 or rules != [name for name in names if ":" in name]:
        raise ValueError("Expected the five recording-rule outputs within the metric list")

    validate_reference(profile)

    # The identifier check permits only literal alternatives in Prometheus's RE2 regex.
    keep = {
        "sourceLabels": ["__name__"],
        "regex": "^(" + "|".join(names) + ")$",
        "action": "keep",
    }
    return {**profile, "writeRelabelConfigs": [keep]}


def main() -> None:
    argparse.ArgumentParser(description=__doc__).parse_args()
    try:
        with MANIFEST.open("rb") as manifest:
            data = manifest.read(MAX_MANIFEST_BYTES + 1)
        if len(data) > MAX_MANIFEST_BYTES:
            raise ValueError("core-v1 manifest exceeds its size limit")
        profile = json.loads(data, object_pairs_hook=unique_json_object)
        output = json.dumps(render_profile(profile), indent=2, allow_nan=False)
    except (OSError, ValueError, RecursionError) as error:
        print(f"Could not render core-v1: {error}", file=sys.stderr)
        raise SystemExit(1) from None
    print(output)


if __name__ == "__main__":
    main()
