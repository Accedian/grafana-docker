# Core-v1 export pack prototype

From the repository root, render the local preview into a new directory.

```bash
python3 -B render_metrics_export_pack.py --preview /tmp/core-v1-preview
python3 -B -m unittest discover -s tests -p 'test_metrics_export_pack.py' -v
```

The preview contains six classic Grafana dashboard JSON files, a Prometheus
rule file, and `pack.json` with the Crosswork Assurance release and input
digests. Use Grafana's interactive dashboard import to map the `DS_PROMETHEUS`
input to the intended Prometheus-compatible datasource. The rule file is
JSON serialized into YAML-compatible form. The proposed rule uses namespace
`pca` and a five-minute hold. Verify both settings on the receiver before
enabling it.

## CI integration boundary

Pass `--evidence PATH` in place of `--preview` once a reviewed parser in the
same CI job has analyzed the exact source dashboard bytes. The report is a
JSON object keyed by the dashboard paths in `profiles/core-v1.json`. Each
record has `sha256` for those raw bytes, `metrics` containing resolved metric
names, and `parse_errors` as an empty array for successful analysis. The
comparison checks source digests, dashboard coverage and reported parser
errors. It reports the names in the evidence that are missing from the profile.
Run a trusted parser in the same CI job to establish that the reported set
covers every query.

The analyzer must cover panel and variable queries, including nested panel
targets and finite `__name__` regex alternatives. The application-speed
dashboard already uses the latter. Upstream Mimirtool can omit alternations
from its extraction, so its report requires a validated parser mapping before
it can satisfy this gate. [Mimirtool dashboard analysis source](https://github.com/grafana/mimir/blob/main/pkg/mimirtool/analyze/grafana.go)

The prototype still needs a pinned analyzer supported by verified package
provenance, `promtool check rules`, and Grafana 11.1+/12.1.0 import with
receiver data before CI publication.
