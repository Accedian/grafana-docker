# Grafana Docker image

See [browser acceptance](tests/BROWSER_ACCEPTANCE.md) for the opt-in real
Zitadel/CAS login checks. These complement the local `make test` regressions.

Install local test dependencies before running `make test`:

```sh
python3 -m venv .acceptance/test-venv
.acceptance/test-venv/bin/pip install -r tests/requirements-test.txt
PATH="$PWD/.acceptance/test-venv/bin:$PATH" make test
```

[![CircleCI](https://circleci.com/gh/Accedian/grafana-docker.svg?style=svg)](https://circleci.com/gh/Accedian/grafana-docker)
 
This project builds a Docker image with the latest master build of Grafana.
## Important Notes
If you've modified any of the dashboards that come with packged in this repository, 
make sure to save them as copies of the originals. If you don't do this, you will
lose your changes when you redeploy.

## Running your Grafana container

Start your container binding the external port `3000`.

```
docker run -d --name=grafana -p 3000:3000 grafana/grafana
```

Try it out, default admin user is admin/admin.

In case port 3000 is closed for external clients or there is no access
to the browser - you may test it by issuing:
  curl -i localhost:3000/login
Make sure that you are getting "...200 OK" in response.
After that continue testing by modifying your client request to grafana.

### How production connects to Prometheus

Dashboards refer to the Prometheus datasource by its stable UID, `prometheus`.
They do not contain the Prometheus server URL. Grafana obtains that URL from a
provisioned datasource file when the container starts.

For a Docker Swarm deployment, the image includes
`provisioning/datasources/prometheus-datasource.yaml`. The Dockerfile copies the
`provisioning` directory into the image, and `run.sh` installs it into Grafana's
runtime provisioning directory. Its Prometheus URL is:

```text
http://prometheus:9090/prometheus
```

The `prometheus` hostname is resolved through the deployment's Docker network.
The `/prometheus` path is the route exposed by the production Prometheus
service.

For a Kubernetes deployment, the Helm chart mounts the
`prometheus-datasource` ConfigMap over the image's datasource file. That
ConfigMap points to the in-cluster Prometheus service:

```text
http://kube-prometheus-stack-prometheus.monitoring.svc.cluster.local:9090
```

For a self-contained local demonstration of the SLA Report Generator dashboard,
see [`examples/sla-report-generator`](examples/sla-report-generator/README.md).

### Platform Metrics Export core-v1 profile

The [core-v1 manifest](profiles/core-v1.json) lists the 171 Prometheus metric
names used by the six Kubernetes customer dashboards, including five recording
rule outputs. It records the source dashboard revision and the Crosswork
Assurance release.

```bash
python3 render_metrics_profile.py
```

The renderer prints the release-tagged KPI reference as JSON. Use its
`writeRelabelConfigs` array under the intended Prometheus Operator
`spec.remoteWrite[]` entry.

The December 21, 2026 census of a three-node Embedded Cluster recorded 3,345
active metric names and scrape intervals of 15s and 30s. Profile-specific series
count and sample rate are `null` pending live measurement.

Run the profile tests from the repository root.

```bash
python3 -B -m unittest discover -s tests -p test_metrics_profile.py
```

## Configuring your Grafana container

All options defined in conf/grafana.ini can be overriden using environment
variables by using the syntax `GF_<SectionName>_<KeyName>`.
For example:

```
docker run \
  -d \
  -p 3000:3000 \
  --name=grafana \
  -e "GF_SERVER_ROOT_URL=http://grafana.server.name" \
  -e "GF_SECURITY_ADMIN_PASSWORD=secret" \
  grafana/grafana
```

You can use your own grafana.ini file by using environment variable `GF_PATHS_CONFIG`.

More information in the grafana configuration documentation: http://docs.grafana.org/installation/configuration/

### Generic OAuth client discovery

Standalone Generic OAuth configurations remain owned by Grafana. When no
managed `GRAFANA_OAUTH_CLIENT_ID_DISCOVERY_*` or logout settings are supplied,
startup leaves the configured client ID and sign-out redirect URL unchanged.
Supplying a managed setting opts into the root discovery/logout flow; partial
or invalid managed configurations still fail closed.

The chart can enable Generic OAuth with Authorization Code and PKCE. Supply a
public client ID directly with `grafana.auth.genericOAuth.clientId`, or resolve
it at startup from the root tenant's existing onboarding response.

Skylight-AAA prepares `pca-grafana-pkce` in the root Analytics project through
an explicit Replicated upgrade operation. AAA startup does not provision it.
Prepare the client with OAuth disabled, then activate OAuth only after the
verified client is published in the root tenant metadata.

With an empty `clientIdDiscovery.url`, the chart derives
`https://<root-host>/api/v1/onboarding/tenant-info`. The optional discovery
`host` defaults to Grafana's canonical deployment host; `application`
defaults to `pca-grafana-pkce`. The lookup requires a Zitadel-enabled root
tenant and exactly one named `zitadelConfig.clients` entry with nonempty
`appId` and `clientId`. It never chooses a child tenant's client.

Discovery URLs must use HTTPS in both direct and internal-nginx modes, with
certificate verification enabled. Plaintext URLs are rejected before any
request; curl is restricted to HTTPS and redirects are not followed.

The bounded startup wait retries HTTP failures and invalid, missing, duplicate,
or not-ready JSON responses. Each response is limited while reading to 64 KiB,
including chunked responses; oversized data is rejected. Only the public client
ID is used, not a credential. There is no separate client-ID API or dedicated
discovery port. Discovery through the ordinary HTTPS proxy avoids granting
Grafana broad access to AAA's trusted REST API. Certificate verification stays
enabled. Configure the normal CA trust if the deployment uses a private CA.

For Kubernetes deployments without public loopback routing, set
`clientIdDiscovery.internalNginx: true`. Discovery keeps the canonical HTTPS
URL, TLS SNI, certificate-name checks and root tenant headers, but connects to
the same-namespace `nginx-service` on `global.clusterIPPort` (default 443)
with DNS. Without DNS, discovery uses `https://<external-ip>:2443` and the
root listener through `global.clusterIPPortAdmin` (default 2443). The Host
and forwarded tenant header remain the logical deployment hostname, while
the URL and certificate identity remain the external IP. Port 443 selects
the child tenant and cannot serve root discovery merely by changing headers.
Grafana browser callbacks stay on the external IP's port 443, with Zitadel
authorization and logout on port 3443.
Set `clientIdDiscovery.tlsCASecretName` to the serving Nginx Secret when an
additional CA is needed; only its `ca.crt` is mounted read-only. An empty optional
bundle retains default system trust; unreadable or malformed nonempty bundles
fail closed. Redirects are rejected. This transport applies only to client
discovery, not browser URLs.
OAuth-disabled and lite deployments do not mount the discovery CA or perform
this lookup.

For the remaining server-side OAuth requests, deployment tooling can set
`grafana.auth.genericOAuth.internalProvider.enabled: true`. Token exchange
and UserInfo then use the namespace's HTTPS `grafana-oidc-provider` Service,
not the public issuer address. These managed URLs override `tokenUrl` and
`apiUrl`; browser authorization, logout and callback URLs remain unchanged.
Grafana verifies the Service certificate using only `ca.crt` from
`internalProvider.tlsCASecretName`. TLS verification is never disabled.

The image includes `/grafana-oidc-provider`, a small, separately launched TLS
proxy for deployment tooling; normal Grafana startup does not launch it.
The deployer supplies its internal Service certificate, optional upstream CA,
canonical `ZITADEL_AUTHORITY` and internal `ZITADEL_ADDRESS`. An empty CA uses
system roots for publicly trusted certificates; a nonempty malformed CA fails
closed, and a private issuer requires an explicit trust bundle. It forwards only
token POST and UserInfo GET requests, verifies the upstream certificate
against the canonical DNS or IP identity, and retains that issuer authority.
It rejects redirects and unrelated routes, strips cookies and caller-supplied
instance headers, and never automatically repeats a code exchange. Its Go
build uses the validated FIPS module, with TLS and route-isolation tests.
Standalone Helm users must provide this Service before enabling the option.

Swarm retains its CAS-protected route during ordinary installation, upgrades
and restarts. Its selected OIDC transition mechanism is an operator-executed
MOP in the matching aod-deployer checkout (`swarm/grafana-oidc/README.md`),
paired with AAA's preparation MOP. This transition remains manual and
unqualified until both Swarm layouts, address modes and exact versions pass
live sign-off. No Grafana or AAA startup hook invokes preparation. The manual
artifacts use a verified static public client ID and require site-qualified
HTTPS token/UserInfo transport; Kubernetes Service names are not portable
Swarm endpoints. See `tests/BROWSER_ACCEPTANCE.md` for the browser fixtures.

OAuth disabled means no discovery request and no change to the existing
Docker Swarm CAS authentication path.

Umbrella charts that omit Zitadel in a lite deployment can set
`grafana.auth.genericOAuth.fullDeploymentOnly: true`. When
`global.skylight_full_version` is false, the chart disables Generic OAuth and
its client-ID lookup, leaving Grafana's local login available. This opt-in
does not change standalone chart behavior.

When endpoint overrides are empty, the chart derives the Grafana public host
and Zitadel OAuth endpoints from the global deployment, DNS, external IP, and
authentication-port values. Explicit HTTPS endpoint values take precedence for
deployments with nonstandard routing.

Set `grafana.publicOrigin` for a nonstandard Grafana hostname or HTTPS port,
for example `https://grafana.example.test:8443`. It controls the browser root
URL and default logout return URI without changing the deployment root host
used to discover AAA's client. Origins must have no path, credentials, query
or fragment and ports must be in the range 1–65535. Configure external routing
and TLS separately. An umbrella chart can instead supply these browser-only
settings through `grafana.publicOriginConfigMap`; discovery remains unchanged.
Explicit origins are always validated. Deployment-derived placeholders may
render while OAuth is disabled or gated out in lite installations, or when a
parent-origin ConfigMap supplies the browser settings. Without an external
override, direct OAuth activation validates the derived HTTPS browser origin.
The installer must validate the actual origin supplied through the ConfigMap.
This rendering exemption does not make unresolved discovery or issuer settings
usable at runtime; those settings still need valid deployment values.

Grafana 12.1 does not support Generic OAuth ID-token signature validation. To
avoid consuming unverified ID-token claims, the chart configures the supported
`id_token_attribute_name` setting with a field that Zitadel does not return.
Grafana therefore resolves the user's identity through Zitadel's authenticated
UserInfo endpoint using the access token obtained by the authorization-code
exchange. Helm rendering requires the authorization, token, and UserInfo
endpoints to use HTTPS.

No OAuth client secret is used or accepted by this flow. Keep Basic auth
enabled for internal bootstrap and emergency administration. With OAuth
auto-login enabled, append `?disableAutoLogin=true` to `/grafana/login` to
reach the local login form.

### Optional deployment-administrator role mapping

Managed PCA OAuth requires a user owned by the root organization with an
exact `skylight-admin` grant for that organization in the root Analytics
project. Grafana checks authenticated Zitadel UserInfo on every managed
OAuth sign-in, regardless of the role mapping setting. A missing or
mismatched claim denies login.
The managed flow discovers the organization and project IDs from HTTPS
root tenant-info. The manual Swarm renderer supplies the verified IDs
alongside the static client ID.

Set `grafana.auth.genericOAuth.deploymentAdminRole.enabled: true` to assign
organization Admin on sign-in. With mapping disabled, eligible users keep
their local Grafana organization roles and new users default to Viewer.
The exporter keeps its separate service account role. Server-wide
GrafanaAdmin assignment stays disabled.

Removing the `skylight-admin` grant denies the next OAuth sign-in. Terminate
existing Grafana sessions separately when immediate revocation is required.
Review existing Admin memberships before switching to local role management.
See `tests/BROWSER_ACCEPTANCE.md` for the live role and revocation matrix.

The chart derives Zitadel's HTTPS end-session endpoint and the exact registered
post-logout return URI from the same deployment values. Exact
`endSessionUrl` and `postLogoutRedirectUrl` overrides remain available for
nonstandard routing. At startup, Grafana combines those URLs with the validated
public client ID so signing out terminates the Zitadel browser session before
automatic login can run again.

Generic OAuth does not use Grafana Auth Proxy. The reverse proxy routes the
browser to Grafana, but Zitadel and Grafana establish the user identity through
the OAuth authorization-code exchange. When Generic OAuth is enabled, the chart
explicitly disables Auth Proxy rather than trusting an identity header.

When Generic OAuth is active, the chart also disables anonymous access,
regardless of `grafana.auth.anonymous.enabled`, so dashboards cannot bypass
login. When OAuth is inactive, including gated lite deployments, the configured
anonymous setting is preserved.

### Optional ingress NetworkPolicy

Set `grafana.networkPolicy.enabled: true` and configure
`grafana.networkPolicy.trustedIngress` with the Kubernetes peers that need
access to Grafana. The chart rejects an enabled policy with no peers. The
policy permits ingress from those peers to Grafana's HTTP port; it does not
authorize identity headers or replace Grafana authentication.

The chart also rejects empty or malformed peer objects. CIDR syntax and
`ipBlock.except` subnet validation belong to the Kubernetes API, not Helm.
The chart passes configured ranges and exceptions through unchanged; invalid
CIDRs or exceptions fail API validation during installation or upgrade rather
than `helm template`.

## Grafana container with persistent storage (recommended)

```
# create /var/lib/grafana as persistent volume storage
docker run -d -v /var/lib/grafana --name grafana-storage busybox:latest

# start grafana
docker run \
  -d \
  -p 3000:3000 \
  --name=grafana \
  --volumes-from grafana-storage \
  grafana/grafana
```

## Installing plugins for Grafana 3

Pass the plugins you want installed to docker with the `GF_INSTALL_PLUGINS` environment variable as a comma seperated list. This will pass each plugin name to `grafana-cli plugins install ${plugin}`.

```
docker run \
  -d \
  -p 3000:3000 \
  --name=grafana \
  -e "GF_INSTALL_PLUGINS=grafana-clock-panel,grafana-simple-json-datasource" \
  grafana/grafana
```

## Running specific version of Grafana

```
# specify right tag, e.g. 2.6.0 - see Docker Hub for available tags
docker run \
  -d \
  -p 3000:3000 \
  --name grafana \
  grafana/grafana:2.6.0
```

## Configuring AWS credentials for CloudWatch support

```
docker run \
  -d \
  -p 3000:3000 \
  --name=grafana \
  -e "GF_AWS_PROFILES=default" \
  -e "GF_AWS_default_ACCESS_KEY_ID=YOUR_ACCESS_KEY" \
  -e "GF_AWS_default_SECRET_ACCESS_KEY=YOUR_SECRET_KEY" \
  -e "GF_AWS_default_REGION=us-east-1" \
  grafana/grafana
```

You may also specify multiple profiles to `GF_AWS_PROFILES` (e.g.
`GF_AWS_PROFILES=default another`).

Supported variables:

- `GF_AWS_${profile}_ACCESS_KEY_ID`: AWS access key ID (required).
- `GF_AWS_${profile}_SECRET_ACCESS_KEY`: AWS secret access  key (required).
- `GF_AWS_${profile}_REGION`: AWS region (optional).

## Metrics Simulator

A local development environment that reads dashboard JSON files, extracts every
Prometheus metric name, and serves simulated values so you can preview dashboards
without a real deployment.

### Quick start

```bash
make sim-up
```

Opens three services:

| Service    | URL                          | Notes                    |
|------------|------------------------------|--------------------------|
| Grafana    | http://localhost:3000         | admin / admin            |
| Prometheus | http://localhost:9090         | scrapes simulator at 5s  |
| Simulator  | http://localhost:9999/metrics | raw exposition format    |

Grafana is built from the repo's own Dockerfile, so **all dashboards** from
every folder (General, Customer k8s, Customer swarm, kubernetes) are
auto-provisioned — exactly as in production. Requires GCR auth (`gcloud auth login`).

### Other commands

```bash
make sim-down      # stop and remove containers + volumes
make sim-restart   # restart the simulator (pick up profile changes)
make sim-logs      # tail logs from all three services
make sim-extract   # print every metric name extracted from all dashboards
```

### How it works

1. `tools/metrics-simulator/extract_metrics.py` parses every `expr` field in
   dashboard JSON files and extracts Prometheus metric names using PromQL
   lexical rules.
2. `tools/metrics-simulator/simulator.py` serves a `/metrics` HTTP endpoint in
   Prometheus exposition format. Metrics with a simulation profile get
   realistic values (sinusoidal topology sizes, random jitter on processing
   times, counter increments); the rest get a random fallback.
3. `docker-compose.yml` wires Prometheus (scraping the simulator) and Grafana
   (provisioned with the swarm dashboards and pointing at that Prometheus).

### Web UI & scenarios

The simulator includes a web UI at http://localhost:9999/ for switching between
named failure/stress scenarios and overriding individual metric values in
real-time. Scenarios are defined in `tools/metrics-simulator/scenarios.yaml`.

Pre-built scenarios for the Path Analytics pipeline:

| Scenario | What it simulates |
|---|---|
| `healthy` | All systems nominal |
| `pa-disconnected` | PA source unreachable |
| `auth-failing` | CAS/auth token rejected |
| `cert-expiring` | PA CA cert < 7 days |
| `cert-expired` | PA CA cert expired, TLS failing |
| `pathmonitor-failing` | REST registration failing |
| `data-dropping` | Whitelist mismatch, events dropped |
| `downstream-stalled` | Fedex/Kafka pipeline stalled |
| `sky-topo-at-capacity` | Node count at maximum |
| `agent-overloaded` | High processing times |

### Adding profiles & scenarios for other dashboards

Scenarios and profiles can be generated for any dashboard — see the
`.devin/skills/metrics-simulator/SKILL.md` skill for step-by-step instructions
that AI agents can follow, or use this quick workflow:

1. Extract metrics: `python3 tools/metrics-simulator/extract_metrics.py "dashboards/<folder>/<dashboard>.json" --print`
2. Add entries to `PROFILES` in `simulator.py` (value lambdas + label sets)
3. Add failure scenarios to `scenarios.yaml`
4. `make sim-restart` to pick up changes

Metrics without a profile still appear with random values.

### Customising

To simulate a specific dashboard only:

```bash
cd tools/metrics-simulator
python3 simulator.py --dashboards ../../dashboards/Customer\ \(swarm\)/pca-pa-ingestion-pipeline.json
```

To generate a metric catalog JSON for inspection:

```bash
python3 tools/metrics-simulator/extract_metrics.py \
  "dashboards/Customer (swarm)/pca-pa-ingestion-pipeline.json" \
  -o catalog.json
```

## Changelog

### v4.2.0
* Plugins are now installed into ${GF_PATHS_PLUGINS}
* Building the container now requires a full url to the deb package instead of just version
* Fixes bug caused by installing multiple plugins

### v4.0.0-beta2
* Plugins dir (`/var/lib/grafana/plugins`) is no longer a separate volume

### v3.1.1
* Make it possible to install specific plugin version https://github.com/grafana/grafana-docker/issues/59#issuecomment-260584026

# Ordered OAuth activation

An installer can set `grafana.auth.genericOAuth.activationConfigMap` to the
name of a verified activation profile managed by deployment tooling. With OAuth
requested, Grafana starts in protected local-login mode until verified values
are published to that ConfigMap. The main Skylight chart creates it empty and
publishes those values later in the same release, after verifying the root
client. Its environment entries override the baseline configuration. Reloader
must restart Grafana when the profile changes.
Keep anonymous access disabled in the baseline as well as in the active profile.
An existing profile survives an unsuccessful preparation or verification step.
Disabled OAuth and analytics-lite do not consume an activation profile.
The staged baseline can render unresolved deployment placeholders; explicitly
supplied origins remain validated. The installer must validate the browser
origin before publishing the activation profile.

The staged Helm test inspects the actual ConfigMap and StatefulSet through
Helm's JSON conversion and Python's standard library, with site packages
disabled. Regular chart tests do not require PyYAML.
