# ext-vitess_cluster

## Overview

The **Vitess Cluster** entity represents a top-level Vitess deployment, identified by the `cluster` label common across all VTGate instances in the cluster. This entity aggregates cluster-wide health signals from the VTGate query routing layer.

Vitess (https://vitess.io) is a CNCF Graduated project providing horizontal scaling and sharding for MySQL, used in production at YouTube, Slack, GitHub, and PlanetScale.

## Architecture Context

```
Client → VTGate (query routing) → VTTablet (MySQL wrapper) → MySQL
```

The Cluster entity rolls up signals from all VTGate instances. For per-keyspace or per-tablet signals, see:
- `ext-vitess_keyspace` — logical database (keyspace) entity
- `ext-vitess_tablet` — individual vttablet instance entity
- `ext-vitess_vtgate` — individual VTGate instance entity

## Required Telemetry

Vitess exposes Prometheus metrics at `http://<host>:<port>/metrics` on each component.

### VTGate Prometheus Metrics

| Metric | Description |
|--------|-------------|
| `vtgate_query_counts` | Total queries executed (counter, labels: Query, Plan, Tablet) |
| `vtgate_query_error_counts` | Total query errors (counter, label: error_code) |
| `vtgate_api_latency_bucket` | Query latency histogram (seconds) |
| `vtgate_transactions_processed` | Transactions processed (counter, labels: Shard, Type) |
| `vtgate_topology_watcher_errors` | Topology watcher error count |
| `process_resident_memory_bytes` | VTGate process memory |
| `process_cpu_seconds_total` | VTGate CPU usage |

## Instrumentation Setup

### Option 1: Prometheus Remote Write (Recommended)

Configure Prometheus to scrape all VTGate instances and remote-write to New Relic:

```yaml
# prometheus.yml
scrape_configs:
  - job_name: vtgate
    static_configs:
      - targets: ['vtgate-1:15001', 'vtgate-2:15001']
    relabel_configs:
      - target_label: cluster
        replacement: 'my-vitess-cluster'

remote_write:
  - url: https://metric-api.newrelic.com/prometheus/v1/write?prometheus_server=<YOUR_PROMETHEUS_SERVER>
    bearer_token: <YOUR_NEW_RELIC_LICENSE_KEY>
```

### Option 2: New Relic Infrastructure + nri-prometheus

```yaml
# /etc/newrelic-infra/integrations.d/vitess.yml
integrations:
  - name: nri-prometheus
    config:
      cluster_name: my-vitess-cluster
      targets:
        - description: VTGate
          urls:
            - http://vtgate-1:15001/metrics
            - http://vtgate-2:15001/metrics
```

## VTGate Default Ports

| Port | Protocol | Description |
|------|----------|-------------|
| 15001 | HTTP | Status/metrics |
| 15991 | gRPC | Client connections |

## Entity Identification

This entity is identified by the `cluster` label. Ensure all VTGate Prometheus scrape targets include a consistent `cluster` label for proper entity grouping.
