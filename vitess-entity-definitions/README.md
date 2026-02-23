# New Relic Entity Definitions for Vitess

This package provides contribution-ready [New Relic entity definitions](https://github.com/newrelic/entity-definitions) for **Vitess** — the CNCF Graduated MySQL sharding and scaling system used in production at YouTube, Slack, GitHub, and PlanetScale.

## What Is Vitess?

[Vitess](https://vitess.io) is a database clustering system for horizontal scaling of MySQL. It provides:
- **MySQL compatibility** — clients connect using the standard MySQL protocol via VTGate
- **Transparent sharding** — data is automatically routed to the correct MySQL shard
- **High availability** — automated failover via VTOrc, replication monitoring
- **Cloud-native** — Kubernetes-native (via the Vitess Operator), used at massive scale

## Entity Hierarchy

This package defines four entity types forming the Vitess observability hierarchy:

```
ext-vitess_cluster      ← Top-level cluster (aggregates VTGate metrics)
└── ext-vitess_keyspace ← Logical database (aggregates VTTablet metrics by keyspace)
    └── ext-vitess_tablet   ← Individual tablet (vttablet process per MySQL instance)
ext-vitess_vtgate       ← Individual VTGate query routing proxy instance
```

### Entity Types

| Entity Type | Domain | Identifier | Source Metrics |
|-------------|--------|------------|----------------|
| `ext-vitess_cluster` | EXT | `cluster` label | `vtgate_*` |
| `ext-vitess_keyspace` | EXT | `keyspace` label | `vttablet_*` |
| `ext-vitess_tablet` | EXT | `instance` label | `vttablet_*` |
| `ext-vitess_vtgate` | EXT | `instance` label | `vtgate_*` |

## File Structure

```
entity-types/
  ext-vitess_cluster/
    definition.yml       ← Synthesis rules: how telemetry maps to entities
    golden_metrics.yml   ← 6 key metrics shown on the entity detail page
    summary_metrics.yml  ← 3 at-a-glance metrics for the entity list view
    golden_tags.yml      ← Tags promoted as first-class entity attributes
    README.md            ← Instrumentation guide
  ext-vitess_keyspace/
    definition.yml
    golden_metrics.yml
    summary_metrics.yml
    golden_tags.yml
    README.md
  ext-vitess_tablet/
    definition.yml
    golden_metrics.yml
    summary_metrics.yml
    golden_tags.yml
    README.md
  ext-vitess_vtgate/
    definition.yml
    golden_metrics.yml
    summary_metrics.yml
    README.md
```

## How Vitess Exposes Metrics

Vitess uses Go's [expvar](https://golang.org/pkg/expvar/) package internally, and exposes a Prometheus-compatible `/metrics` endpoint via the `prometheusbackend` package. Each component (vtgate, vttablet) uses its own Prometheus namespace:

- **VTGate**: namespace `vtgate` → metrics like `vtgate_query_counts`, `vtgate_api_latency_bucket`
- **VTTablet**: namespace `vttablet` → metrics like `vttablet_query_counts`, `vttablet_replication_lag_seconds`

Go stats variable names (PascalCase) are normalized to snake_case and prefixed with the namespace. For example:
- `Queries` (stat name) + `vttablet` (namespace) → `vttablet_queries_*`
- `QueryTimings` + `vttablet` → `vttablet_query_timings_bucket`, `_sum`, `_count`

## Synthesis Strategy

All entity types use the `EXT` domain with `METRIC_DATA` source (Prometheus/OTel path). Two ingestion paths are supported:

1. **Prometheus remote-write** (recommended) — Configure your Prometheus instance to scrape Vitess components and remote-write to New Relic's Prometheus-compatible endpoint.
2. **nri-prometheus** — Use the New Relic Infrastructure Prometheus integration to scrape Vitess metrics directly.

### Required Prometheus Labels

The synthesis rules rely on these labels being present on scraped metrics:

| Label | Required By | Description |
|-------|-------------|-------------|
| `cluster` | cluster, vtgate | Name of the Vitess cluster |
| `keyspace` | keyspace, tablet | Logical database name (native vttablet label) |
| `shard` | tablet | Shard range (native vttablet label) |
| `tablet_type` | tablet | `PRIMARY`, `REPLICA`, or `RDONLY` (native label) |
| `instance` | tablet, vtgate | Prometheus `host:port` label (auto-assigned) |
| `job` | all | Prometheus job name (auto-assigned from scrape config) |

> **Note:** `keyspace`, `shard`, and `tablet_type` are automatically added by vttablet to its own metrics. The `cluster` label must be added via your Prometheus scrape configuration `relabel_configs`.

## Quick Start

### 1. Scrape Vitess with Prometheus

```yaml
# prometheus.yml
scrape_configs:
  - job_name: vtgate
    static_configs:
      - targets: ['vtgate-1:15001', 'vtgate-2:15001']
    relabel_configs:
      - target_label: cluster
        replacement: 'my-cluster'

  - job_name: vttablet
    static_configs:
      - targets: ['tablet-100:15100', 'tablet-101:15100', 'tablet-200:15100']
    relabel_configs:
      - target_label: cluster
        replacement: 'my-cluster'

remote_write:
  - url: https://metric-api.newrelic.com/prometheus/v1/write?prometheus_server=my-prometheus
    bearer_token: <YOUR_NEW_RELIC_LICENSE_KEY>
```

### 2. Entities Appear Automatically

Once metrics flow into New Relic with the required labels, entities will be synthesized automatically:
- Navigate to **New Relic One > All Entities > Vitess Cluster**
- Or search for `type:VITESS_TABLET` to find individual tablets

## Contribution Notes

### Before Submitting to the New Relic Entity Definitions Repository

1. **Verify metric names** against a live Vitess instance (`curl http://vttablet:15100/metrics | grep vttablet_`). Some metric names (especially VTGate ones) should be confirmed against your specific Vitess version — the Prometheus backend normalizes Go stats names to snake_case, and naming can vary between Vitess versions.

2. **Test synthesis rules** using the [entity-definitions validator](https://github.com/newrelic/entity-definitions#testing):
   ```bash
   ./validator/validator
   ```

3. **Update `definition.yml` ownership** — Replace `teamName: "no owner"` with the appropriate team.

4. **Consider composite identifiers** for multi-cluster deployments. If multiple clusters share keyspace names, update the keyspace synthesis identifier from `keyspace` to a composite `cluster:keyspace` value using a `targetName` or custom label.

5. **NRQL query syntax** — The `histogram_percentile()` function and `rate()` require appropriate data types. Verify these work with your Prometheus data in NRDB before submitting.

6. **Dashboard JSON** — Each entity type can include a `dashboard.json` (not included in this initial package). Consider contributing one after verifying the golden metrics work in practice.

### Metric Name Caveats

The following metric names from the task specification should be verified against a running Vitess instance, as the Vitess Prometheus backend naming can vary:

- `vtgate_queries_processed_total` — may be `vtgate_query_counts` or similar (Vitess uses Counters not `_total` suffix by default)
- `vtgate_api_latency_bucket` — confirm the exact histogram name for VTGate API latency
- `vttablet_tablet_state` — confirm this gauge exists and its value semantics (1=serving/0=not-serving)
- `vttablet_transaction_duration_seconds_bucket` — confirm the exact timing histogram name

The safest approach is to `curl` a live vttablet and vtgate `/metrics` endpoint and search for the relevant metric families.

## Related Resources

- [Vitess Documentation](https://vitess.io/docs/)
- [Vitess Prometheus Metrics](https://vitess.io/docs/reference/features/monitoring/)
- [Vitess GitHub](https://github.com/vitessio/vitess)
- [New Relic Entity Definitions](https://github.com/newrelic/entity-definitions)
- [New Relic Prometheus Remote Write](https://docs.newrelic.com/docs/infrastructure/prometheus-integrations/install-configure-remote-write/set-your-prometheus-remote-write-integration/)
