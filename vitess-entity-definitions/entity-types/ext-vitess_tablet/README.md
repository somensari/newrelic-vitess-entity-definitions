# ext-vitess_tablet

## Overview

The **Vitess Tablet** entity represents a single `vttablet` process — the component that wraps a MySQL instance and participates in the Vitess cluster. Each tablet has a type:

- **PRIMARY** — accepts reads and writes, replicates to replicas
- **REPLICA** — read-only replica, eligible for failover
- **RDONLY** — read-only replica used for batch/analytical workloads

The tablet entity is identified by its `instance` label (Prometheus `host:port` label).

## Architecture Context

```
VTGate → VTTablet (PRIMARY or REPLICA) → MySQL
```

Each shard has exactly one PRIMARY tablet and zero or more REPLICA tablets. Tablet health is critical for cluster availability — a PRIMARY failure triggers automatic failover via VTOrc or `vtctldclient`.

## Required Telemetry

VTTablet exposes Prometheus metrics at `http://<host>:<port>/metrics`.

### Key Metrics

| Metric | Type | Labels | Description |
|--------|------|--------|-------------|
| `vttablet_query_counts` | Counter | plan_type, keyspace, shard, tablet_type | Queries executed by plan type |
| `vttablet_query_error_counts` | Counter | error_code, plan_type, keyspace, shard | Query error counts |
| `vttablet_query_times_bucket` | Histogram | plan_type, keyspace, shard, tablet_type | Query latency distribution |
| `vttablet_replication_lag_seconds` | Gauge | keyspace, shard | Seconds behind primary (REPLICA only) |
| `vttablet_tablet_state` | Gauge | keyspace, shard, tablet_type | Whether tablet is serving (1 = serving) |
| `vttablet_transaction_duration_seconds_bucket` | Histogram | — | Transaction duration distribution |
| `vttablet_mysql_error_count` | Counter | keyspace, shard | MySQL-level errors |
| `vttablet_errors` | Counter | error_code | Critical internal errors |
| `process_resident_memory_bytes` | Gauge | — | Process memory |
| `process_cpu_seconds_total` | Counter | — | CPU usage |

### Prometheus Metric Labels

VTTablet automatically adds these labels to most metrics:
- `keyspace` — the logical database this tablet serves
- `shard` — the shard range (e.g., `-80`, `80-`, `0`)
- `tablet_type` — `PRIMARY`, `REPLICA`, or `RDONLY`

## Instrumentation Setup

### Option 1: Prometheus Remote Write

```yaml
# prometheus.yml
scrape_configs:
  - job_name: vttablet
    static_configs:
      - targets:
          - 'tablet-primary-1:15100'
          - 'tablet-replica-1:15100'
          - 'tablet-replica-2:15100'
    relabel_configs:
      # Add cluster label for multi-cluster environments
      - target_label: cluster
        replacement: 'production'

remote_write:
  - url: https://metric-api.newrelic.com/prometheus/v1/write?prometheus_server=production-prometheus
    bearer_token: <YOUR_NEW_RELIC_LICENSE_KEY>
```

### Option 2: New Relic Infrastructure + nri-prometheus

```yaml
integrations:
  - name: nri-prometheus
    config:
      cluster_name: production
      targets:
        - description: VTTablet
          urls:
            - http://tablet-primary-1:15100/metrics
            - http://tablet-replica-1:15100/metrics
```

## VTTablet Default Ports

| Port | Description |
|------|-------------|
| 15100 | HTTP status/metrics (configurable via `--port`) |
| 16100 | gRPC (configurable via `--grpc_port`) |

## Alerting Recommendations

| Alert | Condition | Severity |
|-------|-----------|----------|
| High replication lag | `vttablet_replication_lag_seconds > 30` | Warning |
| Critical replication lag | `vttablet_replication_lag_seconds > 120` | Critical |
| Tablet not serving | `vttablet_tablet_state == 0` | Critical |
| High query error rate | Error rate > 1% of query rate | Warning |
| MySQL errors | `vttablet_mysql_error_count > 0` increasing | Warning |

## Notes

- `vttablet_replication_lag_seconds` is only meaningful on `REPLICA` and `RDONLY` tablets. Filter by `tablet_type != 'PRIMARY'` in alert queries.
- `vttablet_tablet_state` is a gauge where `1` = serving and `0` = not serving.
- Query timings use nanoseconds internally but are exported as seconds via the Prometheus backend.
