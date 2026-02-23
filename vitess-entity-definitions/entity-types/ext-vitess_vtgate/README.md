# ext-vitess_vtgate

## Overview

The **Vitess VTGate** entity represents a single `vtgate` process — the stateless MySQL-compatible query routing proxy that sits in front of all VTTablet instances. Clients connect to VTGate using the standard MySQL protocol.

VTGate is horizontally scalable and typically deployed behind a load balancer. Monitoring each instance individually allows detection of hot spots, connection imbalances, and instance-level failures.

## Architecture Context

```
MySQL Client → Load Balancer → [vtgate-1, vtgate-2, vtgate-N] → VTTablets
```

Each VTGate instance:
- Routes queries to the appropriate tablet(s) based on the vschema and routing rules
- Handles distributed transactions
- Watches the topology server (etcd/ZooKeeper/Consul) for shard/tablet changes

## Required Telemetry

VTGate exposes Prometheus metrics at `http://<host>:<port>/metrics`.

### Key Metrics

| Metric | Type | Labels | Description |
|--------|------|--------|-------------|
| `vtgate_query_counts` | Counter | Query, Plan, Tablet | Queries routed by query type, plan, and tablet type |
| `vtgate_query_error_counts` | Counter | error_code | Query errors by error type |
| `vtgate_api_latency_bucket` | Histogram | — | End-to-end API latency (seconds) |
| `vtgate_vttablet_call_error_count_differences` | Counter | keyspace, shard | Tablet RPC errors detected via health check diff |
| `vtgate_transactions_processed` | Counter | Shard, Type | Transactions (Single/Multi, ReadWrite/ReadOnly) |
| `vtgate_topology_watcher_errors` | Counter | — | Errors watching the topology for changes |
| `process_resident_memory_bytes` | Gauge | — | VTGate process memory |
| `process_cpu_seconds_total` | Counter | — | CPU usage |

### Additional VTGate Metrics of Interest

| Metric | Description |
|--------|-------------|
| `vtgate_query_routes` | Queries routed to tablets |
| `vtgate_query_executions_by_table` | Queries broken down by target table |
| `vtgate_vschema_last_reload_time` | Timestamp of last VSchema reload |
| `vtgate_plan_cache_hits` | Plan cache hit count |
| `vtgate_plan_cache_misses` | Plan cache miss count |

## Instrumentation Setup

### Option 1: Prometheus Remote Write

```yaml
# prometheus.yml
scrape_configs:
  - job_name: vtgate
    static_configs:
      - targets:
          - 'vtgate-1:15001'
          - 'vtgate-2:15001'
    relabel_configs:
      - target_label: cluster
        replacement: 'production'
      # Optionally label the cell (data center / availability zone)
      - source_labels: [__address__]
        regex: 'vtgate-.*:(\d+)'
        target_label: cell
        replacement: 'us-east-1'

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
        - description: VTGate instances
          urls:
            - http://vtgate-1:15001/metrics
            - http://vtgate-2:15001/metrics
```

## VTGate Default Ports

| Port | Description |
|------|-------------|
| 15001 | HTTP status/metrics |
| 15991 | MySQL protocol (client connections) |
| 15999 | gRPC |

## Alerting Recommendations

| Alert | Condition | Severity |
|-------|-----------|----------|
| High error rate | Error rate > 1% of query rate | Warning |
| Topology errors | `vtgate_topology_watcher_errors` increasing | Critical |
| High P99 latency | P99 > 500ms sustained | Warning |
| Tablet call errors | `vtgate_vttablet_call_error_count_differences > 0` | Warning |

## Entity Identification

The entity is identified by the Prometheus `instance` label (`host:port`). For nri-prometheus, `targetName` is used instead.
