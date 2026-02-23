# ext-vitess_keyspace

## Overview

The **Vitess Keyspace** entity represents a logical database within a Vitess cluster. A keyspace maps to a MySQL database and may be split across one or more **shards** for horizontal scaling. This entity aggregates metrics across all tablets (primary and replicas) serving a given keyspace.

Entity identification uses the `keyspace` Prometheus label, which is automatically applied by VTTablet to all its exported metrics.

## Architecture Context

```
Cluster
└── Keyspace (e.g., "commerce", "users")
    ├── Shard -80
    │   ├── PRIMARY tablet
    │   └── REPLICA tablet(s)
    └── Shard 80-
        ├── PRIMARY tablet
        └── REPLICA tablet(s)
```

## Required Telemetry

VTTablet exposes Prometheus metrics at `http://<host>:<port>/metrics`. All metrics include `keyspace`, `shard`, and `tablet_type` labels.

### Key VTTablet Metrics Used

| Metric | Type | Description |
|--------|------|-------------|
| `vttablet_query_counts` | Counter | Queries executed (labels: plan_type, keyspace, shard, tablet_type) |
| `vttablet_query_error_counts` | Counter | Query errors (labels: error_code, keyspace, shard) |
| `vttablet_query_times_bucket` | Histogram | Query latency in seconds |
| `vttablet_replication_lag_seconds` | Gauge | Current replication lag on REPLICA tablets |
| `vttablet_transaction_duration_seconds_bucket` | Histogram | Transaction duration |
| `vttablet_mysql_error_count` | Counter | MySQL-level errors |

## Instrumentation Setup

### Option 1: Prometheus Remote Write

```yaml
# prometheus.yml
scrape_configs:
  - job_name: vttablet
    static_configs:
      - targets:
          - 'tablet-100-0:15100'  # -80 shard PRIMARY
          - 'tablet-100-1:15100'  # -80 shard REPLICA
          - 'tablet-200-0:15100'  # 80- shard PRIMARY
          - 'tablet-200-1:15100'  # 80- shard REPLICA
    relabel_configs:
      - target_label: cluster
        replacement: 'my-vitess-cluster'
    # Note: keyspace, shard, tablet_type labels come from vttablet metrics natively

remote_write:
  - url: https://metric-api.newrelic.com/prometheus/v1/write?prometheus_server=<YOUR_PROMETHEUS_SERVER>
    bearer_token: <YOUR_NEW_RELIC_LICENSE_KEY>
```

### Option 2: New Relic Infrastructure + nri-prometheus

```yaml
integrations:
  - name: nri-prometheus
    config:
      cluster_name: my-vitess-cluster
      targets:
        - description: VTTablet - commerce keyspace
          urls:
            - http://tablet-100-0:15100/metrics
            - http://tablet-100-1:15100/metrics
```

## VTTablet Default Ports

| Port | Description |
|------|-------------|
| 15100 | HTTP status/metrics |
| 16100 | gRPC |

## Replication Lag Alert Recommendation

For REPLICA tablets, it is strongly recommended to alert when `vttablet_replication_lag_seconds` exceeds your SLA threshold (typically 5–30 seconds depending on write workload).

## Entity Identification

The entity identifier is the `keyspace` label value. If multiple Vitess clusters share a keyspace name, add a `cluster` label to your Prometheus scrape config and consider updating the synthesis rule to use a composite key.
